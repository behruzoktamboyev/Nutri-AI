from datetime import date, timedelta

from fastapi import APIRouter, Depends, Query
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.api.deps import get_current_user
from app.core.errors import AppError, ErrorCode, error_responses
from app.db.base import utc_now
from app.db.models.auth import User
from app.db.models.diet import OnboardingProfile
from app.db.models.platform import DeliveryZone
from app.db.models.profile import BodyMetricSnapshot, UserProfile, WaterLog, WeightLog
from app.db.session import get_db
from app.schemas.profile import (
    BodyMetricSnapshotOut,
    ProfileOut,
    ProfileProgressOut,
    ProfileUpsertIn,
    TargetOverrideIn,
    WaterDailySummaryOut,
    WaterLogIn,
    WaterLogOut,
    WeightLogIn,
    WeightLogOut,
)
from app.services.diet_engine import (
    _sync_structured_rows,
    backfill_onboarding_from_profile,
    evaluate_assignment,
    get_or_create_onboarding,
    normalize_condition_slug,
)
from app.services.nutrition import (
    ActivityLevel,
    Gender,
    NutritionGoal,
    calculate_mifflin_st_jeor_targets,
)

profile_router = APIRouter(prefix="/api/v1/profile", tags=["Profile"])


def _to_profile_out(profile: UserProfile) -> ProfileOut:
    return ProfileOut(
        id=profile.id,
        user_id=profile.user_id,
        age=profile.age,
        gender=Gender(profile.gender),
        height_cm=profile.height_cm,
        current_weight_kg=profile.current_weight_kg,
        target_weight_kg=profile.target_weight_kg,
        activity_level=ActivityLevel(profile.activity_level),
        goal=NutritionGoal(profile.goal),
        meals_per_day=profile.meals_per_day,
        dietary_restrictions=profile.dietary_restrictions,
        allergies=profile.allergies,
        disliked_foods=profile.disliked_foods,
        home_cooking_habit=profile.home_cooking_habit,
        budget_level=profile.budget_level,
        household_size=profile.household_size,
        delivery_zone_id=profile.delivery_zone_id,
        health_conditions=list(profile.health_conditions or []),
        medications=profile.medications or "",
        health_notes=profile.health_notes or "",
        bmr_kcal=profile.bmr_kcal,
        tdee_kcal=profile.tdee_kcal,
        calculated_target_kcal=profile.calculated_target_kcal,
        calculated_protein_g=profile.calculated_protein_g,
        calculated_fat_g=profile.calculated_fat_g,
        calculated_carbs_g=profile.calculated_carbs_g,
        calculated_water_ml=profile.calculated_water_ml,
        manual_target_kcal=profile.manual_target_kcal,
        manual_protein_g=profile.manual_protein_g,
        manual_fat_g=profile.manual_fat_g,
        manual_carbs_g=profile.manual_carbs_g,
        manual_water_ml=profile.manual_water_ml,
        effective_target_kcal=profile.manual_target_kcal or profile.calculated_target_kcal,
        effective_protein_g=profile.manual_protein_g or profile.calculated_protein_g,
        effective_fat_g=profile.manual_fat_g or profile.calculated_fat_g,
        effective_carbs_g=profile.manual_carbs_g or profile.calculated_carbs_g,
        effective_water_ml=profile.manual_water_ml or profile.calculated_water_ml,
    )


def _require_profile(db: Session, user_id: int) -> UserProfile:
    profile = db.scalar(select(UserProfile).where(UserProfile.user_id == user_id))
    if profile is None:
        raise AppError(
            ErrorCode.NOT_FOUND,
            "Biometrik profil hali to'ldirilmagan",
            status_code=404,
        )
    return profile


def _snapshot_state(profile: UserProfile) -> dict[str, object]:
    return {
        "age": profile.age,
        "height_cm": profile.height_cm,
        "weight_kg": profile.current_weight_kg,
        "target_weight_kg": profile.target_weight_kg,
        "goal": profile.goal,
        "household_size": profile.household_size,
        "calculated_target_kcal": profile.manual_target_kcal or profile.calculated_target_kcal,
    }


def _record_metric_snapshot(
    db: Session,
    *,
    user_id: int,
    profile: UserProfile,
    old_state: dict[str, object] | None,
) -> None:
    new_state = _snapshot_state(profile)
    has_existing = db.scalar(
        select(BodyMetricSnapshot.id).where(BodyMetricSnapshot.user_id == user_id).limit(1)
    )
    if old_state is None or has_existing is None:
        changed_fields = list(new_state.keys())
        previous: dict[str, object] = {} if old_state is None else dict(old_state)
    else:
        changed_fields = [k for k, v in new_state.items() if old_state.get(k) != v]
        if not changed_fields:
            return
        previous = {k: old_state[k] for k in changed_fields}

    db.add(
        BodyMetricSnapshot(
            user_id=user_id,
            logged_at=utc_now(),
            age=int(new_state["age"]) if new_state["age"] is not None else None,
            height_cm=float(new_state["height_cm"]) if new_state["height_cm"] is not None else None,
            weight_kg=float(new_state["weight_kg"]) if new_state["weight_kg"] is not None else None,
            target_weight_kg=(
                float(new_state["target_weight_kg"])
                if new_state["target_weight_kg"] is not None
                else None
            ),
            goal=str(new_state["goal"]) if new_state["goal"] is not None else None,
            household_size=(
                int(new_state["household_size"])
                if new_state["household_size"] is not None
                else None
            ),
            calculated_target_kcal=(
                int(new_state["calculated_target_kcal"])
                if new_state["calculated_target_kcal"] is not None
                else None
            ),
            changed_fields=changed_fields,
            previous=previous,
        )
    )


@profile_router.get(
    "",
    response_model=ProfileOut,
    summary="Foydalanuvchining biometrik profili va BMR/TDEE ko'rsatkichlari",
    responses=error_responses(401, 404),
)
def get_profile(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> ProfileOut:
    """Fetch the authenticated user's biometric profile and daily targets."""
    return _to_profile_out(_require_profile(db, user.id))


@profile_router.put(
    "",
    response_model=ProfileOut,
    summary="Onboarding biometrik profilini saqlash va BMR/TDEE hisoblash",
    responses=error_responses(401, 404, 422),
)
def upsert_profile(
    payload: ProfileUpsertIn,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> ProfileOut:
    """Create or update onboarding biometrics and calculate Mifflin-St Jeor targets."""
    if payload.delivery_zone_id is not None:
        zone = db.get(DeliveryZone, payload.delivery_zone_id)
        if zone is None or not zone.is_active:
            raise AppError(
                ErrorCode.NOT_FOUND,
                "Tanlangan yetkazib berish zonasi topilmadi",
                status_code=404,
            )

    targets = calculate_mifflin_st_jeor_targets(
        age=payload.age,
        gender=payload.gender,
        height_cm=payload.height_cm,
        weight_kg=payload.current_weight_kg,
        activity_level=payload.activity_level,
        goal=payload.goal,
    )

    profile = db.scalar(select(UserProfile).where(UserProfile.user_id == user.id))
    is_new = profile is None
    old_state = _snapshot_state(profile) if profile is not None else None
    if profile is None:
        profile = UserProfile(user_id=user.id)
        db.add(profile)

    profile.age = payload.age
    profile.gender = payload.gender.value
    profile.height_cm = payload.height_cm
    profile.current_weight_kg = payload.current_weight_kg
    profile.target_weight_kg = payload.target_weight_kg
    profile.activity_level = payload.activity_level.value
    profile.goal = payload.goal.value
    profile.meals_per_day = payload.meals_per_day
    profile.dietary_restrictions = payload.dietary_restrictions
    profile.allergies = payload.allergies
    profile.disliked_foods = payload.disliked_foods
    profile.home_cooking_habit = payload.home_cooking_habit
    profile.budget_level = payload.budget_level
    profile.household_size = payload.household_size
    profile.delivery_zone_id = payload.delivery_zone_id
    profile.health_conditions = list(payload.health_conditions)
    profile.medications = payload.medications.strip()
    profile.health_notes = payload.health_notes.strip()

    profile.bmr_kcal = targets.bmr_kcal
    profile.tdee_kcal = targets.tdee_kcal
    profile.calculated_target_kcal = targets.target_kcal
    profile.calculated_protein_g = targets.protein_g
    profile.calculated_fat_g = targets.fat_g
    profile.calculated_carbs_g = targets.carbs_g
    profile.calculated_water_ml = targets.water_ml

    if is_new:
        db.add(
            WeightLog(
                user_id=user.id,
                weight_kg=payload.current_weight_kg,
                logged_date=date.today(),
                note="Boshlang'ich vazn",
            )
        )

    # Keep OnboardingProfile + structured rows synchronized when client saves via legacy PUT /profile
    onboarding = get_or_create_onboarding(db, user.id)
    ob_data = dict(onboarding.data or {})
    ident = dict(ob_data.get("identity") or {})
    ident["age"] = payload.age
    ident["gender"] = payload.gender.value
    if payload.delivery_zone_id is not None:
        ident["delivery_zone_id"] = payload.delivery_zone_id
    ob_data["identity"] = ident

    met = dict(ob_data.get("metrics") or {})
    met.update(
        {
            "age": payload.age,
            "height_cm": payload.height_cm,
            "current_weight_kg": payload.current_weight_kg,
            "target_weight_kg": payload.target_weight_kg,
            "goal": payload.goal.value,
        }
    )
    ob_data["metrics"] = met

    sched = dict(ob_data.get("schedule") or {})
    sched["activity_level"] = payload.activity_level.value
    sched["meals_per_day"] = payload.meals_per_day
    ob_data["schedule"] = sched

    prefs = dict(ob_data.get("preferences") or {})
    prefs["allergies"] = [
        {"slug": a.lower(), "name_uz": a, "severity": "allergy"}
        for a in payload.allergies
    ]
    prefs["disliked_foods"] = list(payload.disliked_foods)
    prefs["dietary_restrictions"] = list(payload.dietary_restrictions)
    prefs["eating_style"] = payload.home_cooking_habit
    prefs["budget_level"] = payload.budget_level
    prefs["household_size"] = payload.household_size
    ob_data["preferences"] = prefs

    if (
        "health_conditions" in payload.model_fields_set
        or "medications" in payload.model_fields_set
        or "health_notes" in payload.model_fields_set
    ):
        med = dict(ob_data.get("medical") or {})
        if "health_conditions" in payload.model_fields_set:
            normalized_conds = [
                {"slug": normalize_condition_slug(c), "status": "active"}
                for c in payload.health_conditions
                if normalize_condition_slug(c) not in ("", "none", "other")
            ]
            med["conditions"] = normalized_conds
            med["no_conditions"] = len(normalized_conds) == 0
        if "medications" in payload.model_fields_set:
            med["medications"] = payload.medications.strip()
        if "health_notes" in payload.model_fields_set:
            med["other_conditions"] = payload.health_notes.strip()
        ob_data["medical"] = med

    onboarding.data = ob_data
    db.flush()
    _sync_structured_rows(db, user.id, onboarding.data)
    backfill_onboarding_from_profile(db, user, onboarding, profile=profile, force=True)
    db.flush()
    evaluate_assignment(
        db,
        user,
        trigger_reason="Onboarding yakunlandi" if is_new else "Profil ma'lumotlari yangilandi",
        commit=False,
    )

    _record_metric_snapshot(
        db,
        user_id=user.id,
        profile=profile,
        old_state=old_state,
    )

    db.commit()
    db.refresh(profile)
    return _to_profile_out(profile)


@profile_router.patch(
    "/targets",
    response_model=ProfileOut,
    summary="Kunlik kcal, makro va suv me'yorini qo'lda tahrirlash",
    responses=error_responses(401, 404, 422),
)
def override_targets(
    payload: TargetOverrideIn,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> ProfileOut:
    """Allow manual overrides of calculated daily kcal, macro, and water targets."""
    profile = _require_profile(db, user.id)
    old_state = _snapshot_state(profile)
    if payload.clear_overrides:
        profile.manual_target_kcal = None
        profile.manual_protein_g = None
        profile.manual_fat_g = None
        profile.manual_carbs_g = None
        profile.manual_water_ml = None
    else:
        if payload.manual_target_kcal is not None:
            profile.manual_target_kcal = payload.manual_target_kcal
        if payload.manual_protein_g is not None:
            profile.manual_protein_g = payload.manual_protein_g
        if payload.manual_fat_g is not None:
            profile.manual_fat_g = payload.manual_fat_g
        if payload.manual_carbs_g is not None:
            profile.manual_carbs_g = payload.manual_carbs_g
        if payload.manual_water_ml is not None:
            profile.manual_water_ml = payload.manual_water_ml

    _record_metric_snapshot(
        db,
        user_id=user.id,
        profile=profile,
        old_state=old_state,
    )
    db.commit()
    db.refresh(profile)
    return _to_profile_out(profile)


@profile_router.post(
    "/weights",
    response_model=WeightLogOut,
    status_code=201,
    summary="Vazn qaydi qo'shish (kg)",
    responses=error_responses(401, 422),
)
def log_weight(
    payload: WeightLogIn,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> WeightLogOut:
    """Record a metric weight measurement (kg) and update profile current_weight_kg."""
    log_date = payload.logged_date or date.today()
    entry = WeightLog(
        user_id=user.id,
        weight_kg=payload.weight_kg,
        logged_date=log_date,
        note=payload.note,
    )
    db.add(entry)

    profile = db.scalar(select(UserProfile).where(UserProfile.user_id == user.id))
    if profile is not None:
        old_state = _snapshot_state(profile)
        profile.current_weight_kg = payload.weight_kg
        targets = calculate_mifflin_st_jeor_targets(
            age=profile.age,
            gender=Gender(profile.gender),
            height_cm=profile.height_cm,
            weight_kg=payload.weight_kg,
            activity_level=ActivityLevel(profile.activity_level),
            goal=NutritionGoal(profile.goal),
        )
        profile.bmr_kcal = targets.bmr_kcal
        profile.tdee_kcal = targets.tdee_kcal
        profile.calculated_target_kcal = targets.target_kcal
        profile.calculated_protein_g = targets.protein_g
        profile.calculated_fat_g = targets.fat_g
        profile.calculated_carbs_g = targets.carbs_g
        profile.calculated_water_ml = targets.water_ml
        _record_metric_snapshot(
            db,
            user_id=user.id,
            profile=profile,
            old_state=old_state,
        )

    db.commit()
    db.refresh(entry)
    return WeightLogOut.model_validate(entry)


@profile_router.get(
    "/weights",
    response_model=list[WeightLogOut],
    summary="Vazn o'zgarishi tarixi (kg)",
    responses=error_responses(401),
)
def list_weights(
    limit: int = Query(default=60, ge=1, le=365),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> list[WeightLogOut]:
    """List user's chronological weight log entries."""
    rows = db.scalars(
        select(WeightLog)
        .where(WeightLog.user_id == user.id)
        .order_by(WeightLog.logged_date.asc(), WeightLog.id.asc())
        .limit(limit)
    ).all()
    return [WeightLogOut.model_validate(r) for r in rows]


@profile_router.get(
    "/metric-history",
    response_model=list[BodyMetricSnapshotOut],
    summary="Tana ko'rsatkichlari o'zgarish tarixi (eng yangilari birinchi)",
    responses=error_responses(401),
)
def get_metric_history(
    limit: int = Query(default=50, ge=1, le=200),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> list[BodyMetricSnapshotOut]:
    """Return newest-first body-metric change snapshots for the authenticated user."""
    rows = db.scalars(
        select(BodyMetricSnapshot)
        .where(BodyMetricSnapshot.user_id == user.id)
        .order_by(BodyMetricSnapshot.logged_at.desc(), BodyMetricSnapshot.id.desc())
        .limit(limit)
    ).all()
    return [BodyMetricSnapshotOut.model_validate(r) for r in rows]


@profile_router.post(
    "/water",
    response_model=WaterDailySummaryOut,
    status_code=201,
    summary="Ichilgan suv miqdorini qo'shish (ml)",
    responses=error_responses(401, 422),
)
def log_water(
    payload: WaterLogIn,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> WaterDailySummaryOut:
    """Log water intake in milliliters (ml) and return the updated daily summary."""
    log_date = payload.logged_date or date.today()
    db.add(
        WaterLog(
            user_id=user.id,
            amount_ml=payload.amount_ml,
            logged_date=log_date,
        )
    )
    db.commit()
    return get_water_summary(target_date=log_date, user=user, db=db)


@profile_router.get(
    "/water",
    response_model=WaterDailySummaryOut,
    summary="Kunlik suv ichish hisoblagichi (ml)",
    responses=error_responses(401),
)
def get_water_summary(
    target_date: date | None = Query(default=None, alias="date"),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> WaterDailySummaryOut:
    """Return daily water intake entries and remaining target in ml."""
    day = target_date or date.today()
    entries = db.scalars(
        select(WaterLog)
        .where(WaterLog.user_id == user.id, WaterLog.logged_date == day)
        .order_by(WaterLog.id.asc())
    ).all()
    total_ml = sum(item.amount_ml for item in entries)
    profile = db.scalar(select(UserProfile).where(UserProfile.user_id == user.id))
    target_ml = (
        (profile.manual_water_ml or profile.calculated_water_ml)
        if profile is not None
        else 2000
    )
    return WaterDailySummaryOut(
        logged_date=day,
        total_ml=total_ml,
        target_ml=target_ml,
        remaining_ml=max(0, target_ml - total_ml),
        entries=[WaterLogOut.model_validate(e) for e in entries],
    )


@profile_router.get(
    "/progress",
    response_model=ProfileProgressOut,
    summary="Vazn dinamikasi, maqsadgacha qolgan vazn va seriya (streak)",
    responses=error_responses(401, 404),
)
def get_progress(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> ProfileProgressOut:
    """Return weight trend, goal delta, water progress, and consecutive active streak days."""
    profile = _require_profile(db, user.id)
    weights = db.scalars(
        select(WeightLog)
        .where(WeightLog.user_id == user.id)
        .order_by(WeightLog.logged_date.asc(), WeightLog.id.asc())
    ).all()
    start_weight = weights[0].weight_kg if weights else profile.current_weight_kg
    current_weight = weights[-1].weight_kg if weights else profile.current_weight_kg

    today = date.today()
    water_rows = db.scalars(
        select(WaterLog).where(WaterLog.user_id == user.id, WaterLog.logged_date == today)
    ).all()
    today_water_ml = sum(w.amount_ml for w in water_rows)
    target_water_ml = profile.manual_water_ml or profile.calculated_water_ml

    # Compute active streak across weight & water logs ending today or yesterday
    logged_dates = {w.logged_date for w in weights} | set(
        db.scalars(select(WaterLog.logged_date).where(WaterLog.user_id == user.id)).all()
    )
    streak = 0
    cursor = today if today in logged_dates else today - timedelta(days=1)
    while cursor in logged_dates:
        streak += 1
        cursor -= timedelta(days=1)

    return ProfileProgressOut(
        current_weight_kg=round(current_weight, 2),
        start_weight_kg=round(start_weight, 2),
        target_weight_kg=round(profile.target_weight_kg, 2),
        weight_change_kg=round(current_weight - start_weight, 2),
        remaining_to_goal_kg=round(abs(profile.target_weight_kg - current_weight), 2),
        today_water_ml=today_water_ml,
        target_water_ml=target_water_ml,
        streak_days=streak,
        weight_history=[WeightLogOut.model_validate(w) for w in weights],
    )
