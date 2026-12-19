from datetime import date

from fastapi import APIRouter, Depends, Query
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.api.deps import get_current_user
from app.core.errors import AppError, ErrorCode, error_responses
from app.db.base import utc_now
from app.db.models.auth import User
from app.db.models.diet import DietAssignment, DietTable, DietTableSlotRule
from app.db.models.profile import UserProfile
from app.db.session import get_db
from app.schemas.diet import (
    DietAssignmentOut,
    DietInputsPatchIn,
    DietTableDetailOut,
    DietTableOut,
    FoodCheckOut,
    KundalikOut,
    OnboardingStatusOut,
    OnboardingStepIn,
)
from app.services.diet_engine import (
    assignment_to_payload,
    build_kundalik,
    check_food,
    evaluate_assignment,
    get_active_assignment,
    get_or_create_onboarding,
    onboarding_missing,
    onboarding_status_payload,
    save_onboarding_step,
    table_to_payload,
)
from app.services.nutrition import (
    ActivityLevel,
    Gender,
    NutritionGoal,
    calculate_mifflin_st_jeor_targets,
)

onboarding_router = APIRouter(prefix="/api/v1/onboarding", tags=["Onboarding"])
diet_router = APIRouter(prefix="/api/v1", tags=["Diet & Kundalik"])


@onboarding_router.get(
    "/status",
    response_model=OnboardingStatusOut,
    summary="Onboarding holati va yetishmayotgan bosqichlar",
    responses=error_responses(401),
)
def get_onboarding_status(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    return onboarding_status_payload(db, user)


@onboarding_router.put(
    "/step/{step_key}",
    response_model=OnboardingStatusOut,
    summary="Onboarding bosqichini saqlash (resumable)",
    responses=error_responses(401, 422),
)
def put_onboarding_step(
    step_key: str,
    payload: OnboardingStepIn,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    save_onboarding_step(db, user, step_key, payload.data)
    return onboarding_status_payload(db, user)


@onboarding_router.post(
    "/complete",
    response_model=OnboardingStatusOut,
    summary="Onboardingni yakunlash va parhez stolini deterministik tayinlash",
    responses=error_responses(401, 409, 422),
)
def complete_onboarding(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    row = get_or_create_onboarding(db, user.id)
    missing_steps, missing_fields = onboarding_missing(db, user, row)
    if missing_steps:
        raise AppError(
            ErrorCode.ONBOARDING_INCOMPLETE,
            "Onboarding hali to'liq emas. Yetishmayotgan bosqichlarni to'ldiring.",
            status_code=409,
            details={"missing_steps": missing_steps, "missing_fields": missing_fields},
        )
    data = row.data or {}
    identity = data.get("identity") or {}
    metrics = data.get("metrics") or {}
    schedule = data.get("schedule") or {}
    gender = identity.get("gender") or "female"
    if gender not in ("male", "female"):
        gender = "female"
    age = metrics.get("age") or identity.get("age") or 30
    if identity.get("birth_date"):
        try:
            born = date.fromisoformat(str(identity["birth_date"])[:10])
            age = int((date.today() - born).days // 365)
        except ValueError:
            pass
    goal_map = {
        "lose": NutritionGoal.LOSE,
        "lose_weight": NutritionGoal.LOSE,
        "maintain": NutritionGoal.MAINTAIN,
        "improve_habits": NutritionGoal.MAINTAIN,
        "medical_management": NutritionGoal.MAINTAIN,
        "gain": NutritionGoal.GAIN,
        "gain_weight": NutritionGoal.GAIN,
    }
    goal = goal_map.get(str(metrics.get("goal") or "maintain"), NutritionGoal.MAINTAIN)
    activity_raw = str(schedule.get("activity_level") or "moderate")
    if activity_raw not in {item.value for item in ActivityLevel}:
        activity_raw = "moderate"
    profile = db.scalar(select(UserProfile).where(UserProfile.user_id == user.id))
    height_cm = float(metrics.get("height_cm") or (profile.height_cm if profile else 165))
    current_weight = float(
        metrics.get("current_weight_kg") or (profile.current_weight_kg if profile else 70)
    )
    target_weight = float(
        metrics.get("target_weight_kg") or (profile.target_weight_kg if profile else current_weight)
    )
    calc = calculate_mifflin_st_jeor_targets(
        age=int(age),
        gender=Gender(gender),
        height_cm=height_cm,
        weight_kg=current_weight,
        activity_level=ActivityLevel(activity_raw),
        goal=goal,
    )
    preferences = data.get("preferences") or {}
    medical = data.get("medical") or {}
    if profile is None:
        profile = UserProfile(user_id=user.id, age=int(age), gender=gender,
                              height_cm=height_cm, current_weight_kg=current_weight,
                              target_weight_kg=target_weight,
                              activity_level=activity_raw, goal=goal.value,
                              meals_per_day=int(schedule.get("meals_per_day") or 4))
        db.add(profile)
    profile.age = int(age)
    profile.gender = gender
    profile.height_cm = height_cm
    profile.current_weight_kg = current_weight
    profile.target_weight_kg = target_weight
    profile.activity_level = activity_raw
    profile.goal = goal.value
    profile.meals_per_day = max(2, min(6, int(schedule.get("meals_per_day") or 4)))
    profile.dietary_restrictions = list(preferences.get("dietary_restrictions") or [])
    profile.allergies = [
        (item.get("name_uz") if isinstance(item, dict) else str(item))
        for item in (preferences.get("allergies") or [])
    ]
    profile.disliked_foods = [
        (item.get("name_uz") if isinstance(item, dict) else str(item))
        for item in (preferences.get("disliked_foods") or [])
    ]
    profile.home_cooking_habit = str(preferences.get("eating_style") or "balanced")
    profile.budget_level = str(preferences.get("budget_level") or "standard")
    profile.household_size = max(1, min(20, int(preferences.get("household_size") or 1)))
    profile.delivery_zone_id = identity.get("delivery_zone_id") or profile.delivery_zone_id
    profile.bmr_kcal = calc.bmr_kcal
    profile.tdee_kcal = calc.tdee_kcal
    profile.calculated_target_kcal = calc.target_kcal
    profile.calculated_protein_g = calc.protein_g
    profile.calculated_fat_g = calc.fat_g
    profile.calculated_carbs_g = calc.carbs_g
    profile.calculated_water_ml = calc.water_ml
    row.completed_at = row.completed_at or utc_now()
    db.flush()
    evaluate_assignment(db, user, trigger_reason="Onboarding yakunlandi")
    return onboarding_status_payload(db, user)


@diet_router.get(
    "/diet-tables",
    response_model=list[DietTableOut],
    summary="15 ta Pevzner parhez stoli ro'yxati",
)
def list_diet_tables(
    db: Session = Depends(get_db),
) -> list[dict]:
    rows = db.scalars(select(DietTable).order_by(DietTable.id.asc())).all()
    return [table_to_payload(table) for table in rows]


@diet_router.get(
    "/diet-tables/{table_id}",
    response_model=DietTableDetailOut,
    summary="Parhez stoli tafsilotlari va bo'lim qoidalari",
    responses=error_responses(404),
)
def get_diet_table(
    table_id: int,
    db: Session = Depends(get_db),
) -> dict:
    table = db.get(DietTable, table_id)
    if table is None:
        raise AppError(ErrorCode.NOT_FOUND, "Parhez stoli topilmadi", status_code=404)
    rules = db.scalars(
        select(DietTableSlotRule)
        .where(DietTableSlotRule.diet_table_id == table_id)
        .order_by(DietTableSlotRule.id.asc())
    ).all()
    slots: dict[str, list[dict]] = {"breakfast": [], "lunch": [], "supper": [], "snack": []}
    for rule in rules:
        slots.setdefault(rule.meal_slot, []).append(
            {
                "id": rule.id,
                "meal_slot": rule.meal_slot,
                "rule_type": rule.rule_type,
                "food_name_uz": rule.food_name_uz,
                "dish_id": rule.dish_id,
                "ingredient_id": rule.ingredient_id,
                "portion_g": rule.portion_g,
                "portion_unit": rule.portion_unit,
                "kcal": rule.kcal,
                "protein_g": rule.protein_g,
                "fat_g": rule.fat_g,
                "carbs_g": rule.carbs_g,
                "cooking_method": rule.cooking_method,
                "allergen_tags": rule.allergen_tags or [],
                "reason_uz": rule.reason_uz,
                "priority": rule.priority,
            }
        )
    return {**table_to_payload(table), "slots": slots}


@diet_router.get(
    "/diet-assignment/current",
    response_model=DietAssignmentOut,
    summary="Joriy parhez stoli tayinlanishi",
    responses=error_responses(401, 409),
)
def get_current_diet_assignment(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    row = get_or_create_onboarding(db, user.id)
    missing_steps, missing_fields = onboarding_missing(db, user, row)
    if missing_steps:
        raise AppError(
            ErrorCode.ONBOARDING_INCOMPLETE,
            "Onboarding to'liq yakunlanmagan.",
            status_code=409,
            details={"missing_steps": missing_steps, "missing_fields": missing_fields},
        )
    assignment = get_active_assignment(db, user.id) or evaluate_assignment(db, user)
    return assignment_to_payload(db, assignment)


@diet_router.get(
    "/diet-assignment/history",
    response_model=list[DietAssignmentOut],
    summary="Parhez stoli tayinlanishlari tarixi",
    responses=error_responses(401),
)
def get_diet_assignment_history(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> list[dict]:
    rows = db.scalars(
        select(DietAssignment)
        .where(DietAssignment.user_id == user.id)
        .order_by(DietAssignment.id.desc())
    ).all()
    return [assignment_to_payload(db, row) for row in rows]


@diet_router.patch(
    "/profile/diet-inputs",
    response_model=DietAssignmentOut,
    summary="Onboarding/diet ma'lumotlarini yangilash va qayta tayinlash",
    responses=error_responses(401, 409, 422),
)
def patch_diet_inputs(
    payload: DietInputsPatchIn,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    row = get_or_create_onboarding(db, user.id)
    data = dict(row.data or {})
    updates = payload.updates or {}
    for step_key in ("identity", "metrics", "schedule", "medical", "preferences", "consent"):
        if step_key in updates and isinstance(updates[step_key], dict):
            current = dict(data.get(step_key) or {})
            current.update(updates[step_key])
            data[step_key] = current
            if step_key not in row.completed_steps:
                row.completed_steps = [*row.completed_steps, step_key]
    for key, value in updates.items():
        if key not in ("identity", "metrics", "schedule", "medical", "preferences", "consent"):
            data[key] = value
    row.data = data
    db.flush()
    missing_steps, missing_fields = onboarding_missing(db, user, row)
    if missing_steps:
        raise AppError(
            ErrorCode.ONBOARDING_INCOMPLETE,
            "Onboarding to'liq yakunlanmagan.",
            status_code=409,
            details={"missing_steps": missing_steps, "missing_fields": missing_fields},
        )
    assignment = evaluate_assignment(db, user, trigger_reason=payload.trigger_reason)
    return assignment_to_payload(db, assignment)


@diet_router.get(
    "/kundalik",
    response_model=KundalikOut,
    summary="Shaxsiy Kundalik: parhez stoli, ovqat vaqtlari, yeyish mumkin/taqiqlanadi",
    responses=error_responses(401, 409),
)
def get_kundalik(
    date_value: date | None = Query(default=None, alias="date"),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    return build_kundalik(db, user, date_value)


@diet_router.get(
    "/kundalik/check-food",
    response_model=FoodCheckOut,
    summary="Taom yoki mahsulotni shaxsiy parhez bo'yicha tekshirish",
    responses=error_responses(401, 409, 422),
)
def check_food_endpoint(
    q: str = Query(min_length=1, max_length=120),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict:
    return check_food(db, user, q)
