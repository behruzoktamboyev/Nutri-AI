from datetime import date, datetime, timezone

from fastapi import APIRouter, Depends, Query, Response
from sqlalchemy import select
from sqlalchemy.orm import Session, selectinload

from app.api.deps import require_db_roles
from app.api.routes.marketplace import _serialize_menu_item, _validate_portion_standard
from app.core.errors import AppError, ErrorCode, error_responses
from app.core.money import ensure_int_uzs
from app.core.security import UserRole
from app.db.base import utc_now
from app.db.models.auth import User
from app.db.models.dish import Dish
from app.db.models.marketplace import KitchenMenuItem, Order, PartnerKitchen
from app.db.models.platform import DeliveryZone
from app.db.models.profile import UserProfile
from app.db.session import get_db
from app.schemas.marketplace import (
    KitchenMenuItemOut,
    MenuItemCreateIn,
    OrderOut,
    OrderStatusUpdateIn,
)
from app.schemas.portals import (
    CloneDishToMenuIn,
    KitchenLedgerOrderOut,
    KitchenMenuItemUpdateIn,
    KitchenPayoutLedgerOut,
    KitchenPortalProfileOut,
    KitchenProfileUpdateIn,
    PackingLabelItemOut,
    PackingLabelOut,
)
from app.services.order_service import apply_order_status_transition, serialize_order

kitchen_router = APIRouter(prefix="/api/v1/kitchen", tags=["Kitchen Portal"])


def _resolve_kitchen(db: Session, actor: User, kitchen_id: int | None = None) -> PartnerKitchen:
    if UserRole(actor.role) == UserRole.ADMIN and kitchen_id is not None:
        kitchen = db.get(PartnerKitchen, kitchen_id)
    elif UserRole(actor.role) == UserRole.ADMIN:
        kitchen = db.scalar(select(PartnerKitchen).order_by(PartnerKitchen.id.asc()).limit(1))
    else:
        kitchen = db.scalar(
            select(PartnerKitchen).where(PartnerKitchen.owner_user_id == actor.id)
        )
    if kitchen is None:
        raise AppError(ErrorCode.NOT_FOUND, "Hamkor oshxona profili topilmadi", status_code=404)
    return kitchen


@kitchen_router.get(
    "/profile",
    response_model=KitchenPortalProfileOut,
    summary="Hamkor oshxona profilini ko'rish",
    responses=error_responses(401, 403, 404),
)
def get_kitchen_profile(
    kitchen_id: int | None = Query(default=None),
    actor: User = Depends(require_db_roles(UserRole.KITCHEN, UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> KitchenPortalProfileOut:
    """View own partner kitchen profile, zones, approval status, and commission rate."""
    kitchen = _resolve_kitchen(db, actor, kitchen_id)
    return KitchenPortalProfileOut.model_validate(kitchen)


@kitchen_router.put(
    "/profile",
    response_model=KitchenPortalProfileOut,
    summary="Hamkor oshxona profili va Urganch zonalarini tahrirlash",
    responses=error_responses(401, 403, 404, 422),
)
def update_kitchen_profile(
    payload: KitchenProfileUpdateIn,
    kitchen_id: int | None = Query(default=None),
    actor: User = Depends(require_db_roles(UserRole.KITCHEN, UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> KitchenPortalProfileOut:
    """Update kitchen description, address, served Urganch delivery zones, hours, and prep time."""
    kitchen = _resolve_kitchen(db, actor, kitchen_id)
    if payload.served_zone_ids is not None:
        valid_zones = set(
            db.scalars(
                select(DeliveryZone.id).where(DeliveryZone.id.in_(payload.served_zone_ids))
            ).all()
        )
        if len(valid_zones) != len(set(payload.served_zone_ids)):
            raise AppError(
                ErrorCode.VALIDATION_ERROR,
                "Tanlangan yetkazib berish zonalaridan biri topilmadi",
                status_code=422,
            )
        kitchen.served_zone_ids = list(dict.fromkeys(payload.served_zone_ids))

    if payload.name_uz is not None:
        kitchen.name_uz = payload.name_uz.strip()
    if payload.description_uz is not None:
        kitchen.description_uz = payload.description_uz
    if payload.address_uz is not None:
        kitchen.address_uz = payload.address_uz.strip()
    if payload.working_hours is not None:
        kitchen.working_hours = payload.working_hours
    if payload.avg_prep_minutes is not None:
        kitchen.avg_prep_minutes = payload.avg_prep_minutes

    db.commit()
    db.refresh(kitchen)
    return KitchenPortalProfileOut.model_validate(kitchen)


@kitchen_router.get(
    "/menu-items",
    response_model=list[KitchenMenuItemOut],
    summary="Oshxona menyusidagi barcha taomlar (chop etilgan va qoralama)",
    responses=error_responses(401, 403, 404),
)
def list_kitchen_menu(
    kitchen_id: int | None = Query(default=None),
    actor: User = Depends(require_db_roles(UserRole.KITCHEN, UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> list[KitchenMenuItemOut]:
    """List non-archived menu items belonging to this partner kitchen."""
    kitchen = _resolve_kitchen(db, actor, kitchen_id)
    items = db.scalars(
        select(KitchenMenuItem)
        .where(
            KitchenMenuItem.kitchen_id == kitchen.id,
            KitchenMenuItem.is_archived.is_(False),
        )
        .order_by(KitchenMenuItem.id.asc())
    ).all()
    return [_serialize_menu_item(i, kitchen.name_uz) for i in items]


@kitchen_router.post(
    "/menu-items",
    response_model=KitchenMenuItemOut,
    status_code=201,
    summary="Standartlashtirilgan menyu taomi qo'shish (qattiq porsiya nazorati)",
    responses=error_responses(401, 403, 404, 422),
)
def create_menu_item_portal(
    payload: MenuItemCreateIn,
    kitchen_id: int | None = Query(default=None),
    actor: User = Depends(require_db_roles(UserRole.KITCHEN, UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> KitchenMenuItemOut:
    """Create standardized menu item; blocks publishing without mandatory weight/macros/price/stock."""
    kitchen = _resolve_kitchen(db, actor, kitchen_id)
    _validate_portion_standard(payload)

    item = KitchenMenuItem(
        kitchen_id=kitchen.id,
        dish_id=payload.dish_id,
        title_uz=payload.title_uz.strip(),
        description_uz=payload.description_uz,
        category=payload.category,
        meal_slot=payload.meal_slot,
        dietary_tags=payload.dietary_tags,
        ingredients_uz=payload.ingredients_uz,
        allergens=payload.allergens,
        image_url=payload.image_url,
        weight_g=payload.weight_g or 0,
        kcal=payload.kcal or 0,
        protein_g=payload.protein_g or 0.0,
        fat_g=payload.fat_g or 0.0,
        carbs_g=payload.carbs_g or 0.0,
        price_uzs=ensure_int_uzs(payload.price_uzs or 0, "price_uzs"),
        daily_stock_qty=payload.daily_stock_qty or 0,
        is_published=payload.is_published,
    )
    db.add(item)
    db.commit()
    db.refresh(item)
    return _serialize_menu_item(item, kitchen.name_uz)


@kitchen_router.post(
    "/menu-items/from-dish/{dish_id}",
    response_model=KitchenMenuItemOut,
    status_code=201,
    summary="O'zbek taomlari bazasidan ozuqaviy shablonni nusxalab menyu yaratish",
    responses=error_responses(401, 403, 404, 422),
)
def clone_dish_template_to_menu(
    dish_id: int,
    payload: CloneDishToMenuIn,
    kitchen_id: int | None = Query(default=None),
    actor: User = Depends(require_db_roles(UserRole.KITCHEN, UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> KitchenMenuItemOut:
    """Clone nutrition & ingredients from canonical Uzbek dishes catalog scaled to weight_g."""
    kitchen = _resolve_kitchen(db, actor, kitchen_id)
    dish = db.scalar(
        select(Dish)
        .options(selectinload(Dish.ingredients))
        .where(Dish.id == dish_id, Dish.is_archived.is_(False))
    )
    if dish is None:
        raise AppError(ErrorCode.NOT_FOUND, "Asosiy taom bazadan topilmadi", status_code=404)

    factor = payload.weight_g / 100.0
    ingredients_uz = [i.ingredient_name_uz for i in dish.ingredients] or [dish.name_uz]
    item = KitchenMenuItem(
        kitchen_id=kitchen.id,
        dish_id=dish.id,
        title_uz=(payload.title_uz or f"{dish.name_uz} ({payload.weight_g}g)").strip(),
        description_uz=dish.description_uz,
        category=dish.category,
        meal_slot=payload.meal_slot,
        dietary_tags=["halol", "balanced"],
        ingredients_uz=ingredients_uz,
        allergens=dish.allergens,
        weight_g=payload.weight_g,
        kcal=max(1, round(dish.kcal_per_100g * factor)),
        protein_g=round(dish.protein_g_per_100g * factor, 1),
        fat_g=round(dish.fat_g_per_100g * factor, 1),
        carbs_g=round(dish.carbs_g_per_100g * factor, 1),
        price_uzs=ensure_int_uzs(payload.price_uzs, "price_uzs"),
        daily_stock_qty=payload.daily_stock_qty,
        is_published=payload.is_published,
    )
    db.add(item)
    db.commit()
    db.refresh(item)
    return _serialize_menu_item(item, kitchen.name_uz)


@kitchen_router.patch(
    "/menu-items/{item_id}",
    response_model=KitchenMenuItemOut,
    summary="Oshxona menyu taomini tahrirlash (nashrda porsiya standarti tekshiriladi)",
    responses=error_responses(401, 403, 404, 422),
)
def update_menu_item_portal(
    item_id: int,
    payload: KitchenMenuItemUpdateIn,
    kitchen_id: int | None = Query(default=None),
    actor: User = Depends(require_db_roles(UserRole.KITCHEN, UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> KitchenMenuItemOut:
    """Update a menu item, enforcing strict portion-standard fields before publishing."""
    kitchen = _resolve_kitchen(db, actor, kitchen_id)
    item = db.scalar(
        select(KitchenMenuItem).where(
            KitchenMenuItem.id == item_id,
            KitchenMenuItem.kitchen_id == kitchen.id,
            KitchenMenuItem.is_archived.is_(False),
        )
    )
    if item is None:
        raise AppError(ErrorCode.NOT_FOUND, "Menyu taomi topilmadi", status_code=404)

    merged = MenuItemCreateIn(
        dish_id=item.dish_id,
        title_uz=payload.title_uz if payload.title_uz is not None else item.title_uz,
        description_uz=(
            payload.description_uz if payload.description_uz is not None else item.description_uz
        ),
        category=item.category,
        meal_slot=item.meal_slot,  # type: ignore[arg-type]
        dietary_tags=item.dietary_tags,
        ingredients_uz=(
            payload.ingredients_uz if payload.ingredients_uz is not None else item.ingredients_uz
        ),
        allergens=payload.allergens if payload.allergens is not None else item.allergens,
        weight_g=payload.weight_g if payload.weight_g is not None else item.weight_g,
        kcal=payload.kcal if payload.kcal is not None else item.kcal,
        protein_g=payload.protein_g if payload.protein_g is not None else item.protein_g,
        fat_g=payload.fat_g if payload.fat_g is not None else item.fat_g,
        carbs_g=payload.carbs_g if payload.carbs_g is not None else item.carbs_g,
        price_uzs=payload.price_uzs if payload.price_uzs is not None else item.price_uzs,
        daily_stock_qty=(
            payload.daily_stock_qty
            if payload.daily_stock_qty is not None
            else item.daily_stock_qty
        ),
        is_published=payload.is_published if payload.is_published is not None else item.is_published,
    )
    _validate_portion_standard(merged)

    item.title_uz = merged.title_uz
    item.description_uz = merged.description_uz
    item.ingredients_uz = merged.ingredients_uz
    item.allergens = merged.allergens
    item.weight_g = merged.weight_g or 0
    item.kcal = merged.kcal or 0
    item.protein_g = merged.protein_g or 0.0
    item.fat_g = merged.fat_g or 0.0
    item.carbs_g = merged.carbs_g or 0.0
    item.price_uzs = ensure_int_uzs(merged.price_uzs or 0, "price_uzs")
    item.daily_stock_qty = merged.daily_stock_qty or 0
    item.is_published = merged.is_published

    db.commit()
    db.refresh(item)
    return _serialize_menu_item(item, kitchen.name_uz)


@kitchen_router.delete(
    "/menu-items/{item_id}",
    status_code=204,
    summary="Menyu taomini arxivlash",
    responses=error_responses(401, 403, 404),
)
def archive_menu_item_portal(
    item_id: int,
    kitchen_id: int | None = Query(default=None),
    actor: User = Depends(require_db_roles(UserRole.KITCHEN, UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> Response:
    """Soft-archive a kitchen menu item without mutating historical orders."""
    kitchen = _resolve_kitchen(db, actor, kitchen_id)
    item = db.scalar(
        select(KitchenMenuItem).where(
            KitchenMenuItem.id == item_id,
            KitchenMenuItem.kitchen_id == kitchen.id,
            KitchenMenuItem.is_archived.is_(False),
        )
    )
    if item is None:
        raise AppError(ErrorCode.NOT_FOUND, "Menyu taomi topilmadi", status_code=404)
    item.is_archived = True
    item.is_published = False
    db.commit()
    return Response(status_code=204)


@kitchen_router.get(
    "/orders",
    response_model=list[OrderOut],
    summary="Oshxonaga tushgan buyurtmalar navbati",
    responses=error_responses(401, 403, 404),
)
def list_kitchen_order_queue(
    status: str | None = Query(default=None),
    kitchen_id: int | None = Query(default=None),
    actor: User = Depends(require_db_roles(UserRole.KITCHEN, UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> list[OrderOut]:
    """List incoming and active orders for this partner kitchen."""
    kitchen = _resolve_kitchen(db, actor, kitchen_id)
    stmt = (
        select(Order)
        .options(selectinload(Order.items))
        .where(Order.kitchen_id == kitchen.id)
    )
    if status:
        stmt = stmt.where(Order.status == status)
    orders = db.scalars(stmt.order_by(Order.id.desc())).all()
    return [serialize_order(db, o) for o in orders]


@kitchen_router.patch(
    "/orders/{order_id}/status",
    response_model=OrderOut,
    summary="Oshxona tomonidan buyurtmani qabul/rad etish va bosqichma-bosqich yangilash",
    responses=error_responses(401, 403, 404, 409),
)
def update_kitchen_order_status(
    order_id: int,
    payload: OrderStatusUpdateIn,
    kitchen_id: int | None = Query(default=None),
    actor: User = Depends(require_db_roles(UserRole.KITCHEN, UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> OrderOut:
    """Accept, reject, or advance a kitchen order through delivery."""
    kitchen = _resolve_kitchen(db, actor, kitchen_id)
    order = db.scalar(
        select(Order)
        .options(selectinload(Order.items))
        .where(Order.id == order_id, Order.kitchen_id == kitchen.id)
    )
    if order is None:
        raise AppError(ErrorCode.NOT_FOUND, "Buyurtma topilmadi", status_code=404)

    apply_order_status_transition(db, order=order, new_status=payload.status)
    db.commit()
    return serialize_order(db, order)


@kitchen_router.get(
    "/orders/{order_id}/packing-label",
    response_model=PackingLabelOut,
    summary="Qadoqlash yorlig'ini (packing label) yaratish",
    responses=error_responses(401, 403, 404),
)
def get_order_packing_label(
    order_id: int,
    kitchen_id: int | None = Query(default=None),
    actor: User = Depends(require_db_roles(UserRole.KITCHEN, UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> PackingLabelOut:
    """Generate structured printable packing label with exact grams, macros, and customer allergens."""
    kitchen = _resolve_kitchen(db, actor, kitchen_id)
    order = db.scalar(
        select(Order)
        .options(selectinload(Order.items))
        .where(Order.id == order_id, Order.kitchen_id == kitchen.id)
    )
    if order is None:
        raise AppError(ErrorCode.NOT_FOUND, "Buyurtma topilmadi", status_code=404)

    customer = db.get(User, order.user_id)
    profile = db.scalar(select(UserProfile).where(UserProfile.user_id == order.user_id))

    items_out = [
        PackingLabelItemOut(
            title_uz=oi.title_uz,
            quantity=oi.quantity,
            weight_g=oi.weight_g * oi.quantity,
            kcal=oi.kcal * oi.quantity,
            protein_g=round(oi.protein_g * oi.quantity, 1),
            fat_g=round(oi.fat_g * oi.quantity, 1),
            carbs_g=round(oi.carbs_g * oi.quantity, 1),
        )
        for oi in order.items
    ]
    return PackingLabelOut(
        order_id=order.id,
        order_number=order.order_number,
        kitchen_name_uz=kitchen.name_uz,
        delivery_slot=order.delivery_slot,
        delivery_address_uz=order.delivery_address_uz,
        customer_name=(customer.full_name if customer and customer.full_name else "Mijoz"),
        customer_allergens=profile.allergies if profile else [],
        items=items_out,
        total_kcal=sum(i.kcal for i in items_out),
        printed_at=utc_now(),
    )


@kitchen_router.get(
    "/ledger",
    response_model=KitchenPayoutLedgerOut,
    summary="Oshxona daromadi, platforma komissiyasi va sof to'lov reyestri (butun so'm)",
    responses=error_responses(401, 403, 404),
)
def get_kitchen_payout_ledger(
    start_date: date | None = Query(default=None),
    end_date: date | None = Query(default=None),
    kitchen_id: int | None = Query(default=None),
    actor: User = Depends(require_db_roles(UserRole.KITCHEN, UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> KitchenPayoutLedgerOut:
    """Summarize delivered orders, gross subtotal, commission, and net payout in integer UZS."""
    kitchen = _resolve_kitchen(db, actor, kitchen_id)
    stmt = select(Order).where(
        Order.kitchen_id == kitchen.id,
        Order.status == "delivered",
    )
    if start_date is not None:
        start_dt = datetime.combine(start_date, datetime.min.time(), tzinfo=timezone.utc)
        stmt = stmt.where(Order.delivered_at >= start_dt)
    if end_date is not None:
        end_dt = datetime.combine(end_date, datetime.max.time(), tzinfo=timezone.utc)
        stmt = stmt.where(Order.delivered_at <= end_dt)

    delivered_orders = db.scalars(stmt.order_by(Order.id.desc())).all()
    gross = sum(o.subtotal_uzs for o in delivered_orders)
    comm = sum(o.commission_uzs for o in delivered_orders)
    payout = sum(o.kitchen_payout_uzs for o in delivered_orders)

    return KitchenPayoutLedgerOut(
        kitchen_id=kitchen.id,
        kitchen_name_uz=kitchen.name_uz,
        start_date=start_date,
        end_date=end_date,
        completed_orders_count=len(delivered_orders),
        gross_revenue_uzs=gross,
        total_commission_uzs=comm,
        net_payout_uzs=payout,
        orders=[
            KitchenLedgerOrderOut(
                order_id=o.id,
                order_number=o.order_number,
                delivered_at=o.delivered_at,
                subtotal_uzs=o.subtotal_uzs,
                commission_rate_bps=o.commission_rate_bps,
                commission_uzs=o.commission_uzs,
                net_payout_uzs=o.kitchen_payout_uzs,
            )
            for o in delivered_orders
        ],
    )
