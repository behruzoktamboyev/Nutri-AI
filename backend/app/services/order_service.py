from datetime import date, datetime
from uuid import uuid4

from sqlalchemy import select
from sqlalchemy.orm import Session, selectinload

from app.adapters import get_payment_provider
from app.adapters.payments import PaymentMethod
from app.core.config import Settings
from app.core.errors import AppError, ErrorCode
from app.core.money import calculate_order_financials, ensure_int_uzs
from app.db.base import utc_now
from app.db.models.marketplace import (
    KitchenMenuItem,
    Order,
    OrderItem,
    OrderReview,
    PartnerKitchen,
    PaymentTransaction,
)
from app.db.models.platform import DeliveryZone, PlatformSetting
from app.schemas.marketplace import (
    OrderItemOut,
    OrderOut,
    OrderReviewOut,
    PaymentTransactionOut,
)
from app.services.food_log_service import DeliveredOrderLogItem, auto_log_delivered_order

ALLOWED_TRANSITIONS: dict[str, set[str]] = {
    "pending": {"confirmed", "cancelled", "rejected"},
    "confirmed": {"preparing", "cancelled", "rejected"},
    "preparing": {"ready", "cancelled"},
    "ready": {"out_for_delivery"},
    "out_for_delivery": {"delivered"},
    "delivered": set(),
    "cancelled": set(),
    "rejected": set(),
}

DEMO_FORWARD_NEXT: dict[str, str] = {
    "pending": "confirmed",
    "confirmed": "preparing",
    "preparing": "ready",
    "ready": "out_for_delivery",
    "out_for_delivery": "delivered",
}


def create_order_with_snapshot(
    db: Session,
    *,
    user_id: int,
    kitchen: PartnerKitchen,
    zone: DeliveryZone,
    delivery_address_uz: str,
    delivery_slot: str,
    meal_slot: str,
    payment_method: PaymentMethod,
    notes: str | None,
    line_specs: list[tuple[KitchenMenuItem, int]],
    settings: Settings,
    is_bundle: bool = False,
    bundle_days: int = 1,
) -> tuple[Order, PaymentTransaction]:
    """Decrement stock, snapshot immutable integer UZS/bps financials, and initiate payment."""
    if not line_specs:
        raise AppError(ErrorCode.VALIDATION_ERROR, "Buyurtma tarkibi bo'sh", status_code=422)

    if kitchen.served_zone_ids and zone.id not in kitchen.served_zone_ids:
        raise AppError(
            ErrorCode.VALIDATION_ERROR,
            "Tanlangan oshxona ushbu Urganch yetkazib berish zonasiga xizmat ko'rsatmaydi",
            status_code=422,
        )

    subtotal_uzs = 0
    for menu_item, qty in line_specs:
        if menu_item.kitchen_id != kitchen.id:
            raise AppError(
                ErrorCode.CONFLICT,
                "Bir buyurtmada faqat bitta hamkor oshxonadan taom tanlash mumkin",
                status_code=409,
            )
        if not menu_item.is_published or menu_item.is_archived:
            raise AppError(
                ErrorCode.VALIDATION_ERROR,
                f"Taom hozir mavjud emas: {menu_item.title_uz}",
                status_code=422,
            )
        if menu_item.daily_stock_qty < qty:
            raise AppError(
                ErrorCode.CONFLICT,
                f"Kechirasiz, '{menu_item.title_uz}' bo'yicha kunlik qoldiq yetarli emas",
                status_code=409,
            )
        menu_item.daily_stock_qty -= qty
        unit_price = ensure_int_uzs(menu_item.price_uzs, "unit_price_uzs")
        subtotal_uzs += unit_price * qty

    setting = db.get(PlatformSetting, 1)
    default_bps = setting.default_commission_bps if setting else settings.default_commission_bps
    commission_bps = (
        kitchen.commission_rate_bps
        if kitchen.commission_rate_bps is not None
        else default_bps
    )
    financials = calculate_order_financials(
        subtotal_uzs=subtotal_uzs,
        delivery_fee_uzs=zone.delivery_fee_uzs,
        commission_rate_bps=commission_bps,
    )

    order_number = f"NA-{datetime.now().strftime('%Y%m%d')}-{uuid4().hex[:6].upper()}"
    order = Order(
        order_number=order_number,
        user_id=user_id,
        kitchen_id=kitchen.id,
        delivery_zone_id=zone.id,
        delivery_address_uz=delivery_address_uz.strip(),
        delivery_slot=delivery_slot,
        meal_slot=meal_slot,
        notes=notes,
        status="pending",
        subtotal_uzs=financials.subtotal_uzs,
        delivery_fee_uzs=financials.delivery_fee_uzs,
        total_uzs=financials.total_uzs,
        commission_rate_bps=financials.commission_rate_bps,
        commission_uzs=financials.commission_uzs,
        kitchen_payout_uzs=financials.kitchen_payout_uzs,
        is_bundle=is_bundle,
        bundle_days=bundle_days,
    )
    db.add(order)
    db.flush()

    for menu_item, qty in line_specs:
        unit_price = ensure_int_uzs(menu_item.price_uzs, "unit_price_uzs")
        db.add(
            OrderItem(
                order_id=order.id,
                menu_item_id=menu_item.id,
                dish_id=menu_item.dish_id,
                quantity=qty,
                title_uz=menu_item.title_uz,
                weight_g=menu_item.weight_g,
                kcal=menu_item.kcal,
                protein_g=menu_item.protein_g,
                fat_g=menu_item.fat_g,
                carbs_g=menu_item.carbs_g,
                unit_price_uzs=unit_price,
                line_total_uzs=unit_price * qty,
            )
        )

    pay_provider = get_payment_provider(settings)
    intent = pay_provider.create_payment(
        order_reference=order_number,
        amount_uzs=financials.total_uzs,
        method=payment_method,
    )
    tx = PaymentTransaction(
        user_id=user_id,
        order_id=order.id,
        purpose="order",
        provider=intent.provider,
        method=intent.method.value,
        external_reference=intent.external_reference,
        amount_uzs=intent.amount_uzs,
        status=intent.status.value,
        paid_at=utc_now() if intent.status.value == "paid" else None,
    )
    db.add(tx)
    db.flush()
    return order, tx


def apply_order_status_transition(
    db: Session,
    *,
    order: Order,
    new_status: str,
) -> None:
    """Validate lifecycle transition, stamp timestamp, and auto-log on delivery."""
    allowed = ALLOWED_TRANSITIONS.get(order.status, set())
    if new_status not in allowed:
        raise AppError(
            ErrorCode.CONFLICT,
            f"Buyurtmani '{order.status}' holatidan '{new_status}' holatiga o'tkazib bo'lmaydi",
            status_code=409,
        )

    now = utc_now()
    order.status = new_status
    if new_status == "confirmed":
        order.confirmed_at = now
    elif new_status == "preparing":
        order.preparing_at = now
    elif new_status == "ready":
        order.ready_at = now
    elif new_status == "out_for_delivery":
        order.out_for_delivery_at = now
    elif new_status == "delivered":
        order.delivered_at = now
        if order.auto_logged_at is None:
            log_items = [
                DeliveredOrderLogItem(
                    title_uz=f"{oi.title_uz} (x{oi.quantity})" if oi.quantity > 1 else oi.title_uz,
                    weight_g=float(oi.weight_g * oi.quantity),
                    kcal=oi.kcal * oi.quantity,
                    protein_g=round(oi.protein_g * oi.quantity, 1),
                    fat_g=round(oi.fat_g * oi.quantity, 1),
                    carbs_g=round(oi.carbs_g * oi.quantity, 1),
                    dish_id=oi.dish_id,
                )
                for oi in order.items
            ]
            auto_log_delivered_order(
                db,
                user_id=order.user_id,
                order_id=order.id,
                logged_date=date.today(),
                meal_slot=order.meal_slot,
                items=log_items,
            )
            order.auto_logged_at = now
    elif new_status in ("cancelled", "rejected"):
        order.cancelled_at = now


def serialize_order(db: Session, order: Order) -> OrderOut:
    """Serialize an Order with its items, kitchen name, payment tx, and review."""
    loaded = db.scalar(
        select(Order)
        .options(selectinload(Order.items))
        .where(Order.id == order.id)
    )
    assert loaded is not None
    kitchen = db.get(PartnerKitchen, loaded.kitchen_id)
    tx = db.scalar(
        select(PaymentTransaction)
        .where(PaymentTransaction.order_id == loaded.id)
        .order_by(PaymentTransaction.id.desc())
    )
    review = db.scalar(select(OrderReview).where(OrderReview.order_id == loaded.id))

    return OrderOut(
        id=loaded.id,
        order_number=loaded.order_number,
        user_id=loaded.user_id,
        kitchen_id=loaded.kitchen_id,
        kitchen_name_uz=kitchen.name_uz if kitchen else "Hamkor oshxona",
        delivery_zone_id=loaded.delivery_zone_id,
        delivery_address_uz=loaded.delivery_address_uz,
        delivery_slot=loaded.delivery_slot,
        meal_slot=loaded.meal_slot,
        notes=loaded.notes,
        status=loaded.status,
        subtotal_uzs=loaded.subtotal_uzs,
        delivery_fee_uzs=loaded.delivery_fee_uzs,
        total_uzs=loaded.total_uzs,
        commission_rate_bps=loaded.commission_rate_bps,
        commission_uzs=loaded.commission_uzs,
        kitchen_payout_uzs=loaded.kitchen_payout_uzs,
        is_bundle=loaded.is_bundle,
        bundle_days=loaded.bundle_days,
        confirmed_at=loaded.confirmed_at,
        preparing_at=loaded.preparing_at,
        ready_at=loaded.ready_at,
        out_for_delivery_at=loaded.out_for_delivery_at,
        delivered_at=loaded.delivered_at,
        cancelled_at=loaded.cancelled_at,
        auto_logged_at=loaded.auto_logged_at,
        created_at=loaded.created_at,
        items=[OrderItemOut.model_validate(i) for i in loaded.items],
        payment=PaymentTransactionOut.model_validate(tx) if tx else None,
        review=OrderReviewOut.model_validate(review) if review else None,
    )
