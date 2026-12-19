import csv
from datetime import date, timedelta
import io

from fastapi import APIRouter, Depends, Query, Response
from sqlalchemy import func, select
from sqlalchemy.orm import Session, selectinload

from app.api.deps import get_current_user, require_db_roles
from app.core.config import Settings, get_settings
from app.core.errors import AppError, ErrorCode, error_responses
from app.core.security import UserRole
from app.core.uzbek import normalize_uzbek_phone
from app.db.base import utc_now
from app.db.models.auth import User
from app.db.models.log import FoodLog
from app.db.models.marketplace import KitchenMenuItem, Order, PartnerKitchen
from app.db.models.platform import DeliveryZone
from app.db.models.portals import B2BMember, B2BOrganization, BulkOrderSchedule, ClientConsent
from app.db.models.profile import UserProfile, WeightLog
from app.db.session import get_db
from app.schemas.marketplace import OrderOut
from app.schemas.portals import (
    B2BClientAdherenceOut,
    B2BMemberCreateIn,
    B2BMemberOut,
    B2BMemberUpdateIn,
    B2BOrganizationOut,
    B2BOrganizationUpdateIn,
    BulkOrderCreateIn,
    BulkOrderScheduleOut,
    ClientConsentOut,
    ConsentGrantIn,
)
from app.services.order_service import create_order_with_snapshot, serialize_order

b2b_router = APIRouter(prefix="/api/v1/b2b", tags=["B2B Corporate & Fitness"])


def _resolve_org(db: Session, actor: User, org_id: int | None = None) -> B2BOrganization:
    if UserRole(actor.role) == UserRole.ADMIN and org_id is not None:
        org = db.get(B2BOrganization, org_id)
    elif UserRole(actor.role) == UserRole.ADMIN:
        org = db.scalar(select(B2BOrganization).order_by(B2BOrganization.id.asc()).limit(1))
    else:
        org = db.scalar(
            select(B2BOrganization).where(B2BOrganization.owner_user_id == actor.id)
        )
    if org is None:
        raise AppError(ErrorCode.NOT_FOUND, "B2B tashkilot profili topilmadi", status_code=404)
    return org


def _serialize_org(db: Session, org: B2BOrganization) -> B2BOrganizationOut:
    used_seats = (
        db.scalar(
            select(func.count(B2BMember.id)).where(
                B2BMember.organization_id == org.id,
                B2BMember.is_active.is_(True),
            )
        )
        or 0
    )
    out = B2BOrganizationOut.model_validate(org)
    out.used_seats = int(used_seats)
    return out


@b2b_router.get(
    "/organization",
    response_model=B2BOrganizationOut,
    summary="B2B tashkilot profili va faol paket o'rinlari",
    responses=error_responses(401, 403, 404),
)
def get_b2b_organization(
    org_id: int | None = Query(default=None),
    actor: User = Depends(require_db_roles(UserRole.B2B, UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> B2BOrganizationOut:
    """View B2B corporate/fitness organization details and seat utilization."""
    org = _resolve_org(db, actor, org_id)
    return _serialize_org(db, org)


@b2b_router.put(
    "/organization",
    response_model=B2BOrganizationOut,
    summary="B2B tashkilot ma'lumotlarini tahrirlash",
    responses=error_responses(401, 403, 404, 422),
)
def update_b2b_organization(
    payload: B2BOrganizationUpdateIn,
    org_id: int | None = Query(default=None),
    actor: User = Depends(require_db_roles(UserRole.B2B, UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> B2BOrganizationOut:
    """Update B2B organization metadata and Urganch delivery address."""
    org = _resolve_org(db, actor, org_id)
    if payload.delivery_zone_id is not None:
        zone = db.get(DeliveryZone, payload.delivery_zone_id)
        if zone is None or not zone.is_active:
            raise AppError(ErrorCode.NOT_FOUND, "Yetkazib berish zonasi topilmadi", status_code=404)
        org.delivery_zone_id = zone.id

    if payload.name_uz is not None:
        org.name_uz = payload.name_uz.strip()
    if payload.org_type is not None:
        org.org_type = payload.org_type
    if payload.delivery_address_uz is not None:
        org.delivery_address_uz = payload.delivery_address_uz.strip()

    db.commit()
    db.refresh(org)
    return _serialize_org(db, org)


@b2b_router.get(
    "/members",
    response_model=list[B2BMemberOut],
    summary="Xodimlar / fitnes klub a'zolari ro'yxati",
    responses=error_responses(401, 403, 404),
)
def list_b2b_members(
    org_id: int | None = Query(default=None),
    actor: User = Depends(require_db_roles(UserRole.B2B, UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> list[B2BMemberOut]:
    """List B2B roster members with daily budgets and calorie targets."""
    org = _resolve_org(db, actor, org_id)
    rows = db.scalars(
        select(B2BMember)
        .where(B2BMember.organization_id == org.id)
        .order_by(B2BMember.id.asc())
    ).all()
    return [B2BMemberOut.model_validate(r) for r in rows]


@b2b_router.post(
    "/members",
    response_model=B2BMemberOut,
    status_code=201,
    summary="Xodim yoki fitnes klub a'zosini qo'shish (paket o'rni tekshiruvi bilan)",
    responses=error_responses(401, 403, 404, 409, 422),
)
def add_b2b_member(
    payload: B2BMemberCreateIn,
    org_id: int | None = Query(default=None),
    actor: User = Depends(require_db_roles(UserRole.B2B, UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> B2BMemberOut:
    """Add an employee or fitness club member within the organization's active seats_limit."""
    org = _resolve_org(db, actor, org_id)
    active_count = (
        db.scalar(
            select(func.count(B2BMember.id)).where(
                B2BMember.organization_id == org.id,
                B2BMember.is_active.is_(True),
            )
        )
        or 0
    )
    if active_count >= org.seats_limit:
        raise AppError(
            ErrorCode.CONFLICT,
            "B2B paketdagi barcha o'rinlar band (seats_limit to'lgan)",
            status_code=409,
        )

    phone = normalize_uzbek_phone(payload.phone_e164) if payload.phone_e164 else None
    member = B2BMember(
        organization_id=org.id,
        linked_user_id=payload.linked_user_id,
        full_name=payload.full_name.strip(),
        phone_e164=phone,
        email=payload.email.strip().lower() if payload.email else None,
        daily_budget_uzs=payload.daily_budget_uzs,
        target_kcal=payload.target_kcal,
    )
    db.add(member)
    db.commit()
    db.refresh(member)
    return B2BMemberOut.model_validate(member)


@b2b_router.patch(
    "/members/{member_id}",
    response_model=B2BMemberOut,
    summary="Xodim / a'zo budjeti yoki kaloriya maqsadini yangilash",
    responses=error_responses(401, 403, 404, 422),
)
def update_b2b_member(
    member_id: int,
    payload: B2BMemberUpdateIn,
    org_id: int | None = Query(default=None),
    actor: User = Depends(require_db_roles(UserRole.B2B, UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> B2BMemberOut:
    """Update a B2B roster member's budget, kcal target, or active flag."""
    org = _resolve_org(db, actor, org_id)
    member = db.scalar(
        select(B2BMember).where(
            B2BMember.id == member_id, B2BMember.organization_id == org.id
        )
    )
    if member is None:
        raise AppError(ErrorCode.NOT_FOUND, "Tashkilot a'zosi topilmadi", status_code=404)

    if payload.daily_budget_uzs is not None:
        member.daily_budget_uzs = payload.daily_budget_uzs
    if payload.target_kcal is not None:
        member.target_kcal = payload.target_kcal
    if payload.is_active is not None:
        member.is_active = payload.is_active

    db.commit()
    db.refresh(member)
    return B2BMemberOut.model_validate(member)


@b2b_router.delete(
    "/members/{member_id}",
    status_code=204,
    summary="Xodim / a'zoni ro'yxatdan chiqarish",
    responses=error_responses(401, 403, 404),
)
def remove_b2b_member(
    member_id: int,
    org_id: int | None = Query(default=None),
    actor: User = Depends(require_db_roles(UserRole.B2B, UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> Response:
    """Remove a member from the B2B organization roster."""
    org = _resolve_org(db, actor, org_id)
    member = db.scalar(
        select(B2BMember).where(
            B2BMember.id == member_id, B2BMember.organization_id == org.id
        )
    )
    if member is None:
        raise AppError(ErrorCode.NOT_FOUND, "Tashkilot a'zosi topilmadi", status_code=404)
    db.delete(member)
    db.commit()
    return Response(status_code=204)


@b2b_router.post(
    "/bulk-orders",
    response_model=OrderOut,
    status_code=201,
    summary="Korporativ ommaviy va takroriy jadval asosidagi buyurtma berish",
    responses=error_responses(401, 403, 404, 409, 422),
)
def place_b2b_bulk_order(
    payload: BulkOrderCreateIn,
    org_id: int | None = Query(default=None),
    actor: User = Depends(require_db_roles(UserRole.B2B, UserRole.ADMIN)),
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> OrderOut:
    """Place a corporate bulk order (headcount x menu items) and persist its schedule."""
    org = _resolve_org(db, actor, org_id)
    kitchen = db.get(PartnerKitchen, payload.kitchen_id)
    if kitchen is None or not kitchen.is_active or kitchen.approval_status != "approved":
        raise AppError(ErrorCode.NOT_FOUND, "Hamkor oshxona topilmadi", status_code=404)
    zone = db.get(DeliveryZone, payload.delivery_zone_id)
    if zone is None or not zone.is_active:
        raise AppError(ErrorCode.NOT_FOUND, "Yetkazib berish zonasi topilmadi", status_code=404)

    menu_items = db.scalars(
        select(KitchenMenuItem).where(KitchenMenuItem.id.in_(payload.menu_item_ids))
    ).all()
    by_id = {m.id: m for m in menu_items}
    line_specs: list[tuple[KitchenMenuItem, int]] = []
    for mid in payload.menu_item_ids:
        mi = by_id.get(mid)
        if mi is None:
            raise AppError(ErrorCode.NOT_FOUND, f"Menyu taomi topilmadi (id={mid})", status_code=404)
        line_specs.append((mi, payload.headcount))

    order, _ = create_order_with_snapshot(
        db,
        user_id=org.owner_user_id,
        kitchen=kitchen,
        zone=zone,
        delivery_address_uz=payload.delivery_address_uz,
        delivery_slot=payload.delivery_slot,
        meal_slot="tushlik" if payload.delivery_slot == "lunch" else "kechki_ovqat",
        payment_method=payload.payment_method,
        notes=payload.notes or f"B2B ommaviy buyurtma ({org.name_uz}, {payload.headcount} kishi)",
        line_specs=line_specs,
        settings=settings,
        is_bundle=True,
        bundle_days=1,
    )

    schedule = BulkOrderSchedule(
        organization_id=org.id,
        kitchen_id=kitchen.id,
        delivery_zone_id=zone.id,
        delivery_address_uz=payload.delivery_address_uz,
        delivery_slot=payload.delivery_slot,
        schedule_frequency=payload.schedule_frequency,
        headcount=payload.headcount,
        menu_item_ids=payload.menu_item_ids,
        per_order_total_uzs=order.total_uzs,
        status="active" if payload.schedule_frequency != "once" else "completed",
        last_order_id=order.id,
    )
    db.add(schedule)
    db.commit()
    return serialize_order(db, order)


@b2b_router.get(
    "/bulk-orders",
    response_model=list[BulkOrderScheduleOut],
    summary="Korporativ ommaviy buyurtma jadvallari",
    responses=error_responses(401, 403, 404),
)
def list_b2b_bulk_schedules(
    org_id: int | None = Query(default=None),
    actor: User = Depends(require_db_roles(UserRole.B2B, UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> list[BulkOrderScheduleOut]:
    """List recurring/bulk corporate lunch schedules."""
    org = _resolve_org(db, actor, org_id)
    rows = db.scalars(
        select(BulkOrderSchedule)
        .where(BulkOrderSchedule.organization_id == org.id)
        .order_by(BulkOrderSchedule.id.desc())
    ).all()
    return [BulkOrderScheduleOut.model_validate(r) for r in rows]


@b2b_router.get(
    "/orders",
    response_model=list[OrderOut],
    summary="Tashkilot buyurtmalar tarixi",
    responses=error_responses(401, 403, 404),
)
def list_b2b_orders(
    org_id: int | None = Query(default=None),
    actor: User = Depends(require_db_roles(UserRole.B2B, UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> list[OrderOut]:
    """List orders placed by this B2B organization."""
    org = _resolve_org(db, actor, org_id)
    rows = db.scalars(
        select(Order)
        .options(selectinload(Order.items))
        .where(Order.user_id == org.owner_user_id)
        .order_by(Order.id.desc())
    ).all()
    return [serialize_order(db, o) for o in rows]


@b2b_router.get(
    "/invoices/export",
    summary="Oylik B2B CSV hisob-faktura jamlanmasini yuklab olish",
    responses=error_responses(401, 403, 404),
)
def export_b2b_invoice_csv(
    org_id: int | None = Query(default=None),
    actor: User = Depends(require_db_roles(UserRole.B2B, UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> Response:
    """Export corporate order invoice summary as CSV in integer UZS."""
    org = _resolve_org(db, actor, org_id)
    orders = db.scalars(
        select(Order).where(Order.user_id == org.owner_user_id).order_by(Order.id.desc())
    ).all()

    buf = io.StringIO()
    writer = csv.writer(buf)
    writer.writerow(
        [
            "organization",
            "order_number",
            "created_at",
            "status",
            "subtotal_uzs",
            "delivery_fee_uzs",
            "total_uzs",
        ]
    )
    for o in orders:
        writer.writerow(
            [
                org.name_uz,
                o.order_number,
                o.created_at.isoformat(),
                o.status,
                o.subtotal_uzs,
                o.delivery_fee_uzs,
                o.total_uzs,
            ]
        )
    return Response(
        content=buf.getvalue(),
        media_type="text/csv; charset=utf-8",
        headers={"Content-Disposition": "attachment; filename=b2b_invoice_summary.csv"},
    )


@b2b_router.post(
    "/organizations/{org_id}/consent",
    response_model=ClientConsentOut,
    status_code=201,
    summary="Fitnes klub / B2B tashkilotga mijoz roziligini berish (B2C)",
    responses=error_responses(401, 404),
)
def grant_b2b_client_consent(
    org_id: int,
    payload: ConsentGrantIn,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> ClientConsentOut:
    """Allow a B2C client to grant explicit revocable consent to a B2B fitness club."""
    org = db.get(B2BOrganization, org_id)
    if org is None or not org.is_active:
        raise AppError(ErrorCode.NOT_FOUND, "Tashkilot topilmadi", status_code=404)

    consent = db.scalar(
        select(ClientConsent).where(
            ClientConsent.client_user_id == user.id,
            ClientConsent.grantee_type == "b2b_org",
            ClientConsent.grantee_id == org.id,
        )
    )
    now = utc_now()
    if consent is None:
        consent = ClientConsent(
            client_user_id=user.id,
            grantee_type="b2b_org",
            grantee_id=org.id,
            share_biometrics=payload.share_biometrics,
            share_food_logs=payload.share_food_logs,
            share_weight_logs=payload.share_weight_logs,
            is_active=True,
            granted_at=now,
        )
        db.add(consent)
    else:
        consent.is_active = True
        consent.granted_at = now
        consent.revoked_at = None

    db.commit()
    db.refresh(consent)
    return ClientConsentOut.model_validate(consent)


@b2b_router.delete(
    "/organizations/{org_id}/consent",
    status_code=204,
    summary="Fitnes klubga berilgan rozilikni bekor qilish (B2C)",
    responses=error_responses(401, 404),
)
def revoke_b2b_client_consent(
    org_id: int,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> Response:
    """Revoke B2C data-sharing consent granted to a B2B fitness club."""
    consent = db.scalar(
        select(ClientConsent).where(
            ClientConsent.client_user_id == user.id,
            ClientConsent.grantee_type == "b2b_org",
            ClientConsent.grantee_id == org_id,
            ClientConsent.is_active.is_(True),
        )
    )
    if consent is None:
        raise AppError(ErrorCode.NOT_FOUND, "Faol rozilik topilmadi", status_code=404)
    consent.is_active = False
    consent.revoked_at = utc_now()
    db.commit()
    return Response(status_code=204)


@b2b_router.get(
    "/clients/{client_user_id}/adherence",
    response_model=B2BClientAdherenceOut,
    summary="Rozilik bergan fitnes klub mijozining rejaga amal qilish ko'rsatkichi",
    responses=error_responses(401, 403, 404),
)
def get_b2b_client_adherence(
    client_user_id: int,
    org_id: int | None = Query(default=None),
    actor: User = Depends(require_db_roles(UserRole.B2B, UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> B2BClientAdherenceOut:
    """View a club member's adherence; strictly blocked (403) without active consent."""
    org = _resolve_org(db, actor, org_id)
    consent = db.scalar(
        select(ClientConsent).where(
            ClientConsent.client_user_id == client_user_id,
            ClientConsent.grantee_type == "b2b_org",
            ClientConsent.grantee_id == org.id,
            ClientConsent.is_active.is_(True),
        )
    )
    if consent is None:
        raise AppError(
            ErrorCode.FORBIDDEN_ROLE,
            "A'zo ma'lumotlarini ko'rish uchun uning faol roziligi talab qilinadi",
            status_code=403,
        )

    client_user = db.get(User, client_user_id)
    if client_user is None:
        raise AppError(ErrorCode.NOT_FOUND, "Foydalanuvchi topilmadi", status_code=404)

    profile = db.scalar(select(UserProfile).where(UserProfile.user_id == client_user_id))
    target_kcal = (
        (profile.manual_target_kcal or profile.calculated_target_kcal) if profile else 2000
    )

    week_start = date.today() - timedelta(days=6)
    logs = db.scalars(
        select(FoodLog).where(
            FoodLog.user_id == client_user_id, FoodLog.logged_date >= week_start
        )
    ).all()
    by_day: dict[date, int] = {}
    for l in logs:
        by_day[l.logged_date] = by_day.get(l.logged_date, 0) + l.kcal
    on_target = sum(1 for k in by_day.values() if target_kcal * 0.9 <= k <= target_kcal * 1.1)
    avg_kcal = round(sum(by_day.values()) / max(1, len(by_day))) if by_day else 0

    latest_weight = db.scalar(
        select(WeightLog)
        .where(WeightLog.user_id == client_user_id)
        .order_by(WeightLog.logged_date.desc(), WeightLog.id.desc())
        .limit(1)
    )

    return B2BClientAdherenceOut(
        client_user_id=client_user.id,
        full_name=client_user.full_name,
        adherence_7d_pct=round((on_target / 7.0) * 100.0, 1),
        avg_kcal_7d=avg_kcal,
        target_kcal=target_kcal,
        latest_weight_kg=latest_weight.weight_kg if latest_weight else None,
    )
