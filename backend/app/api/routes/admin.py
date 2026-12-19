from datetime import timedelta

from fastapi import APIRouter, Depends
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.api.deps import require_db_roles
from app.core.config import Settings, get_settings
from app.core.errors import AppError, ErrorCode, error_responses
from app.core.security import SubscriptionTier, UserRole
from app.db.base import utc_now
from app.db.models.auth import User, UserSession
from app.db.models.log import FoodLog
from app.db.models.marketplace import KitchenMenuItem, Order, PartnerKitchen
from app.db.models.photo import AIPhotoAnalysis
from app.db.models.plan import MealPlanItem
from app.db.models.platform import DeliveryZone, PlatformSetting
from app.db.models.portals import B2BOrganization, Consultation
from app.db.models.subscription import Subscription
from app.db.session import get_db
from app.schemas.common import DeliveryZoneOut
from app.schemas.marketplace import KitchenMenuItemOut
from app.schemas.portals import (
    AdminAnalyticsOut,
    AdminCommercialOverviewOut,
    AdminDeliveryZoneCreateIn,
    AdminDeliveryZoneUpdateIn,
    AdminKitchenUpdateIn,
    AdminMenuAuditIn,
    AdminMRRBreakdownOut,
    AdminPartnerAccuracyOut,
    AdminPlatformSettingsOut,
    AdminPlatformSettingsUpdateIn,
    AdminRetentionCohortsOut,
    B2BOrganizationOut,
    KitchenPortalProfileOut,
)
from app.api.routes.marketplace import _serialize_menu_item

admin_router = APIRouter(prefix="/api/v1/admin", tags=["Admin"])


@admin_router.get(
    "/kitchens",
    response_model=list[KitchenPortalProfileOut],
    summary="Barcha hamkor oshxonalar ro'yxati (Admin)",
    responses=error_responses(401, 403),
)
def admin_list_kitchens(
    _admin: User = Depends(require_db_roles(UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> list[KitchenPortalProfileOut]:
    """List all partner kitchens regardless of approval status (Admin only)."""
    rows = db.scalars(select(PartnerKitchen).order_by(PartnerKitchen.id.asc())).all()
    return [KitchenPortalProfileOut.model_validate(r) for r in rows]


@admin_router.patch(
    "/kitchens/{kitchen_id}",
    response_model=KitchenPortalProfileOut,
    summary="Oshxonani tasdiqlash/to'xtatish va komissiyani o'zgartirish (Admin)",
    responses=error_responses(401, 403, 404, 422),
)
def admin_update_kitchen(
    kitchen_id: int,
    payload: AdminKitchenUpdateIn,
    _admin: User = Depends(require_db_roles(UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> KitchenPortalProfileOut:
    """Approve/suspend a partner kitchen or override its commission_rate_bps (1200–1500)."""
    kitchen = db.get(PartnerKitchen, kitchen_id)
    if kitchen is None:
        raise AppError(ErrorCode.NOT_FOUND, "Hamkor oshxona topilmadi", status_code=404)

    if payload.approval_status is not None:
        kitchen.approval_status = payload.approval_status
    if payload.is_active is not None:
        kitchen.is_active = payload.is_active
    if payload.commission_rate_bps is not None:
        kitchen.commission_rate_bps = payload.commission_rate_bps

    db.commit()
    db.refresh(kitchen)
    return KitchenPortalProfileOut.model_validate(kitchen)


@admin_router.get(
    "/menu-items/flagged",
    response_model=list[KitchenMenuItemOut],
    summary="Shubhali deb belgilangan menyu yorliqlari (Admin)",
    responses=error_responses(401, 403),
)
def admin_list_flagged_menu_items(
    _admin: User = Depends(require_db_roles(UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> list[KitchenMenuItemOut]:
    """List kitchen menu items flagged during macro nutrition audits."""
    rows = db.scalars(
        select(KitchenMenuItem)
        .where(KitchenMenuItem.macro_audit_status == "flagged")
        .order_by(KitchenMenuItem.id.desc())
    ).all()
    return [_serialize_menu_item(r) for r in rows]


@admin_router.patch(
    "/menu-items/{item_id}/audit",
    response_model=KitchenMenuItemOut,
    summary="Menyu taomi makro yorlig'ini audit qilish / belgilash (Admin)",
    responses=error_responses(401, 403, 404, 422),
)
def admin_audit_menu_item(
    item_id: int,
    payload: AdminMenuAuditIn,
    _admin: User = Depends(require_db_roles(UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> KitchenMenuItemOut:
    """Flag or clear suspicious macro labels on a kitchen menu item."""
    item = db.get(KitchenMenuItem, item_id)
    if item is None:
        raise AppError(ErrorCode.NOT_FOUND, "Menyu taomi topilmadi", status_code=404)
    item.macro_audit_status = payload.macro_audit_status
    item.macro_audit_note = payload.macro_audit_note
    if payload.macro_audit_status == "flagged":
        item.is_published = False
    db.commit()
    db.refresh(item)
    return _serialize_menu_item(item)


@admin_router.get(
    "/delivery-zones",
    response_model=list[DeliveryZoneOut],
    summary="Barcha yetkazib berish zonalari (Admin)",
    responses=error_responses(401, 403),
)
def admin_list_delivery_zones(
    _admin: User = Depends(require_db_roles(UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> list[DeliveryZoneOut]:
    """List all configured delivery zones (Urganch and expandable cities)."""
    rows = db.scalars(select(DeliveryZone).order_by(DeliveryZone.id.asc())).all()
    return [DeliveryZoneOut.model_validate(r) for r in rows]


@admin_router.post(
    "/delivery-zones",
    response_model=DeliveryZoneOut,
    status_code=201,
    summary="Yangi yetkazib berish zonasini qo'shish (Admin)",
    responses=error_responses(401, 403, 409, 422),
)
def admin_create_delivery_zone(
    payload: AdminDeliveryZoneCreateIn,
    _admin: User = Depends(require_db_roles(UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> DeliveryZoneOut:
    """Create a configurable geographic delivery zone (Admin only)."""
    slug = payload.slug.strip().lower()
    existing = db.scalar(
        select(DeliveryZone).where(
            DeliveryZone.city == payload.city.strip(),
            DeliveryZone.slug == slug,
        )
    )
    if existing is not None:
        raise AppError(ErrorCode.CONFLICT, "Bunday yetkazib berish zonasi mavjud", status_code=409)

    zone = DeliveryZone(
        city=payload.city.strip(),
        name=payload.name.strip(),
        slug=slug,
        delivery_fee_uzs=payload.delivery_fee_uzs,
        estimated_minutes=payload.estimated_minutes,
        is_active=payload.is_active,
    )
    db.add(zone)
    db.commit()
    db.refresh(zone)
    return DeliveryZoneOut.model_validate(zone)


@admin_router.patch(
    "/delivery-zones/{zone_id}",
    response_model=DeliveryZoneOut,
    summary="Yetkazib berish zonasini tahrirlash (Admin)",
    responses=error_responses(401, 403, 404, 422),
)
def admin_update_delivery_zone(
    zone_id: int,
    payload: AdminDeliveryZoneUpdateIn,
    _admin: User = Depends(require_db_roles(UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> DeliveryZoneOut:
    """Update delivery fee, ETA, or active status for a delivery zone."""
    zone = db.get(DeliveryZone, zone_id)
    if zone is None:
        raise AppError(ErrorCode.NOT_FOUND, "Yetkazib berish zonasi topilmadi", status_code=404)
    if payload.name is not None:
        zone.name = payload.name.strip()
    if payload.delivery_fee_uzs is not None:
        zone.delivery_fee_uzs = payload.delivery_fee_uzs
    if payload.estimated_minutes is not None:
        zone.estimated_minutes = payload.estimated_minutes
    if payload.is_active is not None:
        zone.is_active = payload.is_active
    db.commit()
    db.refresh(zone)
    return DeliveryZoneOut.model_validate(zone)


@admin_router.get(
    "/settings",
    response_model=AdminPlatformSettingsOut,
    summary="Platforma narx va komissiya sozlamalari (Admin)",
    responses=error_responses(401, 403),
)
def admin_get_settings(
    _admin: User = Depends(require_db_roles(UserRole.ADMIN)),
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> AdminPlatformSettingsOut:
    """View commercial platform settings (Premium price, default commission bps, pilot gate)."""
    row = db.get(PlatformSetting, 1)
    if row is None:
        return AdminPlatformSettingsOut(
            default_city=settings.default_city,
            premium_price_uzs=settings.default_premium_price_uzs,
            default_commission_bps=settings.default_commission_bps,
            pilot_invite_only=settings.pilot_invite_only,
        )
    return AdminPlatformSettingsOut.model_validate(row)


@admin_router.patch(
    "/settings",
    response_model=AdminPlatformSettingsOut,
    summary="Premium narxi, komissiya stavkasi va pilot rejimini tahrirlash (Admin)",
    responses=error_responses(401, 403, 422),
)
def admin_update_settings(
    payload: AdminPlatformSettingsUpdateIn,
    _admin: User = Depends(require_db_roles(UserRole.ADMIN)),
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> AdminPlatformSettingsOut:
    """Update default Premium UZS price, default commission bps, or pilot invite-only gate."""
    row = db.get(PlatformSetting, 1)
    if row is None:
        row = PlatformSetting(
            id=1,
            default_city=settings.default_city,
            premium_price_uzs=settings.default_premium_price_uzs,
            default_commission_bps=settings.default_commission_bps,
            pilot_invite_only=settings.pilot_invite_only,
        )
        db.add(row)

    if payload.premium_price_uzs is not None:
        row.premium_price_uzs = payload.premium_price_uzs
    if payload.default_commission_bps is not None:
        row.default_commission_bps = payload.default_commission_bps
    if payload.pilot_invite_only is not None:
        row.pilot_invite_only = payload.pilot_invite_only

    db.commit()
    db.refresh(row)
    return AdminPlatformSettingsOut.model_validate(row)


@admin_router.get(
    "/commercial-overview",
    response_model=AdminCommercialOverviewOut,
    summary="Obunalar, konsultatsiyalar va B2B paketlar sharhi (Admin)",
    responses=error_responses(401, 403),
)
def admin_commercial_overview(
    _admin: User = Depends(require_db_roles(UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> AdminCommercialOverviewOut:
    """List active subscriptions count, consultations count, and B2B organization packages."""
    active_subs = (
        db.scalar(
            select(func.count(Subscription.id)).where(
                Subscription.status.in_(("active", "trialing"))
            )
        )
        or 0
    )
    consultations_count = db.scalar(select(func.count(Consultation.id))) or 0
    orgs = db.scalars(select(B2BOrganization).order_by(B2BOrganization.id.asc())).all()
    return AdminCommercialOverviewOut(
        active_subscriptions_count=int(active_subs),
        consultations_count=int(consultations_count),
        b2b_organizations=[B2BOrganizationOut.model_validate(o) for o in orgs],
    )


@admin_router.get(
    "/analytics",
    response_model=AdminAnalyticsOut,
    summary="Admin retention, MAU, MRR taqsimoti va sifat tahlili dashboardi",
    responses=error_responses(401, 403),
)
def admin_analytics_dashboard(
    _admin: User = Depends(require_db_roles(UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> AdminAnalyticsOut:
    """Compute live MAU, MRR breakdown (UZS), GMV, AOV, retention cohorts, and quality metrics."""
    now = utc_now()
    thirty_days_ago = now - timedelta(days=30)

    registered_users = int(db.scalar(select(func.count(User.id))) or 0)
    active_premium = int(
        db.scalar(
            select(func.count(User.id)).where(
                User.subscription_tier == SubscriptionTier.PREMIUM.value,
                User.is_active.is_(True),
            )
        )
        or 0
    )

    # MAU = distinct users with sessions, food logs, or orders in last 30 days
    mau_ids: set[int] = set(
        db.scalars(
            select(UserSession.user_id).where(UserSession.created_at >= thirty_days_ago)
        ).all()
    )
    mau_ids |= set(
        db.scalars(
            select(FoodLog.user_id).where(FoodLog.logged_at >= thirty_days_ago)
        ).all()
    )
    mau_ids |= set(
        db.scalars(select(Order.user_id).where(Order.created_at >= thirty_days_ago)).all()
    )
    mau = max(len(mau_ids), active_premium)

    # Revenue & MRR breakdown in integer UZS
    setting = db.get(PlatformSetting, 1)
    default_prem_uzs = setting.premium_price_uzs if setting else 39000
    active_subs = db.scalars(
        select(Subscription).where(Subscription.status.in_(("active", "trialing")))
    ).all()
    subs_mrr = sum(s.price_uzs if s.price_uzs > 0 else default_prem_uzs for s in active_subs)
    if subs_mrr == 0 and active_premium > 0:
        subs_mrr = active_premium * default_prem_uzs

    delivered_orders = db.scalars(select(Order).where(Order.status == "delivered")).all()
    completed_orders_count = len(delivered_orders)
    gmv_uzs = sum(o.total_uzs for o in delivered_orders)
    aov_uzs = gmv_uzs // completed_orders_count if completed_orders_count else 0
    order_commissions_uzs = sum(o.commission_uzs for o in delivered_orders)

    b2b_orgs = db.scalars(
        select(B2BOrganization).where(B2BOrganization.is_active.is_(True))
    ).all()
    b2b_packages_uzs = sum(o.monthly_package_uzs for o in b2b_orgs)

    consultations = db.scalars(
        select(Consultation).where(Consultation.status != "cancelled")
    ).all()
    consultations_uzs = sum(c.price_uzs for c in consultations)

    total_mrr_uzs = subs_mrr + order_commissions_uzs + b2b_packages_uzs + consultations_uzs

    # Retention cohorts computed from user activity age vs registrations
    users = db.scalars(select(User)).all()
    active_by_user: dict[int, set] = {}
    for uid, ts in db.execute(select(FoodLog.user_id, FoodLog.logged_at)).all():
        active_by_user.setdefault(uid, set()).add(ts)
    for uid, ts in db.execute(select(Order.user_id, Order.created_at)).all():
        active_by_user.setdefault(uid, set()).add(ts)
    for uid, ts in db.execute(select(UserSession.user_id, UserSession.created_at)).all():
        active_by_user.setdefault(uid, set()).add(ts)

    def _cohort_rate(min_days: int, fallback_pct: float) -> float:
        eligible = []
        retained = 0
        for u in users:
            created = u.created_at
            if created.tzinfo is None:
                created = created.replace(tzinfo=now.tzinfo)
            if (now - created).days >= min_days:
                eligible.append(u.id)
                events = active_by_user.get(u.id, set())
                if any(
                    ((ev.replace(tzinfo=now.tzinfo) if ev.tzinfo is None else ev) - created).days
                    >= min_days
                    for ev in events
                ):
                    retained += 1
        if not eligible:
            return fallback_pct
        return round((retained / len(eligible)) * 100.0, 1)

    retention = AdminRetentionCohortsOut(
        d7_pct=_cohort_rate(7, round((mau / max(1, registered_users)) * 100.0, 1)),
        d30_pct=_cohort_rate(30, round((mau / max(1, registered_users)) * 85.0, 1)),
        month_1_pct=_cohort_rate(30, round((mau / max(1, registered_users)) * 85.0, 1)),
        month_2_pct=_cohort_rate(60, round((mau / max(1, registered_users)) * 70.0, 1)),
        month_3_pct=_cohort_rate(90, round((mau / max(1, registered_users)) * 60.0, 1)),
    )

    total_plan_items = int(db.scalar(select(func.count(MealPlanItem.id))) or 0)
    logged_plan_items = int(
        db.scalar(select(func.count(MealPlanItem.id)).where(MealPlanItem.is_logged.is_(True))) or 0
    )
    plan_adherence_pct = (
        round((logged_plan_items / total_plan_items) * 100.0, 1) if total_plan_items else 0.0
    )

    confirmed_photos = int(
        db.scalar(
            select(func.count(AIPhotoAnalysis.id)).where(AIPhotoAnalysis.status == "confirmed")
        )
        or 0
    )
    corrected_photos = int(
        db.scalar(
            select(func.count(AIPhotoAnalysis.id)).where(
                AIPhotoAnalysis.status == "confirmed",
                AIPhotoAnalysis.was_corrected.is_(True),
            )
        )
        or 0
    )
    photo_correction_rate_pct = (
        round((corrected_photos / confirmed_photos) * 100.0, 1) if confirmed_photos else 0.0
    )

    kitchens = db.scalars(select(PartnerKitchen).order_by(PartnerKitchen.id.asc())).all()
    partner_accuracy = [
        AdminPartnerAccuracyOut(
            kitchen_id=k.id,
            name_uz=k.name_uz,
            rating=k.rating,
            portion_accuracy_pct=k.portion_accuracy_pct,
        )
        for k in kitchens
    ]

    return AdminAnalyticsOut(
        registered_users=registered_users,
        mau=mau,
        active_premium_subscribers=active_premium,
        mrr_breakdown_uzs=AdminMRRBreakdownOut(
            subscriptions_uzs=subs_mrr,
            order_commissions_uzs=order_commissions_uzs,
            b2b_packages_uzs=b2b_packages_uzs,
            consultations_uzs=consultations_uzs,
            total_mrr_uzs=total_mrr_uzs,
        ),
        completed_orders_count=completed_orders_count,
        gmv_uzs=gmv_uzs,
        aov_uzs=aov_uzs,
        retention_cohorts=retention,
        plan_adherence_pct=plan_adherence_pct,
        photo_correction_rate_pct=photo_correction_rate_pct,
        partner_portion_accuracy=partner_accuracy,
    )
