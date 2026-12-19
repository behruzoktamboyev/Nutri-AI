from datetime import date, timedelta
from uuid import uuid4

from fastapi import APIRouter, Depends, Response
from sqlalchemy import select
from sqlalchemy.orm import Session, selectinload

from app.adapters import get_payment_provider
from app.api.deps import get_current_user, require_db_roles
from app.api.routes.plans import _serialize_plan
from app.api.routes.profile import _to_profile_out
from app.core.config import Settings, get_settings
from app.core.errors import AppError, ErrorCode, error_responses
from app.core.security import UserRole
from app.db.base import utc_now
from app.db.models.auth import User
from app.db.models.dish import Dish
from app.db.models.log import FoodLog
from app.db.models.marketplace import PaymentTransaction
from app.db.models.plan import MealPlan, MealPlanDay, MealPlanItem
from app.db.models.portals import ClientConsent, Consultation, DietitianProfile
from app.db.models.profile import UserProfile, WeightLog
from app.db.session import get_db
from app.schemas.log import FoodLogOut
from app.schemas.marketplace import PaymentTransactionOut
from app.schemas.plan import MealPlanOut
from app.schemas.portals import (
    ClientConsentOut,
    ConsentGrantIn,
    ConsentedClientSummaryOut,
    ConsultationBookIn,
    ConsultationBookOut,
    ConsultationOut,
    DietitianOut,
    DietitianPlanPushIn,
    DietitianTargetPushIn,
)
from app.schemas.profile import WeightLogOut
from app.services.meal_planner import (
    load_full_plan,
    rebuild_grocery_list,
    recalculate_day_totals,
)

dietitian_router = APIRouter(tags=["Dietitians & Consultations"])


def _resolve_dietitian_profile(db: Session, user: User) -> DietitianProfile:
    prof = db.scalar(select(DietitianProfile).where(DietitianProfile.user_id == user.id))
    if prof is None and UserRole(user.role) == UserRole.ADMIN:
        prof = db.scalar(select(DietitianProfile).order_by(DietitianProfile.id.asc()).limit(1))
    if prof is None:
        raise AppError(ErrorCode.NOT_FOUND, "Dietolog profili topilmadi", status_code=404)
    return prof


def _require_dietitian_consent(
    db: Session,
    *,
    dietitian_id: int,
    client_user_id: int,
) -> ClientConsent:
    consent = db.scalar(
        select(ClientConsent).where(
            ClientConsent.client_user_id == client_user_id,
            ClientConsent.grantee_type == "dietitian",
            ClientConsent.grantee_id == dietitian_id,
            ClientConsent.is_active.is_(True),
        )
    )
    if consent is None:
        raise AppError(
            ErrorCode.FORBIDDEN_ROLE,
            "Mijoz ma'lumotlarini ko'rish uchun uning faol roziligi (consent) talab qilinadi",
            status_code=403,
        )
    return consent


@dietitian_router.get(
    "/api/v1/dietitians",
    response_model=list[DietitianOut],
    summary="Tasdiqlangan dietologlar ro'yxati",
)
def list_verified_dietitians(db: Session = Depends(get_db)) -> list[DietitianOut]:
    """List verified dietitians available for 1-on-1 consultations."""
    rows = db.scalars(
        select(DietitianProfile)
        .where(DietitianProfile.is_verified.is_(True))
        .order_by(DietitianProfile.rating.desc(), DietitianProfile.id.asc())
    ).all()
    return [DietitianOut.model_validate(r) for r in rows]


@dietitian_router.post(
    "/api/v1/consultations",
    response_model=ConsultationBookOut,
    status_code=201,
    summary="Dietolog bilan 1-ga-1 pullik konsultatsiyani band qilish",
    responses=error_responses(401, 404, 422),
)
def book_consultation(
    payload: ConsultationBookIn,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> ConsultationBookOut:
    """Book a 1-on-1 consultation and process payment via PaymentProvider."""
    dietitian = db.get(DietitianProfile, payload.dietitian_id)
    if dietitian is None or not dietitian.is_verified:
        raise AppError(ErrorCode.NOT_FOUND, "Tasdiqlangan dietolog topilmadi", status_code=404)

    provider = get_payment_provider(settings)
    intent = provider.create_payment(
        order_reference=f"CONS-{dietitian.id}-{uuid4().hex[:6].upper()}",
        amount_uzs=dietitian.consultation_price_uzs,
        method=payload.payment_method,
    )
    now = utc_now()
    tx = PaymentTransaction(
        user_id=user.id,
        purpose="consultation",
        provider=intent.provider,
        method=intent.method.value,
        external_reference=intent.external_reference,
        amount_uzs=intent.amount_uzs,
        status=intent.status.value,
        paid_at=now if intent.status.value == "paid" else None,
    )
    db.add(tx)
    db.flush()

    consultation = Consultation(
        client_user_id=user.id,
        dietitian_id=dietitian.id,
        scheduled_at=payload.scheduled_at,
        topic_uz=payload.topic_uz.strip(),
        price_uzs=dietitian.consultation_price_uzs,
        status="scheduled",
        payment_transaction_id=tx.id,
    )
    db.add(consultation)
    db.commit()
    db.refresh(consultation)
    db.refresh(tx)
    return ConsultationBookOut(
        consultation=ConsultationOut.model_validate(consultation),
        transaction=PaymentTransactionOut.model_validate(tx),
    )


@dietitian_router.get(
    "/api/v1/consultations/me",
    response_model=list[ConsultationOut],
    summary="Foydalanuvchining band qilingan konsultatsiyalari",
    responses=error_responses(401),
)
def list_my_consultations(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> list[ConsultationOut]:
    """List consultations booked by the authenticated B2C user."""
    rows = db.scalars(
        select(Consultation)
        .where(Consultation.client_user_id == user.id)
        .order_by(Consultation.id.desc())
    ).all()
    return [ConsultationOut.model_validate(r) for r in rows]


@dietitian_router.post(
    "/api/v1/dietitians/{dietitian_id}/consent",
    response_model=ClientConsentOut,
    status_code=201,
    summary="Biometrik va kundalik ma'lumotlarni ulashishga rozilik berish",
    responses=error_responses(401, 404),
)
def grant_dietitian_consent(
    dietitian_id: int,
    payload: ConsentGrantIn,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> ClientConsentOut:
    """Explicitly grant or update consent for a dietitian to view client data & push plans."""
    dietitian = db.get(DietitianProfile, dietitian_id)
    if dietitian is None or not dietitian.is_verified:
        raise AppError(ErrorCode.NOT_FOUND, "Dietolog topilmadi", status_code=404)

    consent = db.scalar(
        select(ClientConsent).where(
            ClientConsent.client_user_id == user.id,
            ClientConsent.grantee_type == "dietitian",
            ClientConsent.grantee_id == dietitian.id,
        )
    )
    now = utc_now()
    if consent is None:
        consent = ClientConsent(
            client_user_id=user.id,
            grantee_type="dietitian",
            grantee_id=dietitian.id,
            share_biometrics=payload.share_biometrics,
            share_food_logs=payload.share_food_logs,
            share_weight_logs=payload.share_weight_logs,
            is_active=True,
            granted_at=now,
        )
        db.add(consent)
    else:
        consent.share_biometrics = payload.share_biometrics
        consent.share_food_logs = payload.share_food_logs
        consent.share_weight_logs = payload.share_weight_logs
        consent.is_active = True
        consent.granted_at = now
        consent.revoked_at = None

    db.commit()
    db.refresh(consent)
    return ClientConsentOut.model_validate(consent)


@dietitian_router.delete(
    "/api/v1/dietitians/{dietitian_id}/consent",
    status_code=204,
    summary="Dietologga berilgan rozilikni bekor qilish",
    responses=error_responses(401, 404),
)
def revoke_dietitian_consent(
    dietitian_id: int,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> Response:
    """Revoke active data-sharing consent for a dietitian."""
    consent = db.scalar(
        select(ClientConsent).where(
            ClientConsent.client_user_id == user.id,
            ClientConsent.grantee_type == "dietitian",
            ClientConsent.grantee_id == dietitian_id,
            ClientConsent.is_active.is_(True),
        )
    )
    if consent is None:
        raise AppError(ErrorCode.NOT_FOUND, "Faol rozilik topilmadi", status_code=404)
    consent.is_active = False
    consent.revoked_at = utc_now()
    db.commit()
    return Response(status_code=204)


@dietitian_router.get(
    "/api/v1/dietitians/consents/me",
    response_model=list[ClientConsentOut],
    summary="Mijozning barcha faol/bekor qilingan roziliklari",
    responses=error_responses(401),
)
def list_my_consents(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> list[ClientConsentOut]:
    """List data-sharing consents granted by the authenticated user."""
    rows = db.scalars(
        select(ClientConsent)
        .where(ClientConsent.client_user_id == user.id)
        .order_by(ClientConsent.id.desc())
    ).all()
    return [ClientConsentOut.model_validate(r) for r in rows]


@dietitian_router.get(
    "/api/v1/dietitian/consultations",
    response_model=list[ConsultationOut],
    summary="Dietologning konsultatsiyalar jadvali (Dietolog)",
    responses=error_responses(401, 403),
)
def list_dietitian_consultations(
    actor: User = Depends(require_db_roles(UserRole.DIETITIAN, UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> list[ConsultationOut]:
    """List consultations booked with the authenticated dietitian."""
    prof = _resolve_dietitian_profile(db, actor)
    rows = db.scalars(
        select(Consultation)
        .where(Consultation.dietitian_id == prof.id)
        .order_by(Consultation.scheduled_at.asc())
    ).all()
    return [ConsultationOut.model_validate(r) for r in rows]


@dietitian_router.get(
    "/api/v1/dietitian/clients",
    response_model=list[ClientConsentOut],
    summary="Rozilik bergan mijozlar ro'yxati (Dietolog)",
    responses=error_responses(401, 403),
)
def list_consented_clients(
    actor: User = Depends(require_db_roles(UserRole.DIETITIAN, UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> list[ClientConsentOut]:
    """List clients who currently have active consent with this dietitian."""
    prof = _resolve_dietitian_profile(db, actor)
    rows = db.scalars(
        select(ClientConsent)
        .where(
            ClientConsent.grantee_type == "dietitian",
            ClientConsent.grantee_id == prof.id,
            ClientConsent.is_active.is_(True),
        )
        .order_by(ClientConsent.id.desc())
    ).all()
    return [ClientConsentOut.model_validate(r) for r in rows]


@dietitian_router.get(
    "/api/v1/dietitian/clients/{client_user_id}/summary",
    response_model=ConsentedClientSummaryOut,
    summary="Rozilik bergan mijozning biometriyasi, kundaligi va vazn dinamikasi (Dietolog)",
    responses=error_responses(401, 403, 404),
)
def get_consented_client_summary(
    client_user_id: int,
    actor: User = Depends(require_db_roles(UserRole.DIETITIAN, UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> ConsentedClientSummaryOut:
    """View client metrics, logs, and weights; strictly blocked (403) without active consent."""
    prof = _resolve_dietitian_profile(db, actor)
    consent = _require_dietitian_consent(
        db, dietitian_id=prof.id, client_user_id=client_user_id
    )
    client_user = db.get(User, client_user_id)
    if client_user is None:
        raise AppError(ErrorCode.NOT_FOUND, "Mijoz topilmadi", status_code=404)

    profile_row = (
        db.scalar(select(UserProfile).where(UserProfile.user_id == client_user_id))
        if consent.share_biometrics
        else None
    )
    logs = (
        db.scalars(
            select(FoodLog)
            .where(FoodLog.user_id == client_user_id)
            .order_by(FoodLog.logged_date.desc(), FoodLog.id.desc())
            .limit(30)
        ).all()
        if consent.share_food_logs
        else []
    )
    weights = (
        db.scalars(
            select(WeightLog)
            .where(WeightLog.user_id == client_user_id)
            .order_by(WeightLog.logged_date.asc())
        ).all()
        if consent.share_weight_logs
        else []
    )

    target_kcal = (
        (profile_row.manual_target_kcal or profile_row.calculated_target_kcal)
        if profile_row
        else 2000
    )
    week_start = date.today() - timedelta(days=6)
    by_day: dict[date, int] = {}
    for l in logs:
        if l.logged_date >= week_start:
            by_day[l.logged_date] = by_day.get(l.logged_date, 0) + l.kcal
    on_target = sum(1 for kcal in by_day.values() if target_kcal * 0.9 <= kcal <= target_kcal * 1.1)
    adherence_7d_pct = round((on_target / 7.0) * 100.0, 1)

    return ConsentedClientSummaryOut(
        client_user_id=client_user.id,
        full_name=client_user.full_name,
        consent=ClientConsentOut.model_validate(consent),
        profile=_to_profile_out(profile_row) if profile_row else None,
        recent_food_logs=[FoodLogOut.model_validate(l) for l in logs],
        weight_history=[WeightLogOut.model_validate(w) for w in weights],
        adherence_7d_pct=adherence_7d_pct,
    )


@dietitian_router.patch(
    "/api/v1/dietitian/clients/{client_user_id}/targets",
    summary="Rozilik bergan mijozga shaxsiy makro maqsadlarini yuborish (Dietolog)",
    responses=error_responses(401, 403, 404, 422),
)
def push_client_macro_targets(
    client_user_id: int,
    payload: DietitianTargetPushIn,
    actor: User = Depends(require_db_roles(UserRole.DIETITIAN, UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> dict[str, object]:
    """Push custom kcal & macro targets to a consented client's biometric profile."""
    prof = _resolve_dietitian_profile(db, actor)
    _require_dietitian_consent(db, dietitian_id=prof.id, client_user_id=client_user_id)

    client_profile = db.scalar(select(UserProfile).where(UserProfile.user_id == client_user_id))
    if client_profile is None:
        raise AppError(
            ErrorCode.NOT_FOUND,
            "Mijoz hali biometrik profilni to'ldirmagan",
            status_code=404,
        )

    client_profile.manual_target_kcal = payload.target_kcal
    client_profile.manual_protein_g = payload.protein_g
    client_profile.manual_fat_g = payload.fat_g
    client_profile.manual_carbs_g = payload.carbs_g
    if payload.water_ml is not None:
        client_profile.manual_water_ml = payload.water_ml

    db.commit()
    return {
        "updated": True,
        "client_user_id": client_user_id,
        "target_kcal": payload.target_kcal,
    }


@dietitian_router.post(
    "/api/v1/dietitian/clients/{client_user_id}/meal-plan",
    response_model=MealPlanOut,
    status_code=201,
    summary="Rozilik bergan mijoz jadvaliga dietolog tuzgan shaxsiy ratsionni yuborish",
    responses=error_responses(401, 403, 404, 422),
)
def push_dietitian_meal_plan(
    client_user_id: int,
    payload: DietitianPlanPushIn,
    actor: User = Depends(require_db_roles(UserRole.DIETITIAN, UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> MealPlanOut:
    """Create and activate a dietitian-prescribed meal plan directly on a consented client."""
    prof = _resolve_dietitian_profile(db, actor)
    _require_dietitian_consent(db, dietitian_id=prof.id, client_user_id=client_user_id)

    client_user = db.get(User, client_user_id)
    if client_user is None:
        raise AppError(ErrorCode.NOT_FOUND, "Mijoz topilmadi", status_code=404)

    dish_ids = {i.dish_id for i in payload.items}
    dishes = {
        d.id: d
        for d in db.scalars(
            select(Dish).where(Dish.id.in_(dish_ids), Dish.is_archived.is_(False))
        ).all()
    }
    if len(dishes) != len(dish_ids):
        raise AppError(
            ErrorCode.NOT_FOUND,
            "Tanlangan taomlardan biri bazada topilmadi",
            status_code=404,
        )

    prev_plans = db.scalars(
        select(MealPlan).where(MealPlan.user_id == client_user_id, MealPlan.is_active.is_(True))
    ).all()
    for prev in prev_plans:
        prev.is_active = False

    start = payload.start_date or date.today()
    client_prof = db.scalar(select(UserProfile).where(UserProfile.user_id == client_user_id))
    target_kcal = (
        (client_prof.manual_target_kcal or client_prof.calculated_target_kcal)
        if client_prof
        else 2000
    )
    plan = MealPlan(
        user_id=client_user_id,
        title_uz=payload.title_uz.strip(),
        days_count=payload.days_count,
        start_date=start,
        target_kcal=target_kcal,
        target_protein_g=(
            (client_prof.manual_protein_g or client_prof.calculated_protein_g)
            if client_prof
            else 110
        ),
        target_fat_g=(
            (client_prof.manual_fat_g or client_prof.calculated_fat_g) if client_prof else 60
        ),
        target_carbs_g=(
            (client_prof.manual_carbs_g or client_prof.calculated_carbs_g) if client_prof else 240
        ),
        tolerance_pct=5,
        household_multiplier=1.0,
        provider="dietitian",
        source="dietitian",
        is_active=True,
    )
    db.add(plan)
    db.flush()

    by_day: dict[int, list] = {}
    for item in payload.items:
        by_day.setdefault(item.day_index, []).append(item)

    for day_idx in range(1, payload.days_count + 1):
        day_row = MealPlanDay(
            meal_plan_id=plan.id,
            day_index=day_idx,
            plan_date=start + timedelta(days=day_idx - 1),
        )
        plan.days.append(day_row)
        db.flush()
        for sort_i, item_in in enumerate(by_day.get(day_idx, [])):
            dish = dishes[item_in.dish_id]
            factor = item_in.weight_g / 100.0
            day_row.items.append(
                MealPlanItem(
                    meal_slot=item_in.meal_slot,
                    dish_id=dish.id,
                    weight_g=item_in.weight_g,
                    kcal=round(dish.kcal_per_100g * factor),
                    protein_g=round(dish.protein_g_per_100g * factor, 1),
                    fat_g=round(dish.fat_g_per_100g * factor, 1),
                    carbs_g=round(dish.carbs_g_per_100g * factor, 1),
                    fulfillment_mode="home_cook",
                    sort_order=sort_i,
                )
            )
        recalculate_day_totals(day_row)

    rebuild_grocery_list(db, plan)
    db.commit()
    return _serialize_plan(db, load_full_plan(db, plan.id))
