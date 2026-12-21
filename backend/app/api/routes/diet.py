from datetime import date

from fastapi import APIRouter, Depends, Query, Response
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.api.deps import get_current_user, require_db_roles
from app.core.errors import AppError, ErrorCode, error_responses
from app.core.security import UserRole
from app.db.base import utc_now
from app.db.models.auth import User
from app.db.models.diet import (
    DietAssignment,
    DietTable,
    DietTableSlotRule,
    MedicalConditionCatalog,
)
from app.db.models.dish import Dish, Ingredient
from app.db.session import get_db
from app.schemas.diet import (
    DietAssignmentOut,
    DietInputsPatchIn,
    DietTableAuditIn,
    DietTableDetailOut,
    DietTableOut,
    DietTableRuleCreateIn,
    DietTableRuleOut,
    DietTableRulePatchIn,
    DietTableUpdateIn,
    FoodCheckOut,
    KundalikOut,
    MedicalConditionCreateIn,
    MedicalConditionOut,
    MedicalConditionPatchIn,
    OnboardingConclusionIn,
    OnboardingConclusionOut,
    OnboardingStatusOut,
    OnboardingStepIn,
)
from app.core.config import Settings, get_settings
from app.services.diet_engine import (
    STEP_KEYS,
    _merge_medical_step,
    _validate_cross_step_age,
    _validate_step,
    assignment_to_payload,
    build_kundalik,
    build_onboarding_ai_conclusion,
    check_food,
    ensure_onboarding_ready,
    evaluate_assignment,
    get_active_assignment,
    get_or_create_onboarding,
    onboarding_missing,
    onboarding_status_payload,
    save_onboarding_step,
    sync_user_and_profile_from_onboarding,
    table_to_payload,
)

onboarding_router = APIRouter(prefix="/api/v1/onboarding", tags=["Onboarding"])
diet_router = APIRouter(prefix="/api/v1", tags=["Diet & Kundalik"])


def _rule_to_payload(rule: DietTableSlotRule) -> dict:
    return {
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
    row, missing_steps, missing_fields, _ = ensure_onboarding_ready(db, user)
    if missing_steps:
        raise AppError(
            ErrorCode.ONBOARDING_INCOMPLETE,
            "Onboarding hali to'liq emas. Yetishmayotgan bosqichlarni to'ldiring.",
            status_code=409,
            details={"missing_steps": missing_steps, "missing_fields": missing_fields},
        )
    try:
        sync_user_and_profile_from_onboarding(db, user, row)
        row.completed_at = row.completed_at or utc_now()
        db.flush()
        evaluate_assignment(db, user, trigger_reason="Onboarding yakunlandi", commit=False)
        db.commit()
    except AppError:
        db.rollback()
        raise
    except Exception:
        db.rollback()
        raise
    return onboarding_status_payload(db, user)


@onboarding_router.post(
    "/ai-conclusion",
    response_model=OnboardingConclusionOut,
    summary="Vazn, alomatlar va cheklovlar asosida AI xulosa hamda Parhez stoli tavsiyasi",
    responses=error_responses(401, 422),
)
def get_onboarding_ai_conclusion(
    payload: OnboardingConclusionIn,
    _user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> OnboardingConclusionOut:
    """Compute BMI, clinical Parhez stoli table, and AI-authored conclusion summary."""
    result = build_onboarding_ai_conclusion(db, payload, settings)
    return OnboardingConclusionOut(**result)


@diet_router.get(
    "/conditions",
    response_model=list[MedicalConditionOut],
    summary="Parhez tayinlash uchun tibbiy holatlar va kichik turlar katalogi",
)
def list_medical_conditions(db: Session = Depends(get_db)) -> list[MedicalConditionOut]:
    rows = db.scalars(
        select(MedicalConditionCatalog).order_by(
            MedicalConditionCatalog.priority_weight.desc(), MedicalConditionCatalog.id.asc()
        )
    ).all()
    return [MedicalConditionOut.model_validate(r) for r in rows]


@diet_router.post(
    "/admin/conditions",
    response_model=MedicalConditionOut,
    status_code=201,
    tags=["Dietitians & Admin"],
    summary="Yangi kasallik yoki klinik kichik tur qo'shish (Dietolog / Admin)",
    responses=error_responses(401, 403, 409, 422),
)
def create_medical_condition(
    payload: MedicalConditionCreateIn,
    _actor: User = Depends(require_db_roles(UserRole.DIETITIAN, UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> MedicalConditionOut:
    if db.scalar(select(MedicalConditionCatalog).where(MedicalConditionCatalog.slug == payload.slug)):
        raise AppError(ErrorCode.CONFLICT, "Ushbu slug bilan kasallik allaqachon mavjud", status_code=409)
    if db.get(DietTable, payload.default_diet_table_id) is None:
        raise AppError(ErrorCode.VALIDATION_ERROR, "Ko'rsatilgan parhez stoli topilmadi", status_code=422)
    cond = MedicalConditionCatalog(
        slug=payload.slug,
        name_uz=payload.name_uz,
        category=payload.category,
        default_diet_table_id=payload.default_diet_table_id,
        priority_weight=payload.priority_weight,
        description_uz=payload.description_uz,
    )
    db.add(cond)
    db.commit()
    db.refresh(cond)
    return MedicalConditionOut.model_validate(cond)


@diet_router.patch(
    "/admin/conditions/{slug}",
    response_model=MedicalConditionOut,
    tags=["Dietitians & Admin"],
    summary="Kasallik yoki kichik tur qoidalarini tahrirlash (Dietolog / Admin)",
    responses=error_responses(401, 403, 404, 422),
)
def update_medical_condition(
    slug: str,
    payload: MedicalConditionPatchIn,
    _actor: User = Depends(require_db_roles(UserRole.DIETITIAN, UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> MedicalConditionOut:
    cond = db.scalar(select(MedicalConditionCatalog).where(MedicalConditionCatalog.slug == slug))
    if cond is None:
        raise AppError(ErrorCode.NOT_FOUND, "Kasallik turi topilmadi", status_code=404)
    if payload.default_diet_table_id is not None and db.get(DietTable, payload.default_diet_table_id) is None:
        raise AppError(ErrorCode.VALIDATION_ERROR, "Ko'rsatilgan parhez stoli topilmadi", status_code=422)
    for field in ("name_uz", "category", "default_diet_table_id", "priority_weight", "description_uz"):
        val = getattr(payload, field)
        if val is not None:
            setattr(cond, field, val)
    db.commit()
    db.refresh(cond)
    return MedicalConditionOut.model_validate(cond)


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
        slots.setdefault(rule.meal_slot, []).append(_rule_to_payload(rule))
    return {**table_to_payload(table), "slots": slots}


@diet_router.patch(
    "/admin/diet-tables/{table_id}",
    response_model=DietTableOut,
    tags=["Dietitians & Admin"],
    summary="Parhez stoli metadata, usullar va tasdiq holatini tahrirlash (Dietolog / Admin)",
    responses=error_responses(401, 403, 404, 422),
)
def update_diet_table(
    table_id: int,
    payload: DietTableUpdateIn,
    _actor: User = Depends(require_db_roles(UserRole.DIETITIAN, UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> dict:
    table = db.get(DietTable, table_id)
    if table is None:
        raise AppError(ErrorCode.NOT_FOUND, "Parhez stoli topilmadi", status_code=404)
    for field in (
        "title_uz",
        "summary_uz",
        "indications_uz",
        "allowed_uz",
        "avoid_uz",
        "sample_menu_uz",
        "allowed_methods",
        "banned_methods",
        "sodium_limit_mg",
        "sugar_limit_g",
        "fiber_target_g",
        "recommended_meal_count",
        "clinical_notes_uz",
        "verified_by_dietitian",
        "review_status",
    ):
        val = getattr(payload, field)
        if val is not None:
            setattr(table, field, val)
    db.commit()
    db.refresh(table)
    return table_to_payload(table)


@diet_router.post(
    "/admin/diet-tables/{table_id}/audit",
    response_model=DietTableOut,
    tags=["Dietitians & Admin"],
    summary="Parhez stolini dietolog tomonidan klinik tasdiqlash / rad etish (Dietolog / Admin)",
    responses=error_responses(401, 403, 404, 422),
)
def audit_diet_table(
    table_id: int,
    payload: DietTableAuditIn,
    _actor: User = Depends(require_db_roles(UserRole.DIETITIAN, UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> dict:
    table = db.get(DietTable, table_id)
    if table is None:
        raise AppError(ErrorCode.NOT_FOUND, "Parhez stoli topilmadi", status_code=404)
    table.verified_by_dietitian = payload.verified_by_dietitian
    table.review_status = payload.review_status
    if payload.clinical_notes_uz is not None:
        table.clinical_notes_uz = payload.clinical_notes_uz
    db.commit()
    db.refresh(table)
    return table_to_payload(table)


@diet_router.post(
    "/admin/diet-tables/{table_id}/rules",
    response_model=DietTableRuleOut,
    status_code=201,
    tags=["Dietitians & Admin"],
    summary="Parhez stoli ovqat bo'limiga yangi qoida qo'shish (Dietolog / Admin)",
    responses=error_responses(401, 403, 404, 422),
)
def create_diet_table_rule(
    table_id: int,
    payload: DietTableRuleCreateIn,
    _actor: User = Depends(require_db_roles(UserRole.DIETITIAN, UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> dict:
    if db.get(DietTable, table_id) is None:
        raise AppError(ErrorCode.NOT_FOUND, "Parhez stoli topilmadi", status_code=404)
    if payload.dish_id is None and payload.ingredient_id is None:
        raise AppError(
            ErrorCode.VALIDATION_ERROR,
            "Har bir qoida haqiqiy taom (dish_id) yoki mahsulot (ingredient_id) ga bog'lanishi shart",
            status_code=422,
            details={"field": "dish_id"},
        )
    dish = db.get(Dish, payload.dish_id) if payload.dish_id is not None else None
    if payload.dish_id is not None and dish is None:
        raise AppError(ErrorCode.VALIDATION_ERROR, "Ko'rsatilgan taom (dish_id) topilmadi", status_code=422)
    ing = db.get(Ingredient, payload.ingredient_id) if payload.ingredient_id is not None else None
    if payload.ingredient_id is not None and ing is None:
        raise AppError(ErrorCode.VALIDATION_ERROR, "Ko'rsatilgan mahsulot (ingredient_id) topilmadi", status_code=422)

    factor = payload.portion_g / 100.0
    if dish is not None:
        default_kcal = round(dish.kcal_per_100g * factor, 1)
        default_p = round(dish.protein_g_per_100g * factor, 1)
        default_f = round(dish.fat_g_per_100g * factor, 1)
        default_c = round(dish.carbs_g_per_100g * factor, 1)
    elif ing is not None:
        default_kcal = round(ing.kcal_per_100g * factor, 1)
        default_p = round(ing.protein_per_100g * factor, 1)
        default_f = round(ing.fat_per_100g * factor, 1)
        default_c = round(ing.carbs_per_100g * factor, 1)
    else:
        default_kcal = default_p = default_f = default_c = 0.0

    rule = DietTableSlotRule(
        diet_table_id=table_id,
        meal_slot=payload.meal_slot,
        rule_type=payload.rule_type,
        food_name_uz=payload.food_name_uz.strip(),
        dish_id=payload.dish_id,
        ingredient_id=payload.ingredient_id,
        portion_g=payload.portion_g,
        portion_unit=payload.portion_unit,
        kcal=payload.kcal if payload.kcal is not None else default_kcal,
        protein_g=payload.protein_g if payload.protein_g is not None else default_p,
        fat_g=payload.fat_g if payload.fat_g is not None else default_f,
        carbs_g=payload.carbs_g if payload.carbs_g is not None else default_c,
        cooking_method=payload.cooking_method.strip(),
        allergen_tags=payload.allergen_tags,
        food_tags=[payload.rule_type],
        reason_uz=payload.reason_uz.strip(),
        priority=payload.priority,
    )
    db.add(rule)
    db.commit()
    db.refresh(rule)
    return _rule_to_payload(rule)


@diet_router.patch(
    "/admin/diet-tables/{table_id}/rules/{rule_id}",
    response_model=DietTableRuleOut,
    tags=["Dietitians & Admin"],
    summary="Parhez stoli bo'lim qoidasini tahrirlash (Dietolog / Admin)",
    responses=error_responses(401, 403, 404, 422),
)
def update_diet_table_rule(
    table_id: int,
    rule_id: int,
    payload: DietTableRulePatchIn,
    _actor: User = Depends(require_db_roles(UserRole.DIETITIAN, UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> dict:
    rule = db.scalar(
        select(DietTableSlotRule).where(
            DietTableSlotRule.id == rule_id,
            DietTableSlotRule.diet_table_id == table_id,
        )
    )
    if rule is None:
        raise AppError(ErrorCode.NOT_FOUND, "Parhez stoli qoidasi topilmadi", status_code=404)
    if payload.dish_id is not None and db.get(Dish, payload.dish_id) is None:
        raise AppError(ErrorCode.VALIDATION_ERROR, "Ko'rsatilgan taom topilmadi", status_code=422)
    if payload.ingredient_id is not None and db.get(Ingredient, payload.ingredient_id) is None:
        raise AppError(ErrorCode.VALIDATION_ERROR, "Ko'rsatilgan mahsulot topilmadi", status_code=422)

    for field in (
        "meal_slot",
        "rule_type",
        "food_name_uz",
        "dish_id",
        "ingredient_id",
        "portion_g",
        "portion_unit",
        "kcal",
        "protein_g",
        "fat_g",
        "carbs_g",
        "cooking_method",
        "allergen_tags",
        "reason_uz",
        "priority",
    ):
        val = getattr(payload, field)
        if val is not None:
            setattr(rule, field, val.strip() if isinstance(val, str) else val)
    db.commit()
    db.refresh(rule)
    return _rule_to_payload(rule)


@diet_router.delete(
    "/admin/diet-tables/{table_id}/rules/{rule_id}",
    status_code=204,
    tags=["Dietitians & Admin"],
    summary="Parhez stoli bo'lim qoidasini o'chirish (Dietolog / Admin)",
    responses=error_responses(401, 403, 404),
)
def delete_diet_table_rule(
    table_id: int,
    rule_id: int,
    _actor: User = Depends(require_db_roles(UserRole.DIETITIAN, UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> Response:
    rule = db.scalar(
        select(DietTableSlotRule).where(
            DietTableSlotRule.id == rule_id,
            DietTableSlotRule.diet_table_id == table_id,
        )
    )
    if rule is None:
        raise AppError(ErrorCode.NOT_FOUND, "Parhez stoli qoidasi topilmadi", status_code=404)
    db.delete(rule)
    db.commit()
    return Response(status_code=204)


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
    _row, missing_steps, missing_fields, backfilled = ensure_onboarding_ready(db, user)
    if missing_steps:
        raise AppError(
            ErrorCode.ONBOARDING_INCOMPLETE,
            "Onboarding to'liq yakunlanmagan.",
            status_code=409,
            details={"missing_steps": missing_steps, "missing_fields": missing_fields},
        )
    assignment = get_active_assignment(db, user.id)
    if assignment is None:
        assignment = evaluate_assignment(db, user)
    elif backfilled:
        db.commit()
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
    updates = payload.updates or {}
    unknown_keys = sorted(set(updates.keys()) - set(STEP_KEYS))
    if unknown_keys:
        raise AppError(
            ErrorCode.VALIDATION_ERROR,
            "updates faqat ruxsat etilgan onboarding bo'lim kalitlarini o'z ichiga olishi mumkin",
            status_code=422,
            details={"unknown_keys": unknown_keys, "allowed_keys": list(STEP_KEYS)},
        )

    row = get_or_create_onboarding(db, user.id)
    data = dict(row.data or {})

    for step_key, step_updates in updates.items():
        if not isinstance(step_updates, dict):
            raise AppError(
                ErrorCode.VALIDATION_ERROR,
                f"{step_key} qiymati obyekt (dict) bo'lishi kerak",
                status_code=422,
                details={"field": step_key},
            )
        current = dict(data.get(step_key) or {}) if isinstance(data.get(step_key), dict) else {}
        if step_key == "medical":
            merged = _merge_medical_step(current, step_updates)
        else:
            merged = dict(current)
            merged.update(step_updates)
        _validate_step(step_key, merged, db=db, partial=True)
        data[step_key] = merged
        if step_key not in row.completed_steps:
            row.completed_steps = [*row.completed_steps, step_key]

    _validate_cross_step_age(data)
    row.data = data

    missing_steps, missing_fields = onboarding_missing(db, user, row)
    if missing_steps:
        db.rollback()
        raise AppError(
            ErrorCode.ONBOARDING_INCOMPLETE,
            "Onboarding to'liq yakunlanmagan.",
            status_code=409,
            details={"missing_steps": missing_steps, "missing_fields": missing_fields},
        )

    try:
        sync_user_and_profile_from_onboarding(db, user, row)
        db.flush()
        assignment = evaluate_assignment(
            db, user, trigger_reason=payload.trigger_reason, commit=False
        )
        db.commit()
        db.refresh(assignment)
    except AppError:
        db.rollback()
        raise
    except Exception:
        db.rollback()
        raise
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
