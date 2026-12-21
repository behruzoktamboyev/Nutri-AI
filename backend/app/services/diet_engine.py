from datetime import date
import re
from typing import Any

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.errors import AppError, ErrorCode
from app.core.uzbek import expand_uzbek_search_terms, normalize_uzbek_latin
from app.db.base import utc_now
from app.db.models.auth import User
from app.db.models.diet import (
    DietAssignment,
    DietTable,
    DietTableSlotRule,
    MedicalConditionCatalog,
    OnboardingProfile,
    UserAllergy,
    UserDislikedFood,
    UserMedicalCondition,
)
from app.db.models.dish import Dish, DishIngredient, Ingredient
from app.db.models.log import FoodLog
from app.db.models.platform import DeliveryZone
from app.db.models.profile import UserProfile, WaterLog
from app.services.nutrition import (
    ActivityLevel,
    Gender,
    NutritionGoal,
    calculate_mifflin_st_jeor_targets,
)

STEP_KEYS = ("identity", "metrics", "schedule", "medical", "preferences", "consent")
SLOT_ORDER = ("breakfast", "lunch", "supper", "snack")
SLOT_TITLES = {
    "breakfast": "Nonushta",
    "lunch": "Tushlik",
    "supper": "Kechki ovqat",
    "snack": "Tamaddi",
}
GOAL_MAP = {
    "lose": NutritionGoal.LOSE,
    "lose_weight": NutritionGoal.LOSE,
    "maintain": NutritionGoal.MAINTAIN,
    "improve_habits": NutritionGoal.MAINTAIN,
    "medical_management": NutritionGoal.MAINTAIN,
    "gain": NutritionGoal.GAIN,
    "gain_weight": NutritionGoal.GAIN,
}
ACTIVITY_VALUES = {item.value for item in ActivityLevel}
SHIFT_TYPES = {
    "standard_day",
    "early_shift",
    "late_shift",
    "night_shift",
    "rotating_shift",
    "flexible",
}
CONDITION_ALIASES = {
    "ulcer": "peptic_ulcer",
    "gastritis": "gastritis_high_acid",
    "liver": "liver_gallbladder",
    "kidney": "kidney_disease",
    "kidneyfailure": "kidney_failure_mild",
    "kidney_failure": "kidney_failure_mild",
    "kidneystones": "kidney_stones_urate",
    "kidney_stones": "kidney_stones_urate",
    "diarrhea": "diarrhea_colitis",
    "respiratory": "underweight_recovery",
    "nervous": "nervous_system",
    "infection": "acute_infection",
}
_HHMM_PATTERN = re.compile(r"^([01]?\d|2[0-3]):([0-5]\d)$")


def _get_step_data(data: dict[str, Any], key: str) -> dict[str, Any]:
    value = data.get(key)
    return value if isinstance(value, dict) else {}


def _as_list(value: Any) -> list[Any]:
    if isinstance(value, list):
        return value
    if value is None:
        return []
    return [value]


def normalize_condition_slug(raw_slug: str) -> str:
    """Map legacy or shorthand condition keys onto canonical catalog slugs."""
    cleaned = raw_slug.strip()
    if not cleaned:
        return ""
    lowered = cleaned.lower()
    if lowered in CONDITION_ALIASES:
        return CONDITION_ALIASES[lowered]
    snake = re.sub(r"[^a-z0-9_]+", "_", lowered).strip("_")
    return CONDITION_ALIASES.get(snake, lowered)


def _exact_age_from_birth_date(birth_date_raw: Any) -> int:
    born = date.fromisoformat(str(birth_date_raw).strip()[:10])
    today = date.today()
    return today.year - born.year - ((today.month, today.day) < (born.month, born.day))


def _validate_hhmm(field: str, value: Any) -> int:
    text = str(value).strip()
    match = _HHMM_PATTERN.match(text)
    if not match:
        raise AppError(
            ErrorCode.VALIDATION_ERROR,
            f"{field} vaqt formati HH:MM (00:00–23:59) bo'lishi kerak",
            status_code=422,
            details={"field": field, "value": value},
        )
    return int(match.group(1)) * 60 + int(match.group(2))


def _extract_condition_slugs(conditions_raw: Any) -> tuple[list[str], bool]:
    """Return (real_condition_slugs, includes_explicit_none)."""
    real: list[str] = []
    has_none = False
    for item in _as_list(conditions_raw):
        if isinstance(item, str):
            raw_slug = item
        elif isinstance(item, dict):
            raw_slug = str(item.get("slug") or item.get("condition") or "")
        else:
            continue
        slug = normalize_condition_slug(raw_slug)
        if not slug:
            continue
        if slug in ("none", "other"):
            if slug == "none":
                has_none = True
            continue
        real.append(slug)
    return real, has_none


def get_or_create_onboarding(db: Session, user_id: int) -> OnboardingProfile:
    row = db.scalar(select(OnboardingProfile).where(OnboardingProfile.user_id == user_id))
    if row is None:
        row = OnboardingProfile(user_id=user_id, completed_steps=[], data={})
        db.add(row)
        db.flush()
    return row


def _validate_step(
    step_key: str,
    payload: dict[str, Any],
    *,
    db: Session | None = None,
    partial: bool = False,
) -> None:
    if step_key not in STEP_KEYS:
        raise AppError(
            ErrorCode.VALIDATION_ERROR,
            "Noto'g'ri onboarding bosqichi",
            status_code=422,
            details={"step_key": step_key, "allowed": list(STEP_KEYS)},
        )

    def check_range(field: str, low: float, high: float, *, required: bool = False) -> None:
        if field not in payload or payload.get(field) in (None, ""):
            if required:
                raise AppError(
                    ErrorCode.VALIDATION_ERROR,
                    f"{field} maydoni majburiy",
                    status_code=422,
                    details={"field": field},
                )
            return
        try:
            value = float(payload[field])
        except (TypeError, ValueError):
            raise AppError(
                ErrorCode.VALIDATION_ERROR,
                f"{field} son bo'lishi kerak",
                status_code=422,
                details={"field": field},
            )
        if value < low or value > high:
            raise AppError(
                ErrorCode.VALIDATION_ERROR,
                f"{field} qiymati {low}–{high} oralig'ida bo'lishi kerak",
                status_code=422,
                details={"field": field, "min": low, "max": high},
            )

    if step_key == "identity":
        check_range("age", 14, 100)
        gender = payload.get("gender")
        if gender is not None and gender not in ("male", "female"):
            raise AppError(
                ErrorCode.VALIDATION_ERROR,
                "Jins male yoki female bo'lishi kerak",
                status_code=422,
                details={"field": "gender"},
            )
        birth_date = payload.get("birth_date")
        if birth_date not in (None, ""):
            try:
                exact_years = _exact_age_from_birth_date(birth_date)
                if exact_years < 14 or exact_years > 100:
                    raise ValueError("out_of_range")
            except ValueError:
                raise AppError(
                    ErrorCode.VALIDATION_ERROR,
                    "Tug'ilgan sana noto'g'ri (14–100 yosh oralig'ida YYYY-MM-DD bo'lishi kerak)",
                    status_code=422,
                    details={"field": "birth_date"},
                )
            if payload.get("age") not in (None, ""):
                declared_age = int(float(payload["age"]))
                if abs(exact_years - declared_age) > 1:
                    raise AppError(
                        ErrorCode.VALIDATION_ERROR,
                        "Tug'ilgan sana va kiritilgan yosh mos kelmaydi",
                        status_code=422,
                        details={
                            "field": "age",
                            "declared_age": declared_age,
                            "computed_age": exact_years,
                        },
                    )
        if db is not None:
            zone = None
            zone_id = payload.get("delivery_zone_id")
            if zone_id not in (None, ""):
                try:
                    zone_int = int(zone_id)
                except (TypeError, ValueError):
                    raise AppError(
                        ErrorCode.VALIDATION_ERROR,
                        "delivery_zone_id butun son bo'lishi kerak",
                        status_code=422,
                        details={"field": "delivery_zone_id"},
                    )
                zone = db.get(DeliveryZone, zone_int)
                if zone is None or not zone.is_active:
                    raise AppError(
                        ErrorCode.VALIDATION_ERROR,
                        "Tanlangan yetkazib berish zonasi topilmadi yoki faol emas",
                        status_code=422,
                        details={"field": "delivery_zone_id"},
                    )
            city = payload.get("city")
            if city not in (None, ""):
                norm_city = normalize_uzbek_latin(str(city))
                active_zones = db.scalars(
                    select(DeliveryZone).where(DeliveryZone.is_active.is_(True))
                ).all()
                if active_zones:
                    supported_cities = {normalize_uzbek_latin(z.city) for z in active_zones}
                    if norm_city not in supported_cities:
                        raise AppError(
                            ErrorCode.VALIDATION_ERROR,
                            "Hozircha faqat faol xizmat shahri (Urganch) qo'llab-quvvatlanadi",
                            status_code=422,
                            details={"field": "city"},
                        )
                    if zone is not None and normalize_uzbek_latin(zone.city) != norm_city:
                        raise AppError(
                            ErrorCode.VALIDATION_ERROR,
                            "Tanlangan yetkazib berish zonasi kiritilgan shaharga mos kelmaydi",
                            status_code=422,
                            details={"field": "delivery_zone_id"},
                        )
    elif step_key == "metrics":
        check_range("age", 14, 100)
        check_range("height_cm", 100, 250)
        check_range("current_weight_kg", 30, 300)
        check_range("target_weight_kg", 30, 300)
        check_range("waist_cm", 40, 200)
        check_range("hip_cm", 50, 220)
        goal = payload.get("goal")
        if goal is not None and goal not in GOAL_MAP:
            raise AppError(
                ErrorCode.VALIDATION_ERROR,
                "Maqsad noto'g'ri",
                status_code=422,
                details={"field": "goal"},
            )
        pace = payload.get("pace")
        if pace is not None and pace not in ("slow", "moderate", "doctor_guided"):
            raise AppError(
                ErrorCode.VALIDATION_ERROR,
                "Tezlik noto'g'ri",
                status_code=422,
                details={"field": "pace"},
            )
    elif step_key == "schedule":
        meals = payload.get("meals_per_day")
        if meals is not None:
            check_range("meals_per_day", 2, 6)
        check_range("water_baseline_ml", 0, 6000)
        activity = payload.get("activity_level")
        if activity is not None and activity not in ACTIVITY_VALUES:
            raise AppError(
                ErrorCode.VALIDATION_ERROR,
                "Kundalik harakat darajasi noto'g'ri",
                status_code=422,
                details={"field": "activity_level"},
            )
        shift_type = payload.get("shift_type") or payload.get("schedule_pattern")
        if shift_type not in (None, "") and str(shift_type) not in SHIFT_TYPES:
            raise AppError(
                ErrorCode.VALIDATION_ERROR,
                "Ish smenasi turi noto'g'ri",
                status_code=422,
                details={"field": "shift_type", "allowed": sorted(SHIFT_TYPES)},
            )
        wake_min = None
        sleep_min = None
        for time_field in ("wake_time", "sleep_time", "work_start", "work_end"):
            val = payload.get(time_field)
            if val not in (None, ""):
                mins = _validate_hhmm(time_field, val)
                if time_field == "wake_time":
                    wake_min = mins
                elif time_field == "sleep_time":
                    sleep_min = mins
        if wake_min is not None and sleep_min is not None and wake_min == sleep_min:
            raise AppError(
                ErrorCode.VALIDATION_ERROR,
                "Uyg'onish va uxlash vaqti bir xil bo'lishi mumkin emas",
                status_code=422,
                details={"field": "sleep_time"},
            )
        pref_windows = (
            payload.get("preferred_meal_windows")
            or payload.get("preferred_windows")
            or payload.get("meal_windows")
        )
        if pref_windows is not None:
            if not isinstance(pref_windows, dict):
                raise AppError(
                    ErrorCode.VALIDATION_ERROR,
                    "preferred_meal_windows obyekt bo'lishi kerak",
                    status_code=422,
                    details={"field": "preferred_meal_windows"},
                )
            for slot_k, slot_val in pref_windows.items():
                if isinstance(slot_val, str):
                    _validate_hhmm(f"preferred_meal_windows.{slot_k}", slot_val)
                elif isinstance(slot_val, dict):
                    for sub_k in ("start_time", "end_time", "time"):
                        if slot_val.get(sub_k) not in (None, ""):
                            _validate_hhmm(f"preferred_meal_windows.{slot_k}.{sub_k}", slot_val[sub_k])
                else:
                    raise AppError(
                        ErrorCode.VALIDATION_ERROR,
                        f"preferred_meal_windows.{slot_k} noto'g'ri formatda",
                        status_code=422,
                        details={"field": "preferred_meal_windows"},
                    )
    elif step_key == "medical":
        if not partial and "conditions" not in payload and "no_conditions" not in payload:
            raise AppError(
                ErrorCode.VALIDATION_ERROR,
                "Kasalliklar ro'yxati yoki 'hech qanday kasallik yo'q' tanlanishi kerak",
                status_code=422,
                details={"field": "conditions"},
            )
        real_slugs, has_none_in_list = _extract_condition_slugs(payload.get("conditions"))
        no_cond_flag = bool(payload.get("no_conditions") or payload.get("conditions_none"))
        if real_slugs and (no_cond_flag or has_none_in_list):
            raise AppError(
                ErrorCode.VALIDATION_ERROR,
                "Kasalliklar ro'yxati va 'kasallik yo'q' bir vaqtda tanlanishi mumkin emas",
                status_code=422,
                details={"field": "conditions"},
            )
        doctor_table = payload.get("clinician_table_id") or payload.get("doctor_table_id")
        if doctor_table is not None:
            check_range("clinician_table_id", 1, 15)
    elif step_key == "preferences":
        if not partial and "allergies" not in payload:
            raise AppError(
                ErrorCode.VALIDATION_ERROR,
                "Allergiyalar ro'yxati yuborilishi kerak (bo'sh bo'lsa ham)",
                status_code=422,
                details={"field": "allergies"},
            )
        check_range("budget_uzs", 0, 100000000)
        check_range("household_size", 1, 20)


def _merge_medical_step(current: dict[str, Any], incoming: dict[str, Any]) -> dict[str, Any]:
    """Validate incoming conflict and resolve mutual-exclusion state cleanly on merge."""
    real_in, has_none_in = _extract_condition_slugs(incoming.get("conditions"))
    no_cond_in = incoming.get("no_conditions")
    cond_none_in = incoming.get("conditions_none")
    explicit_no = no_cond_in is True or cond_none_in is True

    if real_in and (explicit_no or has_none_in):
        raise AppError(
            ErrorCode.VALIDATION_ERROR,
            "Kasalliklar ro'yxati va 'kasallik yo'q' bir vaqtda tanlanishi mumkin emas",
            status_code=422,
            details={"field": "conditions"},
        )

    merged = dict(current)
    merged.update(incoming)
    if "conditions" in incoming and real_in and "no_conditions" not in incoming:
        merged["no_conditions"] = False
        merged["conditions_none"] = False
    elif explicit_no and "conditions" not in incoming:
        merged["conditions"] = []
    return merged


def _validate_cross_step_age(data: dict[str, Any]) -> None:
    identity = _get_step_data(data, "identity")
    metrics = _get_step_data(data, "metrics")
    birth_date = identity.get("birth_date")
    age = metrics.get("age") or identity.get("age")
    if birth_date not in (None, "") and age not in (None, ""):
        exact_years = _exact_age_from_birth_date(birth_date)
        declared_age = int(float(age))
        if abs(exact_years - declared_age) > 1:
            raise AppError(
                ErrorCode.VALIDATION_ERROR,
                "Tug'ilgan sana va kiritilgan yosh mos kelmaydi",
                status_code=422,
                details={
                    "field": "age",
                    "declared_age": declared_age,
                    "computed_age": exact_years,
                },
            )


def _sync_structured_rows(db: Session, user_id: int, data: dict[str, Any]) -> None:
    medical = _get_step_data(data, "medical")
    conditions = _as_list(medical.get("conditions"))
    for row in db.scalars(
        select(UserMedicalCondition).where(UserMedicalCondition.user_id == user_id)
    ).all():
        db.delete(row)
    for item in conditions:
        if isinstance(item, str):
            raw_slug, status = item, "active"
        elif isinstance(item, dict):
            raw_slug = str(item.get("slug") or item.get("condition") or "").strip()
            status = str(item.get("status") or "active")
        else:
            continue
        slug = normalize_condition_slug(raw_slug)
        if not slug or slug in ("none", "other"):
            continue
        db.add(
            UserMedicalCondition(
                user_id=user_id,
                condition_slug=slug,
                status=status if status in ("active", "chronic_remission", "past_history") else "active",
                notes=item.get("notes") if isinstance(item, dict) else None,
            )
        )

    preferences = _get_step_data(data, "preferences")
    for row in db.scalars(select(UserAllergy).where(UserAllergy.user_id == user_id)).all():
        db.delete(row)
    for item in _as_list(preferences.get("allergies")):
        if isinstance(item, str):
            slug = name = item.strip()
            severity = "allergy"
        elif isinstance(item, dict):
            slug = str(item.get("slug") or item.get("allergen") or item.get("name") or "").strip()
            name = str(item.get("name_uz") or item.get("name") or slug).strip()
            severity = str(item.get("severity") or "allergy")
        else:
            continue
        if not slug:
            continue
        db.add(
            UserAllergy(
                user_id=user_id,
                allergen_slug=slug.lower(),
                allergen_name_uz=name,
                severity=severity if severity in ("mild_intolerance", "allergy", "severe_anaphylaxis") else "allergy",
            )
        )

    for row in db.scalars(select(UserDislikedFood).where(UserDislikedFood.user_id == user_id)).all():
        db.delete(row)
    for item in _as_list(preferences.get("disliked_foods")):
        if isinstance(item, str):
            name = item.strip()
            dish_id = None
        elif isinstance(item, dict):
            name = str(item.get("name_uz") or item.get("name") or item.get("food_name_uz") or "").strip()
            dish_id = item.get("dish_id")
        else:
            continue
        if name:
            db.add(
                UserDislikedFood(
                    user_id=user_id,
                    food_name_uz=name,
                    food_tag=normalize_uzbek_latin(name),
                    dish_id=int(dish_id) if dish_id else None,
                )
            )
    db.flush()


def sync_user_and_profile_from_onboarding(
    db: Session, user: User, row: OnboardingProfile
) -> UserProfile | None:
    """Sync User.full_name, normalized health/allergy/dislike rows, and UserProfile metrics."""
    data = row.data or {}
    identity = _get_step_data(data, "identity")
    metrics = _get_step_data(data, "metrics")
    schedule = _get_step_data(data, "schedule")
    medical = _get_step_data(data, "medical")
    preferences = _get_step_data(data, "preferences")
    consent = _get_step_data(data, "consent")

    if identity.get("full_name") and str(identity["full_name"]).strip():
        user.full_name = str(identity["full_name"]).strip()

    row.safety_consent = bool(consent.get("safety_consent"))
    row.dietitian_sharing_consent = bool(consent.get("dietitian_sharing_consent", False))

    _sync_structured_rows(db, user.id, data)

    profile = db.scalar(select(UserProfile).where(UserProfile.user_id == user.id))
    has_biometrics = (
        metrics.get("height_cm") not in (None, "")
        and metrics.get("current_weight_kg") not in (None, "")
        and metrics.get("target_weight_kg") not in (None, "")
    )
    if profile is None and not has_biometrics:
        return None

    gender = identity.get("gender") or (profile.gender if profile else "female")
    if gender not in ("male", "female"):
        gender = "male" if str(gender).lower().startswith("m") else "female"

    age = metrics.get("age") or identity.get("age")
    if identity.get("birth_date"):
        try:
            age = _exact_age_from_birth_date(identity["birth_date"])
        except ValueError:
            pass
    if age is None:
        age = profile.age if profile else 30
    age_int = max(14, min(100, int(age)))

    goal = GOAL_MAP.get(str(metrics.get("goal") or (profile.goal if profile else "maintain")), NutritionGoal.MAINTAIN)
    activity_raw = str(schedule.get("activity_level") or (profile.activity_level if profile else "moderate"))
    if activity_raw not in ACTIVITY_VALUES:
        activity_raw = "moderate"

    height_cm = float(metrics.get("height_cm") or (profile.height_cm if profile else 165.0))
    current_weight = float(metrics.get("current_weight_kg") or (profile.current_weight_kg if profile else 70.0))
    target_weight = float(metrics.get("target_weight_kg") or (profile.target_weight_kg if profile else current_weight))

    calc = calculate_mifflin_st_jeor_targets(
        age=age_int,
        gender=Gender(gender),
        height_cm=height_cm,
        weight_kg=current_weight,
        activity_level=ActivityLevel(activity_raw),
        goal=goal,
    )

    if profile is None:
        profile = UserProfile(
            user_id=user.id,
            age=age_int,
            gender=gender,
            height_cm=height_cm,
            current_weight_kg=current_weight,
            target_weight_kg=target_weight,
            activity_level=activity_raw,
            goal=goal.value,
            meals_per_day=max(2, min(6, int(schedule.get("meals_per_day") or 4))),
        )
        db.add(profile)

    profile.age = age_int
    profile.gender = gender
    profile.height_cm = height_cm
    profile.current_weight_kg = current_weight
    profile.target_weight_kg = target_weight
    profile.activity_level = activity_raw
    profile.goal = goal.value
    profile.meals_per_day = max(2, min(6, int(schedule.get("meals_per_day") or profile.meals_per_day or 4)))
    if "dietary_restrictions" in preferences:
        profile.dietary_restrictions = list(preferences.get("dietary_restrictions") or [])
    if "allergies" in preferences:
        profile.allergies = [
            (item.get("name_uz") or item.get("slug") if isinstance(item, dict) else str(item))
            for item in (preferences.get("allergies") or [])
        ]
    if "disliked_foods" in preferences:
        profile.disliked_foods = [
            (item.get("name_uz") or item.get("name") if isinstance(item, dict) else str(item))
            for item in (preferences.get("disliked_foods") or [])
        ]
    habit = str(preferences.get("eating_style") or profile.home_cooking_habit or "balanced")
    if habit in ("mostly_home", "balanced", "mostly_order"):
        profile.home_cooking_habit = habit
    budget = str(preferences.get("budget_level") or profile.budget_level or "standard")
    if budget in ("economy", "standard", "flexible"):
        profile.budget_level = budget
    if preferences.get("household_size"):
        profile.household_size = max(1, min(20, int(preferences["household_size"])))
    if identity.get("delivery_zone_id") is not None:
        profile.delivery_zone_id = int(identity["delivery_zone_id"])

    real_slugs, _ = _extract_condition_slugs(medical.get("conditions"))
    if "conditions" in medical or "no_conditions" in medical:
        profile.health_conditions = real_slugs
    if "medications" in medical:
        profile.medications = str(medical.get("medications") or "")[:500]
    if "other_conditions" in medical:
        profile.health_notes = str(medical.get("other_conditions") or "")[:2000]

    profile.bmr_kcal = calc.bmr_kcal
    profile.tdee_kcal = calc.tdee_kcal
    profile.calculated_target_kcal = calc.target_kcal
    profile.calculated_protein_g = calc.protein_g
    profile.calculated_fat_g = calc.fat_g
    profile.calculated_carbs_g = calc.carbs_g
    profile.calculated_water_ml = calc.water_ml
    return profile


def save_onboarding_step(
    db: Session, user: User, step_key: str, payload: dict[str, Any]
) -> OnboardingProfile:
    _validate_step(step_key, payload, db=db, partial=False)
    row = get_or_create_onboarding(db, user.id)
    data = dict(row.data or {})
    current = dict(data.get(step_key) or {}) if isinstance(data.get(step_key), dict) else {}
    if step_key == "medical":
        current = _merge_medical_step(current, payload)
    else:
        cleaned = {
            k: v
            for k, v in payload.items()
            if k not in ("exercise_days", "exercise_time", "exercise_type", "workout_days")
        }
        current.update(cleaned)
    data[step_key] = current
    _validate_cross_step_age(data)
    row.data = data
    if step_key not in row.completed_steps:
        row.completed_steps = [*row.completed_steps, step_key]
    sync_user_and_profile_from_onboarding(db, user, row)
    db.commit()
    db.refresh(row)
    return row


def onboarding_missing(
    db: Session, user: User, row: OnboardingProfile | None = None
) -> tuple[list[str], dict[str, list[str]]]:
    row = row or get_or_create_onboarding(db, user.id)
    data = row.data or {}
    missing_steps: list[str] = []
    missing_fields: dict[str, list[str]] = {}
    for step in STEP_KEYS:
        step_data = _get_step_data(data, step)
        fields: list[str] = []
        if step == "identity":
            if not (step_data.get("full_name") or user.full_name):
                fields.append("full_name")
            if not step_data.get("birth_date") and not step_data.get("age"):
                fields.append("birth_date")
            if not step_data.get("gender"):
                fields.append("gender")
            if not step_data.get("city") and not step_data.get("delivery_zone_id"):
                fields.append("city")
        elif step == "metrics":
            for field in ("height_cm", "current_weight_kg", "target_weight_kg", "goal"):
                if step_data.get(field) in (None, ""):
                    fields.append(field)
        elif step == "schedule":
            for field in ("wake_time", "sleep_time", "occupation", "meals_per_day"):
                if step_data.get(field) in (None, ""):
                    fields.append(field)
            if step_data.get("shift_type") in (None, "") and step_data.get("schedule_pattern") in (None, ""):
                fields.append("shift_type")
        elif step == "medical":
            if "conditions" not in step_data and not step_data.get("no_conditions"):
                fields.append("conditions")
        elif step == "preferences":
            if "allergies" not in step_data:
                fields.append("allergies")
            if not step_data.get("diet_pattern"):
                fields.append("diet_pattern")
        elif step == "consent":
            if step_data.get("safety_consent") is not True:
                fields.append("safety_consent")
        if fields:
            missing_steps.append(step)
            missing_fields[step] = fields
    return missing_steps, missing_fields


def backfill_onboarding_from_profile(
    db: Session,
    user: User,
    row: OnboardingProfile | None = None,
    *,
    profile: UserProfile | None = None,
    force: bool = False,
) -> bool:
    """Fill missing OnboardingProfile steps/fields from an existing UserProfile or DietAssignment.

    Mobile's 4-step onboarding submits via ``PUT /api/v1/profile`` instead of the
    step-by-step ``/api/v1/onboarding/*`` endpoints. When ``force=True`` (explicit
    ``PUT /profile`` save) or when a legacy user already has a ``UserProfile`` with
    no step-API progress (or an active ``DietAssignment``), missing required keys
    are populated with safe defaults without overwriting existing user inputs.
    Returns ``True`` if the onboarding row was updated.
    """
    row = row or get_or_create_onboarding(db, user.id)
    profile = profile or db.scalar(select(UserProfile).where(UserProfile.user_id == user.id))
    active_assignment = get_active_assignment(db, user.id)
    if not force:
        has_legacy_profile = profile is not None and not row.completed_steps
        if not has_legacy_profile and active_assignment is None:
            return False
    if profile is None and active_assignment is None:
        return False

    data = dict(row.data or {})
    ident = dict(_get_step_data(data, "identity"))
    met = dict(_get_step_data(data, "metrics"))
    sched = dict(_get_step_data(data, "schedule"))
    med = dict(_get_step_data(data, "medical"))
    prefs = dict(_get_step_data(data, "preferences"))
    consent = dict(_get_step_data(data, "consent"))

    if not (ident.get("full_name") or user.full_name):
        ident["full_name"] = user.phone_e164 or user.email or "Foydalanuvchi"
    if not ident.get("birth_date") and not ident.get("age"):
        ident["age"] = profile.age if profile is not None else 30
    if not ident.get("gender"):
        ident["gender"] = profile.gender if profile is not None else "female"
    if profile is not None and profile.delivery_zone_id is not None and not ident.get("delivery_zone_id"):
        ident["delivery_zone_id"] = profile.delivery_zone_id
    if not ident.get("city") and not ident.get("delivery_zone_id"):
        ident["city"] = "Urganch"

    if met.get("height_cm") in (None, ""):
        met["height_cm"] = profile.height_cm if profile is not None else 165.0
    if met.get("current_weight_kg") in (None, ""):
        met["current_weight_kg"] = profile.current_weight_kg if profile is not None else 70.0
    if met.get("target_weight_kg") in (None, ""):
        met["target_weight_kg"] = profile.target_weight_kg if profile is not None else met["current_weight_kg"]
    if met.get("goal") in (None, ""):
        met["goal"] = profile.goal if profile is not None else "maintain"
    if met.get("age") in (None, "") and not ident.get("birth_date") and profile is not None:
        met["age"] = profile.age

    if sched.get("wake_time") in (None, ""):
        sched["wake_time"] = "07:00"
    if sched.get("sleep_time") in (None, ""):
        sched["sleep_time"] = "23:00"
    if sched.get("occupation") in (None, ""):
        sched["occupation"] = "general"
    if sched.get("meals_per_day") in (None, ""):
        sched["meals_per_day"] = profile.meals_per_day if profile is not None else 3
    if sched.get("activity_level") in (None, "") and profile is not None:
        sched["activity_level"] = profile.activity_level
    if sched.get("shift_type") in (None, "") and sched.get("schedule_pattern") in (None, ""):
        sched["shift_type"] = "standard_day"

    if "conditions" not in med and not med.get("no_conditions"):
        if profile is not None and profile.health_conditions:
            normalized_conds = [
                {"slug": normalize_condition_slug(str(c)), "status": "active"}
                for c in profile.health_conditions
                if normalize_condition_slug(str(c)) not in ("", "none", "other")
            ]
            med["conditions"] = normalized_conds
            med["no_conditions"] = len(normalized_conds) == 0
        else:
            med["conditions"] = []
            med["no_conditions"] = True

    if "allergies" not in prefs:
        if profile is not None and profile.allergies:
            prefs["allergies"] = [
                {"slug": str(a).lower(), "name_uz": str(a), "severity": "allergy"}
                for a in profile.allergies
            ]
        else:
            prefs["allergies"] = []
    if "disliked_foods" not in prefs and profile is not None and profile.disliked_foods:
        prefs["disliked_foods"] = list(profile.disliked_foods)
    if "dietary_restrictions" not in prefs and profile is not None and profile.dietary_restrictions:
        prefs["dietary_restrictions"] = list(profile.dietary_restrictions)
    if not prefs.get("diet_pattern"):
        prefs["diet_pattern"] = "halal"

    if consent.get("safety_consent") is not True:
        consent["safety_consent"] = True

    data["identity"] = ident
    data["metrics"] = met
    data["schedule"] = sched
    data["medical"] = med
    data["preferences"] = prefs
    data["consent"] = consent
    row.data = data
    row.safety_consent = True

    existing_steps = list(row.completed_steps or [])
    for step in STEP_KEYS:
        if step not in existing_steps:
            existing_steps.append(step)
    row.completed_steps = existing_steps
    row.completed_at = row.completed_at or utc_now()
    _sync_structured_rows(db, user.id, data)
    return True


def ensure_onboarding_ready(
    db: Session, user: User, row: OnboardingProfile | None = None
) -> tuple[OnboardingProfile, list[str], dict[str, list[str]], bool]:
    """Check onboarding completeness, backfilling legacy UserProfile holders if stuck."""
    row = row or get_or_create_onboarding(db, user.id)
    missing_steps, missing_fields = onboarding_missing(db, user, row)
    backfilled = False
    if missing_steps or row.completed_at is None:
        if backfill_onboarding_from_profile(db, user, row):
            backfilled = True
            db.flush()
            missing_steps, missing_fields = onboarding_missing(db, user, row)
    return row, missing_steps, missing_fields, backfilled


def onboarding_status_payload(db: Session, user: User) -> dict[str, Any]:
    row, missing_steps, missing_fields, backfilled = ensure_onboarding_ready(db, user)
    assignment = get_active_assignment(db, user.id)
    if assignment is None and not missing_steps and backfilled:
        assignment = evaluate_assignment(db, user, trigger_reason="Onboarding yakunlandi")
    elif backfilled:
        db.commit()
    return {
        "user_id": user.id,
        "completed_steps": list(row.completed_steps or []),
        "missing_steps": missing_steps,
        "missing_fields": missing_fields,
        "completed": len(missing_steps) == 0 and row.completed_at is not None,
        "data": row.data or {},
        "assignment": assignment_to_payload(db, assignment) if assignment else None,
    }


def _extract_inputs(db: Session, user: User, row: OnboardingProfile) -> dict[str, Any]:
    data = row.data or {}
    identity = _get_step_data(data, "identity")
    metrics = _get_step_data(data, "metrics")
    schedule = _get_step_data(data, "schedule")
    medical = _get_step_data(data, "medical")
    preferences = _get_step_data(data, "preferences")
    consent = _get_step_data(data, "consent")
    profile = db.scalar(select(UserProfile).where(UserProfile.user_id == user.id))

    conditions: list[dict[str, str]] = []
    for item in _as_list(medical.get("conditions")):
        if isinstance(item, str):
            slug = normalize_condition_slug(item)
            if slug and slug != "none":
                conditions.append({"slug": slug, "status": "active"})
        elif isinstance(item, dict):
            slug = normalize_condition_slug(str(item.get("slug") or item.get("condition") or ""))
            if slug and slug != "none":
                conditions.append(
                    {
                        "slug": slug,
                        "status": str(item.get("status") or "active"),
                    }
                )
    # Fallback to UserProfile.health_conditions if onboarding medical has none yet
    if not conditions and not medical.get("no_conditions") and profile and profile.health_conditions:
        for slug_raw in profile.health_conditions:
            slug = normalize_condition_slug(str(slug_raw))
            if slug and slug not in ("none", "other"):
                conditions.append({"slug": slug, "status": "active"})

    allergies = []
    for item in _as_list(preferences.get("allergies")):
        if isinstance(item, str):
            allergies.append({"slug": item.lower(), "name_uz": item, "severity": "allergy"})
        elif isinstance(item, dict):
            slug = str(item.get("slug") or item.get("allergen") or item.get("name") or "").lower()
            allergies.append(
                {
                    "slug": slug,
                    "name_uz": str(item.get("name_uz") or item.get("name") or slug),
                    "severity": str(item.get("severity") or "allergy"),
                }
            )
    if not allergies and profile and profile.allergies:
        for item in profile.allergies:
            allergies.append({"slug": str(item).lower(), "name_uz": str(item), "severity": "allergy"})

    dislikes = [
        item if isinstance(item, str) else str(item.get("name_uz") or item.get("name") or "")
        for item in _as_list(preferences.get("disliked_foods"))
    ]
    dislikes = [item.strip() for item in dislikes if item and item.strip()]
    if not dislikes and profile and profile.disliked_foods:
        dislikes = [str(item).strip() for item in profile.disliked_foods if str(item).strip()]

    gender_raw = identity.get("gender") or (profile.gender if profile else "female")
    if gender_raw not in ("male", "female"):
        gender_raw = "male" if str(gender_raw).lower().startswith("m") else "female"
    age = metrics.get("age") or identity.get("age")
    if identity.get("birth_date"):
        try:
            age = _exact_age_from_birth_date(identity["birth_date"])
        except ValueError:
            pass
    if age is None and profile:
        age = profile.age
    height_cm = metrics.get("height_cm") or (profile.height_cm if profile else None)
    current_weight = metrics.get("current_weight_kg") or (
        profile.current_weight_kg if profile else None
    )
    target_weight = metrics.get("target_weight_kg") or (
        profile.target_weight_kg if profile else None
    )
    goal = metrics.get("goal") or (profile.goal if profile else "maintain")
    activity = schedule.get("activity_level") or (
        profile.activity_level if profile else "moderate"
    )
    meals_per_day = int(schedule.get("meals_per_day") or (profile.meals_per_day if profile else 4))
    medications = str(medical.get("medications") or (profile.medications if profile else "") or "").strip()
    return {
        "identity": identity,
        "metrics": metrics,
        "schedule": schedule,
        "medical": medical,
        "preferences": preferences,
        "consent": consent,
        "profile": profile,
        "age": int(age) if age is not None else 30,
        "gender": gender_raw,
        "height_cm": float(height_cm) if height_cm is not None else 165.0,
        "current_weight_kg": float(current_weight) if current_weight is not None else 70.0,
        "target_weight_kg": float(target_weight) if target_weight is not None else 70.0,
        "goal": str(goal),
        "pace": str(metrics.get("pace") or "moderate"),
        "activity_level": str(activity) if str(activity) in ACTIVITY_VALUES else "moderate",
        "meals_per_day": max(2, min(6, meals_per_day)),
        "conditions": conditions,
        "allergies": allergies,
        "dislikes": dislikes,
        "is_pregnant": bool(medical.get("is_pregnant")),
        "is_breastfeeding": bool(medical.get("is_breastfeeding")),
        "medications": medications,
        "clinician_table_id": medical.get("clinician_table_id") or medical.get("doctor_table_id"),
    }


def _time_to_minutes(value: str | None, default_minutes: int) -> int:
    if not value:
        return default_minutes
    try:
        text = str(value).strip()
        parts = text.split(":")
        hours = int(parts[0]) % 24
        minutes = int(parts[1]) if len(parts) > 1 else 0
        return hours * 60 + max(0, min(59, minutes))
    except (ValueError, IndexError):
        return default_minutes


def _format_minutes(total: int) -> str:
    total = total % (24 * 60)
    return f"{total // 60:02d}:{total % 60:02d}"


def _window_from_pref(pref: Any, default_center: int) -> dict[str, str]:
    if isinstance(pref, str) and _HHMM_PATTERN.match(pref.strip()):
        center = _time_to_minutes(pref, default_center)
        return {"start_time": _format_minutes(center - 30), "end_time": _format_minutes(center + 30)}
    if isinstance(pref, dict):
        if pref.get("start_time") and pref.get("end_time"):
            s = _time_to_minutes(str(pref["start_time"]), default_center - 30)
            e = _time_to_minutes(str(pref["end_time"]), default_center + 30)
            return {"start_time": _format_minutes(s), "end_time": _format_minutes(e)}
        if pref.get("time"):
            center = _time_to_minutes(str(pref["time"]), default_center)
            return {"start_time": _format_minutes(center - 30), "end_time": _format_minutes(center + 30)}
    return {
        "start_time": _format_minutes(default_center - 30),
        "end_time": _format_minutes(default_center + 30),
    }


def compute_meal_windows(
    *,
    wake_time: str | None,
    sleep_time: str | None,
    shift_type: str,
    meal_count: int,
    work_start: str | None = None,
    work_end: str | None = None,
    preferred_windows: dict[str, Any] | None = None,
) -> dict[str, Any]:
    """Derive circadian meal windows from wake/sleep, work/class window, shift type, and preferences."""
    wake = _time_to_minutes(wake_time, 7 * 60)
    sleep = _time_to_minutes(sleep_time, 23 * 60)
    if sleep <= wake:
        sleep += 24 * 60
    awake = max(8 * 60, sleep - wake)
    prefs = preferred_windows if isinstance(preferred_windows, dict) else {}

    breakfast_center = wake + 45
    supper_center = sleep - 120
    lunch_center = breakfast_center + round((supper_center - breakfast_center) * 0.48)

    if work_start and work_end:
        w_start = _time_to_minutes(work_start, wake + 120)
        w_end = _time_to_minutes(work_end, w_start + 540)
        if w_start < wake - 120:
            w_start += 24 * 60
        if w_end <= w_start:
            w_end += 24 * 60
        # Place lunch near work midpoint if work spans the daytime/shift middle
        if w_end > wake + 120 and w_start < sleep - 120:
            work_mid = (w_start + w_end) // 2
            lunch_center = max(breakfast_center + 180, min(supper_center - 150, work_mid))
        # Ensure supper is after work_end when shift ends close to evening
        if w_end > supper_center - 45 and w_end < sleep - 45:
            supper_center = min(sleep - 75, max(lunch_center + 180, w_end + 35))

    count = max(2, min(6, meal_count))
    snack_count = max(0, count - 3)
    snack_centers: list[int] = []
    if snack_count >= 1:
        snack_centers.append((breakfast_center + lunch_center) // 2)
    if snack_count >= 2:
        snack_centers.append((lunch_center + supper_center) // 2)
    if snack_count >= 3:
        late = min(sleep - 60, supper_center + 120)
        if late <= supper_center + 60:
            late = breakfast_center + 150
        snack_centers.append(late)

    slots: dict[str, Any] = {
        "breakfast": {
            "key": "breakfast",
            "title_uz": SLOT_TITLES["breakfast"],
            **_window_from_pref(prefs.get("breakfast"), breakfast_center),
        },
        "lunch": {
            "key": "lunch",
            "title_uz": SLOT_TITLES["lunch"],
            **_window_from_pref(prefs.get("lunch"), lunch_center),
        },
        "supper": {
            "key": "supper",
            "title_uz": SLOT_TITLES["supper"],
            **_window_from_pref(prefs.get("supper"), supper_center),
        },
    }
    snack_labels = ["Erta tamaddi", "Tushdan keyingi tamaddi", "Kechki yengil tamaddi"]
    if snack_centers:
        snacks_list: list[dict[str, str]] = []
        for idx, center in enumerate(snack_centers):
            key = f"snack_{idx + 1}"
            win = _window_from_pref(prefs.get(key) or (prefs.get("snack") if idx == 0 else None), center)
            snacks_list.append(
                {
                    "key": key,
                    "title_uz": snack_labels[min(idx, 2)],
                    **win,
                }
            )
        slots["snacks"] = snacks_list
    return slots


def evaluate_assignment(
    db: Session,
    user: User,
    *,
    trigger_reason: str = "Onboarding yakunlandi",
    persist: bool = True,
    commit: bool = True,
) -> DietAssignment:
    row = get_or_create_onboarding(db, user.id)
    inputs = _extract_inputs(db, user, row)
    catalog = {
        item.slug: item
        for item in db.scalars(select(MedicalConditionCatalog)).all()
    }

    reasons: list[str] = []
    review_reasons: list[str] = []
    clinician_table = inputs.get("clinician_table_id")
    if clinician_table is not None:
        try:
            clinician_table = int(clinician_table)
        except (TypeError, ValueError):
            clinician_table = None
    if clinician_table is not None and 1 <= clinician_table <= 15:
        primary_id = clinician_table
        source = "clinician_override"
        table = db.get(DietTable, primary_id)
        reasons.append(
            f"Shifokor tomonidan tayinlangan parhez stoli №{primary_id}"
            + (f" — {table.title_uz}" if table else "")
            + "."
        )
    else:
        candidates: list[tuple[float, int, str, str]] = []
        status_factor = {"active": 3.0, "chronic_remission": 1.8, "past_history": 1.0}
        for item in inputs["conditions"]:
            slug = item["slug"]
            if slug == "none":
                continue
            cond = catalog.get(slug)
            if cond is None:
                continue
            score = cond.priority_weight * status_factor.get(item["status"], 1.0)
            candidates.append((score, cond.default_diet_table_id, slug, item["status"]))
        if candidates:
            candidates.sort(key=lambda value: (-value[0], value[1]))
            primary_id = candidates[0][1]
            source = "rule_engine"
            for _score, table_id, slug, status in candidates[:4]:
                cond = catalog[slug]
                status_uz = {
                    "active": "faol",
                    "chronic_remission": "surunkali remissiyada",
                    "past_history": "o'tmishda bo'lgan",
                }.get(status, status)
                if table_id == primary_id:
                    reasons.append(
                        f"{cond.name_uz} ({status_uz}) — Parhez stoli №{primary_id} tanlandi."
                    )
        else:
            primary_id = 15
            source = "rule_engine"
            reasons.append(
                "Faol yoki surunkali dietaga oid kasallik ko'rsatilmadi — Parhez stoli №15 (umumiy sog'lom ratsion)."
            )

    secondary_ids: list[int] = []
    for item in inputs["conditions"]:
        cond = catalog.get(item["slug"])
        if cond and cond.default_diet_table_id != primary_id and cond.default_diet_table_id not in secondary_ids:
            if item["status"] in ("active", "chronic_remission"):
                secondary_ids.append(cond.default_diet_table_id)
    secondary_ids = secondary_ids[:4]

    goal = GOAL_MAP.get(inputs["goal"], NutritionGoal.MAINTAIN)

    # Comprehensive safety & conflict detection
    restrictive_tables = {1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 13, 14}
    condition_slugs = {item["slug"] for item in inputs["conditions"]}
    if "gestational_diabetes" in condition_slugs:
        review_reasons.append(
            "Homiladorlik (gestatsion) diabeti aniqlangan — endokrinolog va dietolog nazorati shart."
        )
    elif (inputs["is_pregnant"] or inputs["is_breastfeeding"]) and (
        primary_id in restrictive_tables or goal == NutritionGoal.LOSE
    ):
        state = "homiladorlik" if inputs["is_pregnant"] else "emiziklik"
        review_reasons.append(
            f"{state.capitalize()} holatida cheklovchi parhez (№{primary_id}) yoki kaloriya tanqisligi shifokor nazoratini talab qiladi."
        )

    if (primary_id == 7 and 11 in secondary_ids) or (primary_id == 11 and 7 in secondary_ids):
        review_reasons.append(
            "Buyrak kasalligi (№7) va tiklanish davri (№11) o'zaro ziddiyatli — dietolog ko'rigi kerak."
        )

    if inputs["age"] < 18:
        review_reasons.append(
            f"Foydalanuvchi voyaga yetmagan ({inputs['age']} yosh) — 14–17 yoshli foydalanuvchilar uchun shifokor/ota-ona nazorati tavsiya etiladi."
        )

    if inputs["pace"] == "doctor_guided":
        review_reasons.append(
            "'Shifokor nazoratida' vazn sur'ati tanlangan — kunlik me'yor mutaxassis tasdig'ini talab qiladi."
        )

    med_raw = inputs["medications"]
    if med_raw:
        med_lower = normalize_uzbek_latin(med_raw)
        if any(k in med_lower for k in ("insulin", "metformin", "glimepirid", "gliclazid")):
            review_reasons.append(
                f"Dori o'zaro ta'siri ({med_raw}): qand tushiruvchi preparatlar bilan uglevod va ovqat vaqtini shifokor bilan muvofiqlashtirish shart."
            )
        elif any(k in med_lower for k in ("varfarin", "warfarin", "aspirin", "klopidogrel", "antikoagulyant")):
            review_reasons.append(
                f"Dori o'zaro ta'siri ({med_raw}): ko'kat va K vitaminiga boy mahsulotlar me'yori shifokor nazoratida bo'lishi kerak."
            )
        elif any(k in med_lower for k in ("diuretik", "furosemid", "spironolakton", "torasemid")):
            review_reasons.append(
                f"Dori o'zaro ta'siri ({med_raw}): siydik haydovchi dorilar bilan kaliy, natriy va suyuqlik balansi shifokor ko'rigini talab qiladi."
            )
        elif primary_id != 15:
            review_reasons.append(
                f"Doimiy dori vositasi ({med_raw}) qayd etilgan — terapevtik parhez bilan mosligini shifokor bilan tekshiring."
            )

    active_conditions = [c for c in inputs["conditions"] if c["status"] == "active" and c["slug"] != "none"]
    if len(active_conditions) >= 3:
        review_reasons.append(
            "Bir vaqtning o'zida 3 ta yoki undan ortiq faol holat qayd etilgan — individual reja kerak."
        )
    height_m = inputs["height_cm"] / 100.0
    bmi = inputs["current_weight_kg"] / (height_m * height_m) if height_m > 0 else 0
    if bmi and (bmi < 16 or bmi > 40):
        review_reasons.append(
            f"Tana massasi indeksi {bmi:.1f} — shifokor yoki dietolog bilan maslahatlashish tavsiya etiladi."
        )
    severe_allergies = [
        item for item in inputs["allergies"] if item["severity"] == "severe_anaphylaxis"
    ]
    if severe_allergies or len(inputs["allergies"]) >= 3:
        review_reasons.append(
            "Allergiya profili jiddiy — taom tarkibini shifokor bilan tekshirish kerak."
        )
    if inputs["medical"].get("other_conditions") and not candidates_present(inputs):
        review_reasons.append(
            "Qo'shimcha kasallik izohlari mavjud — dietolog tekshiruvi tavsiya etiladi."
        )

    calc = calculate_mifflin_st_jeor_targets(
        age=inputs["age"],
        gender=Gender(inputs["gender"]),
        height_cm=inputs["height_cm"],
        weight_kg=inputs["current_weight_kg"],
        activity_level=ActivityLevel(inputs["activity_level"]),
        goal=goal,
    )
    target_kcal = calc.target_kcal
    protein_g = calc.protein_g
    fat_g = calc.fat_g
    carbs_g = calc.carbs_g
    water_ml = calc.water_ml
    table = db.get(DietTable, primary_id)
    if primary_id == 7:
        protein_g = max(35, round(inputs["current_weight_kg"] * 0.8))
    if primary_id == 9:
        carbs_g = max(80, round(carbs_g * 0.85))
        fat_g = max(35, round(fat_g * 1.1))
    if primary_id == 8 and goal != NutritionGoal.LOSE:
        target_kcal = max(1200 if inputs["gender"] == "female" else 1500, target_kcal - 350)
    if primary_id == 11:
        target_kcal = max(target_kcal, calc.tdee_kcal + 300)
        protein_g = max(protein_g, round(inputs["current_weight_kg"] * 1.8))

    meal_count = table.recommended_meal_count if table else max(3, min(6, inputs["meals_per_day"]))
    if inputs["meals_per_day"] > meal_count:
        meal_count = inputs["meals_per_day"]

    sched = inputs["schedule"]
    shift_value = str(sched.get("shift_type") or sched.get("schedule_pattern") or "standard_day")
    windows = compute_meal_windows(
        wake_time=sched.get("wake_time"),
        sleep_time=sched.get("sleep_time"),
        shift_type=shift_value,
        meal_count=meal_count,
        work_start=sched.get("work_start"),
        work_end=sched.get("work_end"),
        preferred_windows=(
            sched.get("preferred_meal_windows")
            or sched.get("preferred_windows")
            or sched.get("meal_windows")
        ),
    )
    if shift_value.endswith("shift"):
        work_note = (
            f" ({sched['work_start']}–{sched['work_end']} ish smenasi)"
            if sched.get("work_start") and sched.get("work_end")
            else ""
        )
        reasons.append(
            f"Kundalik rejim ({shift_value}){work_note} asosida ovqat vaqtlari "
            f"{sched.get('wake_time') or '07:00'}–{sched.get('sleep_time') or '23:00'} uyqu davriga moslashtirildi."
        )
    targets = {
        "bmr_kcal": calc.bmr_kcal,
        "tdee_kcal": calc.tdee_kcal,
        "target_kcal": int(target_kcal),
        "protein_g": int(protein_g),
        "fat_g": int(fat_g),
        "carbs_g": int(carbs_g),
        "water_ml": int(water_ml),
        "sodium_limit_mg": table.sodium_limit_mg if table else 2300,
        "sugar_limit_g": table.sugar_limit_g if table else 35,
        "fiber_target_g": table.fiber_target_g if table else 25,
        "bmi": round(bmi, 1) if bmi else None,
        "meal_count": meal_count,
    }

    if persist:
        now = utc_now()
        previous = db.scalars(
            select(DietAssignment).where(
                DietAssignment.user_id == user.id, DietAssignment.active.is_(True)
            )
        ).all()
        for old in previous:
            old.active = False
            old.superseded_at = now
        assignment = DietAssignment(
            user_id=user.id,
            primary_table_id=primary_id,
            secondary_table_ids=secondary_ids,
            assignment_source=source,
            assignment_reasons=reasons,
            needs_dietitian_review=len(review_reasons) > 0,
            review_reasons=review_reasons,
            computed_targets=targets,
            meal_schedule_windows=windows,
            active=True,
            trigger_reason=trigger_reason,
        )
        db.add(assignment)
        row.completed_at = row.completed_at or now
        db.flush()
        if commit:
            db.commit()
            db.refresh(assignment)
        return assignment

    return DietAssignment(
        id=0,
        user_id=user.id,
        primary_table_id=primary_id,
        secondary_table_ids=secondary_ids,
        assignment_source=source,
        assignment_reasons=reasons,
        needs_dietitian_review=len(review_reasons) > 0,
        review_reasons=review_reasons,
        computed_targets=targets,
        meal_schedule_windows=windows,
        active=True,
        trigger_reason=trigger_reason,
    )


def candidates_present(inputs: dict[str, Any]) -> bool:
    return any(item["slug"] != "none" for item in inputs["conditions"])


def get_active_assignment(db: Session, user_id: int) -> DietAssignment | None:
    return db.scalar(
        select(DietAssignment)
        .where(DietAssignment.user_id == user_id, DietAssignment.active.is_(True))
        .order_by(DietAssignment.id.desc())
        .limit(1)
    )


def table_to_payload(table: DietTable) -> dict[str, Any]:
    return {
        "id": table.id,
        "code": table.code,
        "title_uz": table.title_uz,
        "summary_uz": table.summary_uz,
        "indications_uz": table.indications_uz,
        "allowed_uz": table.allowed_uz,
        "avoid_uz": table.avoid_uz,
        "sample_menu_uz": table.sample_menu_uz,
        "allowed_methods": table.allowed_methods,
        "banned_methods": table.banned_methods,
        "sodium_limit_mg": table.sodium_limit_mg,
        "sugar_limit_g": table.sugar_limit_g,
        "fiber_target_g": table.fiber_target_g,
        "recommended_meal_count": table.recommended_meal_count,
        "clinical_notes_uz": table.clinical_notes_uz,
        "verified_by_dietitian": table.verified_by_dietitian,
        "review_status": table.review_status,
    }


def assignment_to_payload(db: Session, assignment: DietAssignment) -> dict[str, Any]:
    table = db.get(DietTable, assignment.primary_table_id)
    return {
        "id": assignment.id,
        "primary_table_id": assignment.primary_table_id,
        "primary_table_title_uz": table.title_uz if table else None,
        "secondary_table_ids": assignment.secondary_table_ids or [],
        "assignment_source": assignment.assignment_source,
        "assignment_reasons": assignment.assignment_reasons or [],
        "needs_dietitian_review": assignment.needs_dietitian_review,
        "review_reasons": assignment.review_reasons or [],
        "computed_targets": assignment.computed_targets or {},
        "meal_schedule_windows": assignment.meal_schedule_windows or {},
        "active": assignment.active,
        "reviewed_by_dietitian": table.verified_by_dietitian if table else False,
        "review_status": table.review_status if table else "pending_medical_review",
        "created_at": assignment.created_at,
        "superseded_at": assignment.superseded_at,
        "trigger_reason": assignment.trigger_reason,
    }


def _allergy_tokens(inputs: dict[str, Any]) -> list[dict[str, str]]:
    tokens: list[dict[str, str]] = []
    for item in inputs["allergies"]:
        slug = str(item.get("slug") or "").lower()
        name = str(item.get("name_uz") or slug)
        severity = str(item.get("severity") or "allergy")
        tokens.append(
            {
                "key": normalize_uzbek_latin(slug),
                "name_uz": name,
                "severity": severity,
            }
        )
    return [item for item in tokens if item["key"]]


_ALLERGY_ALIASES = {
    "nuts": ["yong'oq", "yongoq", "yeryongoq", "findiq", "bodom"],
    "yongoq": ["yong'oq", "yongoq", "yeryongoq", "findiq", "bodom"],
    "peanut": ["yeryong'oq", "yeryongoq", "yong'oq", "yongoq"],
    "yeryongoq": ["yeryong'oq", "yeryongoq", "yong'oq", "yongoq"],
    "dairy": ["sut", "qatiq", "tvorog", "suzma", "sariyog"],
    "milk": ["sut", "qatiq", "tvorog", "suzma", "sariyog"],
    "sut": ["sut", "qatiq", "tvorog", "suzma", "sariyog"],
    "laktoza": ["sut", "qatiq", "tvorog", "suzma", "sariyog"],
    "gluten": ["bug'doy", "suli", "bugdoy", "non", "manti", "lagmon", "somsa", "ugra", "chuchvara"],
    "wheat": ["bug'doy", "bugdoy", "non"],
    "tuxum": ["tuxum", "omlet"],
    "eggs": ["tuxum", "omlet"],
    "baliq": ["baliq", "sudak", "laqqa"],
    "fish": ["baliq", "sudak", "laqqa"],
    "seafood": ["baliq"],
    "dukkak": ["mosh", "noxat", "yeryongoq"],
    "legumes": ["mosh", "noxat", "yeryongoq"],
    "asal": ["asal"],
    "honey": ["asal"],
    "sitrus": ["limon"],
    "citrus": ["limon"],
}


def _matches_allergy(rule: DietTableSlotRule, token: dict[str, str]) -> bool:
    key = token["key"]
    tags = [normalize_uzbek_latin(tag) for tag in (rule.allergen_tags or [])]
    food = normalize_uzbek_latin(rule.food_name_uz)
    if key and (key in tags or any(key == tag or _term_matches(key, tag) for tag in tags if tag)):
        return True
    if key and _term_matches(key, food):
        return True
    for alias in _ALLERGY_ALIASES.get(key, []):
        if _term_matches(normalize_uzbek_latin(alias), food):
            return True
    return False


def _is_disliked(rule: DietTableSlotRule, dislikes: list[str]) -> bool:
    food = normalize_uzbek_latin(rule.food_name_uz)
    for dislike in dislikes:
        norm = normalize_uzbek_latin(dislike)
        if norm and (_term_matches(norm, food) or _term_matches(food, norm)):
            return True
    return False


def _rule_to_item(
    rule: DietTableSlotRule,
    *,
    reason_tag: str,
    reason_uz: str,
    severity: str,
    verified: bool,
    image_url: str | None = None,
) -> dict[str, Any]:
    return {
        "source_rule_id": rule.id,
        "food_name_uz": rule.food_name_uz,
        "name_uz": rule.food_name_uz,
        "dish_id": rule.dish_id,
        "ingredient_id": rule.ingredient_id,
        "image_url": image_url,
        "portion_g": rule.portion_g if rule.rule_type != "avoid" else None,
        "portion_unit": rule.portion_unit,
        "kcal": rule.kcal if rule.rule_type != "avoid" else None,
        "protein_g": rule.protein_g if rule.rule_type != "avoid" else None,
        "fat_g": rule.fat_g if rule.rule_type != "avoid" else None,
        "carbs_g": rule.carbs_g if rule.rule_type != "avoid" else None,
        "cooking_method": rule.cooking_method,
        "reason_tag": reason_tag,
        "reason_uz": reason_uz,
        "severity": severity,
        "verified_by_dietitian": verified,
    }


def resolve_slot_rules(
    db: Session,
    *,
    assignment: DietAssignment,
    inputs: dict[str, Any],
) -> dict[str, dict[str, list[dict[str, Any]]]]:
    primary = db.get(DietTable, assignment.primary_table_id)
    primary_rules = db.scalars(
        select(DietTableSlotRule)
        .where(DietTableSlotRule.diet_table_id == assignment.primary_table_id)
        .order_by(DietTableSlotRule.priority.desc(), DietTableSlotRule.id.asc())
    ).all()
    secondary_rules = []
    for table_id in assignment.secondary_table_ids or []:
        secondary_rules.extend(
            db.scalars(
                select(DietTableSlotRule)
                .where(DietTableSlotRule.diet_table_id == table_id)
                .order_by(DietTableSlotRule.priority.desc(), DietTableSlotRule.id.asc())
            ).all()
        )
    all_rules = [*primary_rules, *secondary_rules]
    dish_ids = {rule.dish_id for rule in all_rules if rule.dish_id is not None}
    ing_ids = {rule.ingredient_id for rule in all_rules if rule.ingredient_id is not None}
    dish_images: dict[int, str | None] = {}
    if dish_ids:
        for d_id, img_url in db.execute(
            select(Dish.id, Dish.image_url).where(Dish.id.in_(dish_ids))
        ).all():
            dish_images[d_id] = img_url
    ing_images: dict[int, str | None] = {}
    if ing_ids:
        for i_id, img_url in db.execute(
            select(Ingredient.id, Ingredient.image_url).where(Ingredient.id.in_(ing_ids))
        ).all():
            ing_images[i_id] = img_url
    secondary_avoid_names = {
        normalize_uzbek_latin(rule.food_name_uz)
        for rule in secondary_rules
        if rule.rule_type == "avoid"
    }
    secondary_limit_names = {
        normalize_uzbek_latin(rule.food_name_uz)
        for rule in secondary_rules
        if rule.rule_type == "limit"
    }
    allergy_tokens = _allergy_tokens(inputs)
    dislikes = inputs["dislikes"] or []
    verified = primary.verified_by_dietitian if primary else False

    result: dict[str, dict[str, list[dict[str, Any]]]] = {
        slot: {"can_eat": [], "limit": [], "avoid": []} for slot in SLOT_ORDER
    }
    seen: dict[str, set[str]] = {slot: set() for slot in SLOT_ORDER}

    def add(item: dict[str, Any], slot: str, bucket: str) -> None:
        target_slot = slot if slot in SLOT_ORDER else "snack"
        key = f"{bucket}:{normalize_uzbek_latin(str(item['food_name_uz']))}"
        if key in seen[target_slot]:
            return
        seen[target_slot].add(key)
        result[target_slot][bucket].append(item)

    for rule in all_rules:
        slot = rule.meal_slot if rule.meal_slot in SLOT_ORDER else "snack"
        is_secondary = rule.diet_table_id != assignment.primary_table_id
        norm_name = normalize_uzbek_latin(rule.food_name_uz)
        rule_image = (
            dish_images.get(rule.dish_id)
            if rule.dish_id is not None
            else (ing_images.get(rule.ingredient_id) if rule.ingredient_id is not None else None)
        )

        matched_allergy = next(
            (token for token in allergy_tokens if _matches_allergy(rule, token)), None
        )
        disliked = _is_disliked(rule, dislikes)
        if matched_allergy is not None:
            add(
                _rule_to_item(
                    rule,
                    reason_tag="allergy",
                    reason_uz=f"Allergiya: {matched_allergy['name_uz']} — bu mahsulot taqiqlanadi.",
                    severity="hard",
                    verified=verified,
                    image_url=rule_image,
                ),
                slot,
                "avoid",
            )
            continue
        if disliked:
            add(
                _rule_to_item(
                    rule,
                    reason_tag="user_dislike",
                    reason_uz="Foydalanuvchi cheklovi: siz yoqtirmaydigan taom ro'yxatdan chiqarildi.",
                    severity="hard",
                    verified=verified,
                    image_url=rule_image,
                ),
                slot,
                "avoid",
            )
            continue
        if rule.rule_type == "avoid":
            add(
                _rule_to_item(
                    rule,
                    reason_tag="secondary_condition" if is_secondary else "primary_table",
                    reason_uz=rule.reason_uz,
                    severity="hard",
                    verified=verified,
                    image_url=rule_image,
                ),
                slot,
                "avoid",
            )
            continue
        if secondary_avoid_names and norm_name in secondary_avoid_names and not is_secondary:
            add(
                _rule_to_item(
                    rule,
                    reason_tag="secondary_condition",
                    reason_uz="Qo'shimcha holat modifikatori: ushbu mahsulotni cheklash tavsiya etiladi.",
                    severity="hard",
                    verified=verified,
                    image_url=rule_image,
                ),
                slot,
                "avoid",
            )
            continue
        if rule.rule_type == "limit" or (norm_name in secondary_limit_names and not is_secondary):
            add(
                _rule_to_item(
                    rule,
                    reason_tag="secondary_condition" if is_secondary else "primary_table",
                    reason_uz=rule.reason_uz or "Me'yor bilan iste'mol qiling.",
                    severity="limit",
                    verified=verified,
                    image_url=rule_image,
                ),
                slot,
                "limit",
            )
            continue
        add(
            _rule_to_item(
                rule,
                reason_tag="secondary_condition" if is_secondary else "primary_table",
                reason_uz=rule.reason_uz or "Sizning parhez stolingizga mos ruxsat etilgan taom.",
                severity="limit",
                verified=verified,
                image_url=rule_image,
            ),
            slot,
            "can_eat",
        )
    return result


def _merge_windows_for_slots(
    windows: dict[str, Any], resolved: dict[str, dict[str, list[dict[str, Any]]]]
) -> list[dict[str, Any]]:
    slots: list[dict[str, Any]] = []
    ordered_keys = ["breakfast", "lunch", "supper"]
    for key in ordered_keys:
        win = windows.get(key) or {}
        slots.append(
            {
                "key": key,
                "title_uz": SLOT_TITLES[key],
                "start_time": win.get("start_time"),
                "end_time": win.get("end_time"),
                **resolved.get(key, {"can_eat": [], "limit": [], "avoid": []}),
            }
        )
    snack_windows = windows.get("snacks") or []
    if snack_windows:
        for idx, win in enumerate(snack_windows):
            slots.append(
                {
                    "key": win.get("key") or f"snack_{idx + 1}",
                    "title_uz": win.get("title_uz") or "Tamaddi",
                    "start_time": win.get("start_time"),
                    "end_time": win.get("end_time"),
                    **resolved.get("snack", {"can_eat": [], "limit": [], "avoid": []}),
                }
            )
    else:
        win = windows.get("snack")
        if win:
            slots.append(
                {
                    "key": "snack_1",
                    "title_uz": win.get("title_uz") or "Tamaddi",
                    "start_time": win.get("start_time"),
                    "end_time": win.get("end_time"),
                    **resolved.get("snack", {"can_eat": [], "limit": [], "avoid": []}),
                }
            )
    for slot in slots:
        if not slot["can_eat"] and not slot["limit"] and not slot["avoid"]:
            slot["empty_notice_uz"] = "Ushbu bo'lim bo'yicha ma'lumotlar tekshirilmoqda / to'ldirilmoqda."
    return slots


def _build_suggested_meals(
    db: Session,
    *,
    primary: DietTable | None,
    resolved: dict[str, dict[str, list[dict[str, Any]]]],
    inputs: dict[str, Any],
    limit: int = 12,
) -> list[dict[str, Any]]:
    """Build concrete dish cards matching the assigned diet table and exclusion filters."""
    allergy_keys = {t["key"] for t in _allergy_tokens(inputs) if t.get("key")}
    dislike_norms = {
        normalize_uzbek_latin(d) for d in (inputs.get("dislikes") or []) if d
    }
    avoid_norms = {
        normalize_uzbek_latin(str(item["food_name_uz"]))
        for slot_data in resolved.values()
        for item in slot_data.get("avoid", [])
    }

    def _dish_allowed(dish: Dish) -> bool:
        dish_allergens = {normalize_uzbek_latin(a) for a in (dish.allergens or [])}
        if allergy_keys and (dish_allergens & allergy_keys):
            return False
        for key in allergy_keys:
            if _term_matches(key, dish.search_text_normalized):
                return False
            for alias in _ALLERGY_ALIASES.get(key, []):
                if _term_matches(normalize_uzbek_latin(alias), dish.search_text_normalized):
                    return False
        for dl in dislike_norms:
            if _term_matches(dl, dish.name_normalized) or _term_matches(dl, dish.search_text_normalized):
                return False
        for av in avoid_norms:
            if _term_matches(av, dish.name_normalized) or _term_matches(dish.name_normalized, av):
                return False
        return True

    dishes_by_id = {d.id: d for d in db.scalars(select(Dish).order_by(Dish.id.asc())).all()}
    suggested: list[dict[str, Any]] = []
    seen_dish_ids: set[int] = set()

    verified_table = primary.verified_by_dietitian if primary else False
    table_num = primary.id if primary else None

    for slot_key in SLOT_ORDER:
        for item in resolved.get(slot_key, {}).get("can_eat", []):
            d_id = item.get("dish_id")
            if d_id is None or d_id in seen_dish_ids:
                continue
            dish = dishes_by_id.get(d_id)
            if dish is None or not _dish_allowed(dish):
                continue
            seen_dish_ids.add(dish.id)
            factor = dish.default_portion_g / 100.0
            suggested.append(
                {
                    "source_rule_id": item.get("source_rule_id"),
                    "food_name_uz": dish.name_uz,
                    "name_uz": dish.name_uz,
                    "dish_id": dish.id,
                    "ingredient_id": item.get("ingredient_id"),
                    "image_url": dish.image_url,
                    "portion_g": float(item.get("portion_g") or dish.default_portion_g),
                    "portion_unit": item.get("portion_unit") or dish.default_portion_unit,
                    "kcal": float(item.get("kcal") or round(dish.kcal_per_100g * factor)),
                    "protein_g": float(item.get("protein_g") or round(dish.protein_g_per_100g * factor, 1)),
                    "fat_g": float(item.get("fat_g") or round(dish.fat_g_per_100g * factor, 1)),
                    "carbs_g": float(item.get("carbs_g") or round(dish.carbs_g_per_100g * factor, 1)),
                    "cooking_method": item.get("cooking_method"),
                    "reason_tag": item.get("reason_tag") or "primary_table",
                    "reason_uz": item.get("reason_uz")
                    or (f"Parhez stoli №{table_num} uchun mos taom." if table_num else "Sizning ratsioningizga mos taom."),
                    "severity": "limit",
                    "verified_by_dietitian": bool(verified_table and dish.verified_by_dietitian),
                }
            )
            if len(suggested) >= limit:
                return suggested

    for dish in dishes_by_id.values():
        if dish.id in seen_dish_ids or not _dish_allowed(dish):
            continue
        seen_dish_ids.add(dish.id)
        factor = dish.default_portion_g / 100.0
        suggested.append(
            {
                "source_rule_id": None,
                "food_name_uz": dish.name_uz,
                "name_uz": dish.name_uz,
                "dish_id": dish.id,
                "ingredient_id": None,
                "image_url": dish.image_url,
                "portion_g": float(dish.default_portion_g),
                "portion_unit": dish.default_portion_unit,
                "kcal": float(round(dish.kcal_per_100g * factor)),
                "protein_g": float(round(dish.protein_g_per_100g * factor, 1)),
                "fat_g": float(round(dish.fat_g_per_100g * factor, 1)),
                "carbs_g": float(round(dish.carbs_g_per_100g * factor, 1)),
                "cooking_method": None,
                "reason_tag": "primary_table",
                "reason_uz": (
                    f"Parhez stoli №{table_num} talablariga va cheklovlaringizga mos o'zbek taomi."
                    if table_num
                    else "Cheklovlaringizga mos tavsiya etilgan taom."
                ),
                "severity": "limit",
                "verified_by_dietitian": bool(verified_table and dish.verified_by_dietitian),
            }
        )
        if len(suggested) >= limit:
            break
    return suggested


def build_kundalik(
    db: Session, user: User, day: date | None = None
) -> dict[str, Any]:
    row, missing_steps, missing_fields, backfilled = ensure_onboarding_ready(db, user)
    if missing_steps:
        raise AppError(
            ErrorCode.ONBOARDING_INCOMPLETE,
            "Onboarding to'liq yakunlanmagan. Kundalik bo'limidan foydalanish uchun barcha bosqichlarni to'ldiring.",
            status_code=409,
            details={"missing_steps": missing_steps, "missing_fields": missing_fields},
        )
    assignment = get_active_assignment(db, user.id)
    if assignment is None:
        assignment = evaluate_assignment(db, user, trigger_reason="Kundalik ochildi")
    elif backfilled:
        db.commit()
    inputs = _extract_inputs(db, user, row)
    primary = db.get(DietTable, assignment.primary_table_id)
    if primary is None:
        primary = db.get(DietTable, 15)
    secondary_tables = [
        table
        for table_id in (assignment.secondary_table_ids or [])
        if (table := db.get(DietTable, table_id)) is not None
    ]
    resolved = resolve_slot_rules(db, assignment=assignment, inputs=inputs)
    meal_slots = _merge_windows_for_slots(assignment.meal_schedule_windows or {}, resolved)
    suggested_meals = _build_suggested_meals(
        db, primary=primary, resolved=resolved, inputs=inputs
    )
    day = day or date.today()
    consumed_kcal = sum(
        float(item.kcal or 0)
        for item in db.scalars(
            select(FoodLog).where(
                FoodLog.user_id == user.id, FoodLog.logged_date == day
            )
        ).all()
    )
    water_ml = sum(
        item.amount_ml
        for item in db.scalars(
            select(WaterLog).where(
                WaterLog.user_id == user.id, WaterLog.logged_date == day
            )
        ).all()
    )
    targets = assignment.computed_targets or {}
    return {
        "date": day,
        "table": table_to_payload(primary),
        "secondary_tables": [table_to_payload(table) for table in secondary_tables],
        "assignment": assignment_to_payload(db, assignment),
        "needs_dietitian_review": assignment.needs_dietitian_review,
        "review_reasons": assignment.review_reasons or [],
        "assignment_reasons": assignment.assignment_reasons or [],
        "targets": targets,
        "today": {
            "consumed_kcal": round(consumed_kcal),
            "target_kcal": targets.get("target_kcal"),
            "remaining_kcal": max(0, round(float(targets.get("target_kcal") or 0) - consumed_kcal)),
            "water_ml": water_ml,
            "water_target_ml": targets.get("water_ml"),
        },
        "meal_slots": meal_slots,
        "suggested_meals": suggested_meals,
        "notice_uz": "Bu ma'lumotlar umumiy axborot uchun; tibbiy tashxis yoki shifokor retseptini almashtirmaydi.",
        "verified_by_dietitian": primary.verified_by_dietitian if primary else False,
        "review_status": primary.review_status if primary else "pending_medical_review",
    }


def _term_matches(term: str, text: str) -> bool:
    """Match term using word-token boundaries so 'osh' never matches 'gosht'."""
    if not term or not text:
        return False
    if term == text:
        return True
    term_tokens = term.split()
    text_tokens = text.split()
    if len(term_tokens) == 1:
        tok = term_tokens[0]
        if tok in text_tokens:
            return True
        return len(tok) >= 5 and any(word.startswith(tok) for word in text_tokens)
    return bool(re.search(rf"(?<!\w){re.escape(term)}(?!\w)", text))


def lookup_dish_and_ingredient(
    db: Session, query: str
) -> tuple[Dish | None, Ingredient | None, list[str], set[str]]:
    """Find best matching dish & ingredient using Uzbek normalization and osh<->palov synonyms."""
    query_clean = query.strip()
    normalized = normalize_uzbek_latin(query_clean)
    terms = expand_uzbek_search_terms(query_clean) or ([normalized] if normalized else [])

    dish: Dish | None = None
    ingredient: Ingredient | None = None
    for term in terms:
        if not term:
            continue
        if dish is None:
            candidates = db.scalars(
                select(Dish).where(Dish.search_text_normalized.contains(term))
            ).all()
            matching = [
                r
                for r in candidates
                if _term_matches(term, r.name_normalized)
                or _term_matches(term, r.search_text_normalized)
            ]
            if matching:
                matching.sort(
                    key=lambda r: (
                        0 if r.name_normalized == term else 1,
                        0
                        if term in {normalize_uzbek_latin(s) for s in (r.synonyms or [])}
                        else 1,
                        0 if _term_matches(term, r.name_normalized) else 1,
                        r.id,
                    )
                )
                dish = matching[0]
            if dish is None and term in ("osh", "palov"):
                dish = next((r for r in candidates if "palov" in r.slug), None)
        if ingredient is None:
            ing_candidates = db.scalars(
                select(Ingredient).where(Ingredient.name_normalized.contains(term))
            ).all()
            ingredient = next(
                (r for r in ing_candidates if r.name_normalized == term),
                None,
            ) or next(
                (r for r in ing_candidates if _term_matches(term, r.name_normalized)),
                None,
            )
        if ingredient is not None and dish is not None:
            break

    matched_names = {
        normalized,
        normalize_uzbek_latin(dish.name_uz) if dish else "",
        normalize_uzbek_latin(ingredient.name_uz) if ingredient else "",
    }
    matched_names = {name for name in matched_names if name}
    matched_names.update(terms)
    return dish, ingredient, terms, matched_names


def evaluate_food_for_tables(
    db: Session,
    query: str,
    table_ids: tuple[int, ...] = (1, 9),
) -> dict[str, Any]:
    """Look up a dish/ingredient and compute rule verdicts for selected Pevzner tables."""
    table_labels = {
        1: "Stol №1 — Oshqozon",
        5: "Stol №5 — Jigar",
        8: "Stol №8 — Ozish",
        9: "Stol №9 — Diabet",
    }
    dish, ingredient, _terms, matched_names = lookup_dish_and_ingredient(db, query)
    if dish is None and ingredient is None:
        return {"found": False, "verdicts": []}

    verdict_uz_map = {
        "forbidden": "Taqiqlanadi",
        "limited": "Me'yorida",
        "allowed": "Ruxsat etiladi",
        "unknown": "Jadvalda alohida ko'rsatilmagan",
    }
    verdicts: list[dict[str, Any]] = []
    for table_id in table_ids:
        rules = db.scalars(
            select(DietTableSlotRule)
            .where(DietTableSlotRule.diet_table_id == table_id)
            .order_by(DietTableSlotRule.priority.desc(), DietTableSlotRule.id.asc())
        ).all()
        buckets: dict[str, list[DietTableSlotRule]] = {
            "forbidden": [],
            "limited": [],
            "allowed": [],
        }
        rule_map = {"avoid": "forbidden", "limit": "limited", "allow": "allowed"}
        for rule in rules:
            target = rule_map.get(rule.rule_type)
            if not target:
                continue
            item_name = normalize_uzbek_latin(rule.food_name_uz or "")
            id_match = (dish is not None and rule.dish_id == dish.id) or (
                ingredient is not None and rule.ingredient_id == ingredient.id
            )
            text_match = any(
                _term_matches(name, item_name) or _term_matches(item_name, name)
                for name in matched_names
                if name and item_name
            )
            if id_match or text_match:
                buckets[target].append(rule)

        chosen_verdict = "unknown"
        reason_uz = ""
        for verdict_key in ("forbidden", "limited", "allowed"):
            if buckets[verdict_key]:
                chosen_verdict = verdict_key
                reason_uz = buckets[verdict_key][0].reason_uz or ""
                break

        verdicts.append(
            {
                "table_id": table_id,
                "short_label": table_labels.get(table_id, f"Stol №{table_id}"),
                "verdict": chosen_verdict,
                "verdict_uz": verdict_uz_map[chosen_verdict],
                "reason_uz": reason_uz,
            }
        )

    if dish is not None:
        portion = dish.default_portion_g or 100
        factor = portion / 100.0
        return {
            "found": True,
            "name_uz": dish.name_uz,
            "portion_g": portion,
            "kcal": round(dish.kcal_per_100g * factor),
            "protein_g": round(dish.protein_g_per_100g * factor, 1),
            "fat_g": round(dish.fat_g_per_100g * factor, 1),
            "carbs_g": round(dish.carbs_g_per_100g * factor, 1),
            "verdicts": verdicts,
        }

    assert ingredient is not None
    return {
        "found": True,
        "name_uz": ingredient.name_uz,
        "portion_g": 100,
        "kcal": round(ingredient.kcal_per_100g),
        "protein_g": round(ingredient.protein_per_100g, 1),
        "fat_g": round(ingredient.fat_per_100g, 1),
        "carbs_g": round(ingredient.carbs_per_100g, 1),
        "verdicts": verdicts,
    }


def check_food(db: Session, user: User, query: str) -> dict[str, Any]:
    row, missing_steps, missing_fields, backfilled = ensure_onboarding_ready(db, user)
    if missing_steps:
        raise AppError(
            ErrorCode.ONBOARDING_INCOMPLETE,
            "Onboarding to'liq yakunlanmagan.",
            status_code=409,
            details={"missing_steps": missing_steps, "missing_fields": missing_fields},
        )
    assignment = get_active_assignment(db, user.id)
    if assignment is None:
        assignment = evaluate_assignment(db, user, trigger_reason="Kundalik ochildi")
    elif backfilled:
        db.commit()
    inputs = _extract_inputs(db, user, row)
    resolved = resolve_slot_rules(db, assignment=assignment, inputs=inputs)
    query_clean = query.strip()
    normalized = normalize_uzbek_latin(query_clean)
    dish, ingredient, terms, matched_names = lookup_dish_and_ingredient(db, query_clean)

    table_id = assignment.primary_table_id
    reasons: list[dict[str, str]] = []
    verdict = "unknown"
    matched_name = dish.name_uz if dish else (ingredient.name_uz if ingredient else None)
    safe_portion = None

    # Include dish ingredients in allergy check
    dish_ing_names: list[str] = []
    if dish is not None:
        for di in db.scalars(select(DishIngredient).where(DishIngredient.dish_id == dish.id)).all():
            dish_ing_names.append(normalize_uzbek_latin(di.ingredient_name_uz))

    allergy_tokens = _allergy_tokens(inputs)
    for token in allergy_tokens:
        key = token["key"]
        aliases = [normalize_uzbek_latin(a) for a in _ALLERGY_ALIASES.get(key, [])]
        search_keys = [key, *aliases]
        if (
            any(
                _term_matches(sk, name) or _term_matches(name, sk)
                for sk in search_keys
                for name in [*matched_names, *dish_ing_names]
                if sk and name
            )
            or (dish and any(normalize_uzbek_latin(a) in search_keys for a in dish.allergens))
            or (
                ingredient
                and ingredient.allergen_tag
                and normalize_uzbek_latin(ingredient.allergen_tag) in search_keys
            )
        ):
            verdict = "forbidden"
            reasons.append(
                {
                    "reason_tag": "allergy",
                    "reason_uz": f"Allergiya: {token['name_uz']} — taqiqlanadi.",
                    "severity": "hard",
                }
            )

    for dislike in inputs["dislikes"]:
        norm_dislike = normalize_uzbek_latin(dislike)
        if norm_dislike and any(
            _term_matches(norm_dislike, term) or _term_matches(term, norm_dislike)
            for term in matched_names
        ):
            verdict = "forbidden"
            reasons.append(
                {
                    "reason_tag": "user_dislike",
                    "reason_uz": "Foydalanuvchi cheklovi: siz yoqtirmaydigan taom.",
                    "severity": "hard",
                }
            )

    buckets: dict[str, list[dict[str, Any]]] = {
        "allowed": [],
        "limited": [],
        "forbidden": [],
    }
    for slot_data in resolved.values():
        for bucket_name, target in (
            ("can_eat", "allowed"),
            ("limit", "limited"),
            ("avoid", "forbidden"),
        ):
            for item in slot_data[bucket_name]:
                item_name = normalize_uzbek_latin(str(item.get("food_name_uz") or ""))
                id_match = (dish and item.get("dish_id") == dish.id) or (
                    ingredient and item.get("ingredient_id") == ingredient.id
                )
                text_match = any(
                    _term_matches(term, item_name) or _term_matches(item_name, term)
                    for term in matched_names
                    if term
                )
                if id_match or text_match:
                    if not any(existing["food_name_uz"] == item["food_name_uz"] for existing in buckets[target]):
                        buckets[target].append(item)

    ordered_buckets = [
        ("forbidden", "forbidden"),
        ("limited", "limited"),
        ("allowed", "allowed"),
    ]
    for bucket_name, verdict_name in ordered_buckets:
        if not buckets[bucket_name]:
            continue
        if verdict != "forbidden":
            verdict = verdict_name
        for item in buckets[bucket_name][:3]:
            reasons.append(
                {
                    "reason_tag": item.get("reason_tag", "primary_table"),
                    "reason_uz": item.get("reason_uz", ""),
                    "severity": item.get("severity", "limit"),
                }
            )
            if safe_portion is None and item.get("portion_g"):
                safe_portion = f"{round(float(item['portion_g']))} g — {item.get('cooking_method') or 'qaynatilgan'}"
        if matched_name is None:
            matched_name = buckets[bucket_name][0].get("food_name_uz")
        break

    # Explicitly report unknown/not-found without fabricating generic consumption advice
    if not reasons:
        verdict = "unknown"
        if dish is None and ingredient is None:
            matched_name = None
            reasons = []
            verdict_label = "Bazada topilmadi"
        else:
            verdict_label = "Jadvalda ko'rsatilmagan"
            reasons = [
                {
                    "reason_tag": "not_in_table_rules",
                    "reason_uz": f"Parhez stoli №{table_id} qoidalarida bu mahsulot alohida ko'rsatilmagan — shifokor bilan tekshiring.",
                    "severity": "limit",
                }
            ]
    else:
        verdict_label = {
            "allowed": "Yeyish mumkin",
            "limited": "Cheklangan",
            "forbidden": "Taqiqlanadi",
        }[verdict]

    table = db.get(DietTable, table_id)
    return {
        "query": query_clean,
        "normalized_query": normalized,
        "matched_name_uz": matched_name,
        "dish_id": dish.id if dish else None,
        "ingredient_id": ingredient.id if ingredient else None,
        "verdict": verdict,
        "verdict_label_uz": verdict_label,
        "reasons": reasons[:5],
        "safe_portion_uz": safe_portion,
        "table_id": table_id,
        "verified_by_dietitian": table.verified_by_dietitian if table else False,
    }


def build_onboarding_ai_conclusion(
    db: Session,
    payload: Any,
    settings: Any,
) -> dict[str, Any]:
    """Evaluate BMI, symptoms, and restrictions to build an AI conclusion + Parhez stoli."""
    from app.adapters.chat import ChatContext, get_chat_provider, sanitize_chat_reply

    height_m = payload.height_cm / 100.0
    bmi = round(payload.current_weight_kg / max(0.01, height_m * height_m), 1)
    if bmi < 18.5:
        bmi_category = "underweight"
    elif bmi < 25.0:
        bmi_category = "normal"
    elif bmi < 30.0:
        bmi_category = "overweight"
    else:
        bmi_category = "obese"

    weight_diff = payload.target_weight_kg - payload.current_weight_kg
    if payload.goal is not None:
        inferred_goal = payload.goal
    elif weight_diff < -0.5:
        inferred_goal = "lose"
    elif weight_diff > 0.5:
        inferred_goal = "gain"
    elif bmi < 18.5:
        inferred_goal = "gain"
    elif bmi >= 25.0:
        inferred_goal = "lose"
    else:
        inferred_goal = "maintain"

    goal_enum = NutritionGoal(inferred_goal)
    gender_enum = Gender(payload.gender)
    targets = calculate_mifflin_st_jeor_targets(
        age=payload.age,
        gender=gender_enum,
        height_cm=payload.height_cm,
        weight_kg=payload.current_weight_kg,
        activity_level=ActivityLevel.MODERATE,
        goal=goal_enum,
    )

    catalog = {
        item.slug: item
        for item in db.scalars(select(MedicalConditionCatalog)).all()
    }
    normalized_conds: list[str] = []
    for raw in payload.health_conditions:
        slug = normalize_condition_slug(raw)
        if slug and slug not in ("none", "other") and slug not in normalized_conds:
            normalized_conds.append(slug)

    candidates: list[tuple[int, int, str]] = []
    for slug in normalized_conds:
        cond = catalog.get(slug)
        if cond is not None:
            candidates.append((cond.priority_weight, cond.default_diet_table_id, cond.name_uz))

    review_reasons: list[str] = []
    if candidates:
        candidates.sort(key=lambda c: (-c[0], c[1]))
        table_id = candidates[0][1]
    elif inferred_goal == "lose" and bmi >= 25.0:
        table_id = 8
    elif inferred_goal == "gain" and bmi < 18.5:
        table_id = 11
    else:
        table_id = 15

    if payload.age < 18:
        review_reasons.append(
            f"Foydalanuvchi {payload.age} yoshda — voyaga yetmaganlar uchun shifokor nazorati tavsiya etiladi."
        )
    if len(normalized_conds) >= 3:
        review_reasons.append(
            "Bir nechta tibbiy holat birgalikda qayd etilgan — dietolog tasdig'i foydali bo'ladi."
        )

    table = db.get(DietTable, table_id) or db.get(DietTable, 15)
    resolved_table_id = table.id if table else table_id
    table_title = table.title_uz if table else f"Parhez stoli №{resolved_table_id}"
    table_code = f"№{resolved_table_id}"

    rules = db.scalars(
        select(DietTableSlotRule)
        .where(DietTableSlotRule.diet_table_id == resolved_table_id)
        .order_by(DietTableSlotRule.priority.desc(), DietTableSlotRule.id.asc())
    ).all()
    allowed_foods = []
    avoid_foods = []
    for r in rules:
        if r.rule_type == "allow" and r.food_name_uz not in allowed_foods:
            allowed_foods.append(r.food_name_uz)
        elif r.rule_type == "avoid" and r.food_name_uz not in avoid_foods:
            avoid_foods.append(r.food_name_uz)

    ctx = ChatContext(
        goal=inferred_goal,
        target_kcal=targets.target_kcal,
        protein_g=targets.protein_g,
        fat_g=targets.fat_g,
        carbs_g=targets.carbs_g,
        water_ml=targets.water_ml,
        allergies=tuple(payload.allergies),
        disliked_foods=tuple(payload.disliked_foods),
        conditions=tuple(normalized_conds),
        diet_table_id=resolved_table_id,
        diet_table_title_uz=table_title,
        diet_table_summary_uz=table.summary_uz if table else None,
        allowed_foods=tuple(allowed_foods[:12]),
        forbidden_foods=tuple(avoid_foods[:12]),
        allowed_methods=tuple(table.allowed_methods) if table and table.allowed_methods else (),
        banned_methods=tuple(table.banned_methods) if table and table.banned_methods else (),
        meals_per_day=3,
    )

    bmi_uz = {
        "underweight": "vazn yetishmovchiligi",
        "normal": "me'yoriy tana vazni",
        "overweight": "ortiqcha vazn",
        "obese": "semizlik darajasi",
    }[bmi_category]
    goal_uz = {
        "lose": "sog'lom vazn kamaytirish",
        "maintain": "vaznni barqaror saqlash",
        "gain": "sog'lom vazn yig'ish",
    }[inferred_goal]

    cond_names = [c[2] for c in candidates]
    focus_points = [
        f"BMI {bmi} ({bmi_uz}) — maqsad: {goal_uz} ({targets.target_kcal} kcal/kun).",
        (
            f"Asosiy tayanch: **{table_code} ({table_title})** — {', '.join(cond_names)} inobatga olindi."
            if cond_names
            else f"Asosiy tayanch: **{table_code} ({table_title})**."
        ),
        (
            f"Cheklangan mahsulotlar ({', '.join([*payload.allergies, *payload.disliked_foods])}) avtomatik chiqarildi."
            if (payload.allergies or payload.disliked_foods)
            else f"Suv me'yori: kuniga {targets.water_ml} ml va muvozanatli 3–4 mahal ovqatlanish."
        ),
    ]

    provider = get_chat_provider(settings)
    if provider.provider_name == "mock":
        safe_examples = ", ".join(allowed_foods[:4]) or "bug'da pishirilgan taomlar, sho'rva va sabzavotlar"
        cond_clause = (
            f"Qayd etilgan holatlar (**{', '.join(cond_names)}**) sababli sizga **{table_code} — {table_title}** tayinlandi."
            if cond_names
            else f"Ko'rsatkichlaringizga ko'ra sizga **{table_code} — {table_title}** mos keladi."
        )
        pref_clause = (
            f" Allergiya va yoqtirmaydigan mahsulotlar ({', '.join([*payload.allergies, *payload.disliked_foods])}) tavsiyalardan chiqarildi."
            if (payload.allergies or payload.disliked_foods)
            else ""
        )
        raw_reply = (
            f"**BMI {bmi}** ({bmi_uz}) va maqsad vazningiz **{payload.target_weight_kg:g} kg** asosida "
            f"kunlik me'yor **{targets.target_kcal} kcal** etib belgilandi.\n\n"
            f"- {cond_clause}{pref_clause}\n"
            f"- Kundalik ratsionda **{safe_examples}** kabi xavfsiz taomlarga ustunlik bering."
        )
        fallback_used = False
    else:
        prompt = (
            f"Foydalanuvchi ma'lumotlari: {payload.age} yosh, bo'y {payload.height_cm:g} sm, "
            f"hozirgi vazn {payload.current_weight_kg:g} kg (BMI {bmi}, {bmi_uz}), "
            f"maqsad vazn {payload.target_weight_kg:g} kg ({goal_uz}). "
            f"Tibbiy holatlar: {', '.join(cond_names) or 'yoq'}. "
            f"Allergiyalar: {', '.join(payload.allergies) or 'yoq'}. "
            f"Yoqtirmaydiganlari: {', '.join(payload.disliked_foods) or 'yoq'}. "
            f"Tavsiya etilgan Parhez stoli: {table_code} ({table_title}). "
            "Shu ma'lumotlar asosida foydalanuvchiga 3 qisqa bandda o'zbek lotin yozuvida Markdown formatida "
            "(**qalin** urg'u va `-` ro'yxat bilan) shaxsiy xulosa yozib bering."
        )
        raw_reply, fallback_used = provider.reply(prompt, [], ctx)

    safe_conclusion, was_filtered = sanitize_chat_reply(raw_reply, ctx)
    return {
        "bmi": bmi,
        "bmi_category": bmi_category,
        "inferred_goal": inferred_goal,
        "recommended_table_id": resolved_table_id,
        "recommended_table_code": table_code,
        "recommended_table_title_uz": table_title,
        "target_kcal": targets.target_kcal,
        "protein_g": targets.protein_g,
        "fat_g": targets.fat_g,
        "carbs_g": targets.carbs_g,
        "water_ml": targets.water_ml,
        "needs_dietitian_review": bool(review_reasons),
        "review_reasons": review_reasons,
        "conclusion_text": safe_conclusion,
        "key_focus_points": focus_points,
        "provider": provider.provider_name,
        "fallback_used": fallback_used or was_filtered,
    }
