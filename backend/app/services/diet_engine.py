from datetime import date, datetime, timezone
from typing import Any

from fastapi import Depends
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
from app.db.models.dish import Dish, Ingredient
from app.db.models.log import FoodLog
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


def _get_step_data(data: dict[str, Any], key: str) -> dict[str, Any]:
    value = data.get(key)
    return value if isinstance(value, dict) else {}


def _as_list(value: Any) -> list[Any]:
    if isinstance(value, list):
        return value
    if value is None:
        return []
    return [value]


def get_or_create_onboarding(db: Session, user_id: int) -> OnboardingProfile:
    row = db.scalar(select(OnboardingProfile).where(OnboardingProfile.user_id == user_id))
    if row is None:
        row = OnboardingProfile(user_id=user_id, completed_steps=[], data={})
        db.add(row)
        db.flush()
    return row


def _validate_step(step_key: str, payload: dict[str, Any]) -> None:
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
        if birth_date:
            try:
                born = date.fromisoformat(str(birth_date)[:10])
                years = (date.today() - born).days / 365.25
                if years < 14 or years > 100:
                    raise ValueError
            except ValueError:
                raise AppError(
                    ErrorCode.VALIDATION_ERROR,
                    "Tug'ilgan sana noto'g'ri",
                    status_code=422,
                    details={"field": "birth_date"},
                )
    elif step_key == "metrics":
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
    elif step_key == "medical":
        if "conditions" not in payload and "no_conditions" not in payload:
            raise AppError(
                ErrorCode.VALIDATION_ERROR,
                "Kasalliklar ro'yxati yoki 'hech qanday kasallik yo'q' tanlanishi kerak",
                status_code=422,
                details={"field": "conditions"},
            )
        doctor_table = payload.get("clinician_table_id") or payload.get("doctor_table_id")
        if doctor_table is not None:
            check_range("clinician_table_id", 1, 15)
    elif step_key == "preferences":
        if "allergies" not in payload:
            raise AppError(
                ErrorCode.VALIDATION_ERROR,
                "Allergiyalar ro'yxati yuborilishi kerak (bo'sh bo'lsa ham)",
                status_code=422,
                details={"field": "allergies"},
            )
        check_range("budget_uzs", 0, 100000000)


def save_onboarding_step(
    db: Session, user: User, step_key: str, payload: dict[str, Any]
) -> OnboardingProfile:
    _validate_step(step_key, payload)
    row = get_or_create_onboarding(db, user.id)
    data = dict(row.data or {})
    current = dict(data.get(step_key) or {}) if isinstance(data.get(step_key), dict) else {}
    current.update(payload)
    data[step_key] = current
    row.data = data
    if step_key not in row.completed_steps:
        row.completed_steps = [*row.completed_steps, step_key]
    row.safety_consent = bool(
        _get_step_data(row.data, "consent").get("safety_consent")
        or step_key == "consent" and payload.get("safety_consent") is True
    )
    row.dietitian_sharing_consent = bool(
        _get_step_data(row.data, "consent").get("dietitian_sharing_consent", False)
    )
    _sync_structured_rows(db, user.id, row.data)
    db.commit()
    db.refresh(row)
    return row


def _sync_structured_rows(db: Session, user_id: int, data: dict[str, Any]) -> None:
    medical = _get_step_data(data, "medical")
    conditions = _as_list(medical.get("conditions"))
    for row in db.scalars(
        select(UserMedicalCondition).where(UserMedicalCondition.user_id == user_id)
    ).all():
        db.delete(row)
    for item in conditions:
        if isinstance(item, str):
            slug, status = item, "active"
        elif isinstance(item, dict):
            slug = str(item.get("slug") or item.get("condition") or "").strip()
            status = str(item.get("status") or "active")
        else:
            continue
        if not slug or slug == "none":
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
            slug = name = item
            severity = "allergy"
        elif isinstance(item, dict):
            slug = str(item.get("slug") or item.get("allergen") or item.get("name") or "")
            name = str(item.get("name_uz") or item.get("name") or slug)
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


def onboarding_missing(db: Session, user: User, row: OnboardingProfile | None = None) -> tuple[list[str], dict[str, list[str]]]:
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
            for field in ("wake_time", "sleep_time", "shift_type", "occupation", "meals_per_day"):
                if step_data.get(field) in (None, ""):
                    fields.append(field)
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


def onboarding_status_payload(db: Session, user: User) -> dict[str, Any]:
    row = get_or_create_onboarding(db, user.id)
    missing_steps, missing_fields = onboarding_missing(db, user, row)
    assignment = get_active_assignment(db, user.id)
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

    conditions = []
    for item in _as_list(medical.get("conditions")):
        if isinstance(item, str):
            conditions.append({"slug": item, "status": "active"})
        elif isinstance(item, dict):
            slug = str(item.get("slug") or item.get("condition") or "").strip()
            if slug:
                conditions.append(
                    {
                        "slug": slug,
                        "status": str(item.get("status") or "active"),
                    }
                )
    if medical.get("no_conditions") or medical.get("conditions_none"):
        conditions = [item for item in conditions if item["slug"] != "none"]
        conditions.append({"slug": "none", "status": "active"})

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
    dislikes = [
        item if isinstance(item, str) else str(item.get("name_uz") or item.get("name") or "")
        for item in _as_list(preferences.get("disliked_foods"))
    ]
    dislikes = [item.strip() for item in dislikes if item and item.strip()]

    gender_raw = identity.get("gender") or (profile.gender if profile else "female")
    if gender_raw not in ("male", "female"):
        gender_raw = "male" if str(gender_raw).lower().startswith("m") else "female"
    age = metrics.get("age") or identity.get("age")
    if age is None and identity.get("birth_date"):
        try:
            born = date.fromisoformat(str(identity["birth_date"])[:10])
            age = int((date.today() - born).days // 365)
        except ValueError:
            age = 30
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
        "activity_level": str(activity) if str(activity) in ACTIVITY_VALUES else "moderate",
        "meals_per_day": max(2, min(6, meals_per_day)),
        "conditions": conditions,
        "allergies": allergies,
        "dislikes": dislikes,
        "is_pregnant": bool(medical.get("is_pregnant")),
        "is_breastfeeding": bool(medical.get("is_breastfeeding")),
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


def compute_meal_windows(
    *, wake_time: str | None, sleep_time: str | None, shift_type: str, meal_count: int
) -> dict[str, Any]:
    wake = _time_to_minutes(wake_time, 7 * 60)
    sleep = _time_to_minutes(sleep_time, 23 * 60)
    if sleep <= wake:
        sleep += 24 * 60
    awake = max(8 * 60, sleep - wake)
    count = max(3, min(6, meal_count))
    snack_count = max(0, count - 3)
    order: list[str] = ["breakfast"]
    if snack_count == 1:
        order += ["snack", "lunch", "supper"]
    elif snack_count == 2:
        order += ["snack", "lunch", "snack", "supper"]
    elif snack_count >= 3:
        order += ["snack", "lunch", "snack", "supper", "snack"]
        order = order[:count]
    else:
        order += ["lunch", "supper"]

    start = wake + 30
    end = sleep - 120
    span = max(60, end - start)
    step = span / max(1, len(order) - 1)
    timed: list[tuple[str, int]] = []
    for idx, slot in enumerate(order):
        center = start + round(step * idx)
        timed.append((slot, center))

    slots: dict[str, Any] = {}
    snack_index = 0
    snack_labels = ["Erta tamaddi", "Tushdan keyingi tamaddi", "Kechki yengil tamaddi"]
    for slot, center in timed:
        window = {"start_time": _format_minutes(center - 30), "end_time": _format_minutes(center + 30)}
        if slot == "snack":
            item = {
                "key": f"snack_{snack_index + 1}",
                "title_uz": snack_labels[min(snack_index, 2)],
                **window,
            }
            slots.setdefault("snacks", []).append(item)
            snack_index += 1
        else:
            slots[slot] = {"key": slot, "title_uz": SLOT_TITLES[slot], **window}
    return slots


def evaluate_assignment(
    db: Session,
    user: User,
    *,
    trigger_reason: str = "Onboarding yakunlandi",
    persist: bool = True,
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
            for score, table_id, slug, status in candidates[:4]:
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
            reasons.append("Faol yoki surunkali dietaga oid kasallik ko'rsatilmadi — Parhez stoli №15 (umumiy sog'lom ratsion).")

    secondary_ids: list[int] = []
    for item in inputs["conditions"]:
        cond = catalog.get(item["slug"])
        if cond and cond.default_diet_table_id != primary_id and cond.default_diet_table_id not in secondary_ids:
            if item["status"] in ("active", "chronic_remission"):
                secondary_ids.append(cond.default_diet_table_id)
    secondary_ids = secondary_ids[:4]

    # Safety conflict detection
    restrictive_tables = {1, 4, 6, 7, 8, 9, 14}
    if (inputs["is_pregnant"] or inputs["is_breastfeeding"]) and primary_id in restrictive_tables:
        state = "homiladorlik" if inputs["is_pregnant"] else "emiziklik"
        review_reasons.append(
            f"{state.capitalize()} holati Parhez stoli №{primary_id} bilan birgalikda shifokor nazoratini talab qiladi."
        )
    if primary_id == 7 and 11 in secondary_ids:
        review_reasons.append("Buyrak kasalligi (№7) va tiklanish davri (№11) o'zaro ziddiyatli — dietolog ko'rigi kerak.")
    active_conditions = [c for c in inputs["conditions"] if c["status"] == "active" and c["slug"] != "none"]
    if len(active_conditions) >= 3:
        review_reasons.append("Bir vaqtning o'zida 3 ta yoki undan ortiq faol holat qayd etilgan — individual reja kerak.")
    height_m = inputs["height_cm"] / 100.0
    bmi = inputs["current_weight_kg"] / (height_m * height_m) if height_m > 0 else 0
    if bmi and (bmi < 16 or bmi > 40):
        review_reasons.append(f"Tana massasi indeksi {bmi:.1f} — shifokor yoki dietolog bilan maslahatlashish tavsiya etiladi.")
    severe_allergies = [
        item for item in inputs["allergies"] if item["severity"] == "severe_anaphylaxis"
    ]
    if severe_allergies or len(inputs["allergies"]) >= 3:
        review_reasons.append("Allergiya profili jiddiy — taom tarkibini shifokor bilan tekshirish kerak.")
    if inputs["medical"].get("other_conditions") and not reasons:
        review_reasons.append("Qo'shimcha kasallik izohlari mavjud — dietolog tekshiruvi tavsiya etiladi.")

    goal = GOAL_MAP.get(inputs["goal"], NutritionGoal.MAINTAIN)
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
    windows = compute_meal_windows(
        wake_time=inputs["schedule"].get("wake_time"),
        sleep_time=inputs["schedule"].get("sleep_time"),
        shift_type=str(inputs["schedule"].get("shift_type") or "standard_day"),
        meal_count=meal_count,
    )
    if str(inputs["schedule"].get("shift_type") or "").endswith("shift"):
        reasons.append(
            f"Kundalik rejim ({inputs['schedule'].get('shift_type')}) asosida ovqat vaqtlari "
            f"{inputs['schedule'].get('wake_time') or '07:00'}–{inputs['schedule'].get('sleep_time') or '23:00'} uyqu davriga moslashtirildi."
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
        previous = db.scalars(
            select(DietAssignment).where(
                DietAssignment.user_id == user.id, DietAssignment.active.is_(True)
            )
        ).all()
        for old in previous:
            old.active = False
            old.superseded_at = utc_now()
            old.trigger_reason = trigger_reason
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
        row.completed_at = row.completed_at or utc_now()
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


def _matches_allergy(rule: DietTableSlotRule, token: dict[str, str]) -> bool:
    key = token["key"]
    tags = [normalize_uzbek_latin(tag) for tag in (rule.allergen_tags or [])]
    food = normalize_uzbek_latin(rule.food_name_uz)
    if key and (key in tags or any(key in tag or tag in key for tag in tags if tag)):
        return True
    if key and key in food:
        return True
    aliases = {
        "nuts": ["yong'oq", "yongoq", "findiq"],
        "yong'oq": ["yong'oq", "yongoq", "findiq"],
        "dairy": ["sut", "qatiq", "tvorog", "suzma"],
        "milk": ["sut", "qatiq", "tvorog", "suzma"],
        "sut": ["sut", "qatiq", "tvorog", "suzma"],
        "laktoza": ["sut", "qatiq", "tvorog", "suzma"],
        "gluten": ["bug'doy", "suli", "bugdoy"],
        "wheat": ["bug'doy", "bugdoy"],
        "tuxum": ["tuxum"],
        "eggs": ["tuxum"],
        "baliq": ["baliq"],
        "fish": ["baliq"],
        "seafood": ["baliq"],
        "dukkak": ["mosh", "noxat"],
        "legumes": ["mosh", "noxat"],
        "asal": ["asal"],
        "honey": ["asal"],
        "sitrus": ["limon"],
        "citrus": ["limon"],
    }
    for alias in aliases.get(key, []):
        if normalize_uzbek_latin(alias) in food:
            return True
    return False


def _is_disliked(rule: DietTableSlotRule, dislikes: list[str]) -> bool:
    food = normalize_uzbek_latin(rule.food_name_uz)
    for dislike in dislikes:
        norm = normalize_uzbek_latin(dislike)
        if norm and (norm in food or food in norm):
            return True
    return False


def _rule_to_item(
    rule: DietTableSlotRule,
    *,
    reason_tag: str,
    reason_uz: str,
    severity: str,
    verified: bool,
) -> dict[str, Any]:
    return {
        "source_rule_id": rule.id,
        "food_name_uz": rule.food_name_uz,
        "dish_id": rule.dish_id,
        "ingredient_id": rule.ingredient_id,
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

    for rule in [*primary_rules, *secondary_rules]:
        slot = rule.meal_slot if rule.meal_slot in SLOT_ORDER else "snack"
        is_secondary = rule.diet_table_id != assignment.primary_table_id
        norm_name = normalize_uzbek_latin(rule.food_name_uz)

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


def build_kundalik(
    db: Session, user: User, day: date | None = None
) -> dict[str, Any]:
    row = get_or_create_onboarding(db, user.id)
    missing_steps, missing_fields = onboarding_missing(db, user, row)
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
        "notice_uz": "Bu ma'lumotlar umumiy axborot uchun; tibbiy tashxis yoki shifokor retseptini almashtirmaydi.",
        "verified_by_dietitian": primary.verified_by_dietitian if primary else False,
        "review_status": primary.review_status if primary else "pending_medical_review",
    }


def _term_matches(term: str, text: str) -> bool:
    if not term or not text:
        return False
    if term == text or term in text.split():
        return True
    return len(term) >= 5 and term in text


def check_food(db: Session, user: User, query: str) -> dict[str, Any]:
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
    inputs = _extract_inputs(db, user, row)
    resolved = resolve_slot_rules(db, assignment=assignment, inputs=inputs)
    query_clean = query.strip()
    normalized = normalize_uzbek_latin(query_clean)
    terms = set(expand_uzbek_search_terms(query_clean) or [normalized])

    dish = None
    ingredient = None
    for term in terms:
        if not term:
            continue
        if dish is None:
            candidates = db.scalars(
                select(Dish).where(Dish.search_text_normalized.contains(term))
            ).all()
            dish = next(
                (row for row in candidates if _term_matches(term, row.search_text_normalized)),
                None,
            )
            if dish is None and term in ("osh", "palov"):
                dish = next((row for row in candidates if "palov" in row.slug), None)
        if ingredient is None:
            candidates = db.scalars(
                select(Ingredient).where(Ingredient.name_normalized.contains(term))
            ).all()
            ingredient = next(
                (row for row in candidates if _term_matches(term, row.name_normalized)),
                None,
            )
        if ingredient is not None or dish is not None:
            break

    matched_names = {
        normalize_uzbek_latin(query_clean),
        normalize_uzbek_latin(dish.name_uz) if dish else "",
        normalize_uzbek_latin(ingredient.name_uz) if ingredient else "",
    }
    matched_names = {name for name in matched_names if name}
    matched_names.update(terms)

    table_id = assignment.primary_table_id
    reasons: list[dict[str, str]] = []
    verdict = "allowed"
    matched_name = dish.name_uz if dish else (ingredient.name_uz if ingredient else query_clean)
    safe_portion = None

    # allergy checks from user profile
    allergy_tokens = _allergy_tokens(inputs)
    for token in allergy_tokens:
        key = token["key"]
        if any(key in term or term in key for term in matched_names if term) or (
            dish and any(normalize_uzbek_latin(a) == key for a in dish.allergens)
        ) or (
            ingredient
            and ingredient.allergen_tag
            and normalize_uzbek_latin(ingredient.allergen_tag) == key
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
        if norm_dislike and any(norm_dislike in term or term in norm_dislike for term in matched_names):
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
                if any(
                    _term_matches(term, item_name) or _term_matches(item_name, term)
                    for term in matched_names
                    if term
                ):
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
        if matched_name == query_clean or not matched_name:
            matched_name = buckets[bucket_name][0].get("food_name_uz") or matched_name
        break

    if not reasons:
        verdict = "limited"
        reasons.append(
            {
                "reason_tag": "primary_table",
                "reason_uz": f"Parhez stoli №{table_id} ro'yxatida bu nom aniq topilmadi — tarkibini tekshirib, kam miqdorda iste'mol qiling.",
                "severity": "limit",
            }
        )

    label = {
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
        "verdict_label_uz": label,
        "reasons": reasons[:5],
        "safe_portion_uz": safe_portion,
        "table_id": table_id,
        "verified_by_dietitian": table.verified_by_dietitian if table else False,
    }
