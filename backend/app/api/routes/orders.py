from fastapi import APIRouter, Depends, Query, Response
from sqlalchemy import select
from sqlalchemy.orm import Session, selectinload

from app.adapters import get_payment_provider
from app.adapters.payments import PaymentMethod, PaymentStatus
from app.api.deps import get_current_user
from app.core.config import Settings, get_settings
from app.core.errors import AppError, ErrorCode, error_responses
from app.core.security import UserRole
from app.db.base import utc_now
from app.db.models.auth import User
from app.db.models.marketplace import (
    CartItem,
    KitchenMenuItem,
    Order,
    OrderReview,
    PartnerKitchen,
    PaymentTransaction,
)
from app.db.models.platform import DeliveryZone
from app.db.session import get_db
from app.schemas.marketplace import (
    CartItemAddIn,
    CartItemOut,
    CartItemUpdateIn,
    CartOut,
    CheckoutIn,
    OrderOut,
    OrderReviewIn,
    OrderReviewOut,
    OrderStatusUpdateIn,
    PaymentMethodInfoOut,
    PaymentTransactionOut,
)
from app.services.order_service import (
    DEMO_FORWARD_NEXT,
    apply_order_status_transition,
    create_order_with_snapshot,
    serialize_order,
)

orders_router = APIRouter(tags=["Cart, Orders & Payments"])


def _build_cart_response(
    db: Session,
    user_id: int,
    delivery_zone_id: int | None = None,
) -> CartOut:
    cart_rows = db.scalars(
        select(CartItem).where(CartItem.user_id == user_id).order_by(CartItem.id.asc())
    ).all()
    if not cart_rows:
        return CartOut(
            kitchen_id=None,
            kitchen_name_uz=None,
            items=[],
            subtotal_uzs=0,
            delivery_fee_uzs=0,
            total_uzs=0,
            total_kcal=0,
        )

    kitchen = db.get(PartnerKitchen, cart_rows[0].kitchen_id)
    menu_ids = [c.menu_item_id for c in cart_rows]
    menu_map = {
        m.id: m
        for m in db.scalars(select(KitchenMenuItem).where(KitchenMenuItem.id.in_(menu_ids))).all()
    }

    items_out: list[CartItemOut] = []
    subtotal_uzs = 0
    total_kcal = 0
    for row in cart_rows:
        mi = menu_map.get(row.menu_item_id)
        if mi is None:
            continue
        line_total = mi.price_uzs * row.quantity
        subtotal_uzs += line_total
        total_kcal += mi.kcal * row.quantity
        items_out.append(
            CartItemOut(
                id=row.id,
                kitchen_id=row.kitchen_id,
                menu_item_id=row.menu_item_id,
                title_uz=mi.title_uz,
                meal_slot=row.meal_slot,
                quantity=row.quantity,
                weight_g=mi.weight_g,
                kcal=mi.kcal,
                protein_g=mi.protein_g,
                fat_g=mi.fat_g,
                carbs_g=mi.carbs_g,
                unit_price_uzs=mi.price_uzs,
                line_total_uzs=line_total,
            )
        )

    delivery_fee_uzs = 0
    if delivery_zone_id is not None:
        zone = db.get(DeliveryZone, delivery_zone_id)
        if zone is not None:
            delivery_fee_uzs = zone.delivery_fee_uzs

    return CartOut(
        kitchen_id=kitchen.id if kitchen else None,
        kitchen_name_uz=kitchen.name_uz if kitchen else None,
        items=items_out,
        subtotal_uzs=subtotal_uzs,
        delivery_fee_uzs=delivery_fee_uzs,
        total_uzs=subtotal_uzs + delivery_fee_uzs,
        total_kcal=total_kcal,
    )


@orders_router.get(
    "/api/v1/cart",
    response_model=CartOut,
    summary="Foydalanuvchi savati va Urganch yetkazib berish narxi hisobi",
    responses=error_responses(401),
)
def get_cart(
    delivery_zone_id: int | None = Query(default=None),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> CartOut:
    """Return active cart items and integer UZS subtotal/delivery preview."""
    return _build_cart_response(db, user.id, delivery_zone_id=delivery_zone_id)


@orders_router.post(
    "/api/v1/cart/items",
    response_model=CartOut,
    status_code=201,
    summary="Savatga standartlashtirilgan oshxona taomi qo'shish",
    responses=error_responses(401, 404, 409, 422),
)
def add_cart_item(
    payload: CartItemAddIn,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> CartOut:
    """Add a published menu item to cart; enforces single-kitchen cart unless replace_cart=True."""
    menu_item = db.get(KitchenMenuItem, payload.menu_item_id)
    if menu_item is None or not menu_item.is_published or menu_item.is_archived:
        raise AppError(ErrorCode.NOT_FOUND, "Menyu taomi topilmadi", status_code=404)
    if menu_item.daily_stock_qty < payload.quantity:
        raise AppError(ErrorCode.CONFLICT, "Kunlik qoldiq yetarli emas", status_code=409)

    existing_rows = db.scalars(select(CartItem).where(CartItem.user_id == user.id)).all()
    if existing_rows and existing_rows[0].kitchen_id != menu_item.kitchen_id:
        if not payload.replace_cart:
            raise AppError(
                ErrorCode.CONFLICT,
                "Savatda boshqa oshxonaning taomi bor. Uni almashtirish uchun replace_cart=true yuboring",
                status_code=409,
            )
        for row in existing_rows:
            db.delete(row)
        db.flush()
        existing_rows = []

    match = next((r for r in existing_rows if r.menu_item_id == menu_item.id), None)
    if match is not None:
        match.quantity += payload.quantity
    else:
        db.add(
            CartItem(
                user_id=user.id,
                kitchen_id=menu_item.kitchen_id,
                menu_item_id=menu_item.id,
                quantity=payload.quantity,
                meal_slot=payload.meal_slot or menu_item.meal_slot,
            )
        )

    db.commit()
    return _build_cart_response(db, user.id)


@orders_router.patch(
    "/api/v1/cart/items/{cart_item_id}",
    response_model=CartOut,
    summary="Savatdagi taom sonini yangilash",
    responses=error_responses(401, 404, 422),
)
def update_cart_item(
    cart_item_id: int,
    payload: CartItemUpdateIn,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> CartOut:
    """Update quantity of a cart line item."""
    row = db.scalar(
        select(CartItem).where(CartItem.id == cart_item_id, CartItem.user_id == user.id)
    )
    if row is None:
        raise AppError(ErrorCode.NOT_FOUND, "Savat elementi topilmadi", status_code=404)
    row.quantity = payload.quantity
    db.commit()
    return _build_cart_response(db, user.id)


@orders_router.delete(
    "/api/v1/cart/items/{cart_item_id}",
    response_model=CartOut,
    summary="Savatdan taomni olib tashlash",
    responses=error_responses(401, 404),
)
def remove_cart_item(
    cart_item_id: int,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> CartOut:
    """Remove an item from the user's cart."""
    row = db.scalar(
        select(CartItem).where(CartItem.id == cart_item_id, CartItem.user_id == user.id)
    )
    if row is None:
        raise AppError(ErrorCode.NOT_FOUND, "Savat elementi topilmadi", status_code=404)
    db.delete(row)
    db.commit()
    return _build_cart_response(db, user.id)


@orders_router.delete(
    "/api/v1/cart",
    status_code=204,
    summary="Savatni tozalash",
    responses=error_responses(401),
)
def clear_cart(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> Response:
    """Clear all items in the authenticated user's cart."""
    rows = db.scalars(select(CartItem).where(CartItem.user_id == user.id)).all()
    for row in rows:
        db.delete(row)
    db.commit()
    return Response(status_code=204)


@orders_router.post(
    "/api/v1/orders/checkout",
    response_model=OrderOut,
    status_code=201,
    summary="Buyurtmani rasmiylashtirish (butun so'm + komissiya snapshot + to'lov)",
    responses=error_responses(401, 404, 409, 422),
)
def checkout_order(
    payload: CheckoutIn,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> OrderOut:
    """Checkout from active cart or direct_items, decrement stock, snapshot financials, and pay."""
    zone = db.get(DeliveryZone, payload.delivery_zone_id)
    if zone is None or not zone.is_active:
        raise AppError(ErrorCode.NOT_FOUND, "Yetkazib berish zonasi topilmadi", status_code=404)

    line_specs: list[tuple[KitchenMenuItem, int]] = []
    cart_rows: list[CartItem] = []

    if payload.direct_items:
        menu_ids = [d.menu_item_id for d in payload.direct_items]
        by_id = {
            m.id: m
            for m in db.scalars(
                select(KitchenMenuItem).where(KitchenMenuItem.id.in_(menu_ids))
            ).all()
        }
        for d in payload.direct_items:
            mi = by_id.get(d.menu_item_id)
            if mi is None:
                raise AppError(
                    ErrorCode.NOT_FOUND,
                    f"Menyu taomi topilmadi (id={d.menu_item_id})",
                    status_code=404,
                )
            line_specs.append((mi, d.quantity))
    else:
        cart_rows = list(
            db.scalars(select(CartItem).where(CartItem.user_id == user.id)).all()
        )
        if not cart_rows:
            raise AppError(ErrorCode.VALIDATION_ERROR, "Savat bo'sh", status_code=422)
        menu_ids = [c.menu_item_id for c in cart_rows]
        by_id = {
            m.id: m
            for m in db.scalars(
                select(KitchenMenuItem).where(KitchenMenuItem.id.in_(menu_ids))
            ).all()
        }
        for c in cart_rows:
            mi = by_id.get(c.menu_item_id)
            if mi is None:
                raise AppError(ErrorCode.NOT_FOUND, "Savatdagi taom topilmadi", status_code=404)
            line_specs.append((mi, c.quantity))

    kitchen = db.get(PartnerKitchen, line_specs[0][0].kitchen_id)
    if kitchen is None or not kitchen.is_active or kitchen.approval_status != "approved":
        raise AppError(ErrorCode.NOT_FOUND, "Hamkor oshxona topilmadi", status_code=404)

    order, _ = create_order_with_snapshot(
        db,
        user_id=user.id,
        kitchen=kitchen,
        zone=zone,
        delivery_address_uz=payload.delivery_address_uz,
        delivery_slot=payload.delivery_slot,
        meal_slot=payload.meal_slot,
        payment_method=payload.payment_method,
        notes=payload.notes,
        line_specs=line_specs,
        settings=settings,
    )

    for c in cart_rows:
        db.delete(c)

    db.commit()
    return serialize_order(db, order)


@orders_router.get(
    "/api/v1/orders",
    response_model=list[OrderOut],
    summary="Foydalanuvchi buyurtmalari tarixi",
    responses=error_responses(401),
)
def list_my_orders(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> list[OrderOut]:
    """List orders belonging to the authenticated user."""
    rows = db.scalars(
        select(Order)
        .options(selectinload(Order.items))
        .where(Order.user_id == user.id)
        .order_by(Order.id.desc())
    ).all()
    return [serialize_order(db, o) for o in rows]


@orders_router.get(
    "/api/v1/orders/{order_id}",
    response_model=OrderOut,
    summary="Buyurtma tafsiloti va komissiya/narx snapshotlari",
    responses=error_responses(401, 404),
)
def get_order_detail(
    order_id: int,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> OrderOut:
    """Get order details (accessible by order owner, owning kitchen, or admin)."""
    order = db.scalar(
        select(Order).options(selectinload(Order.items)).where(Order.id == order_id)
    )
    if order is None:
        raise AppError(ErrorCode.NOT_FOUND, "Buyurtma topilmadi", status_code=404)

    role = UserRole(user.role)
    if role != UserRole.ADMIN and order.user_id != user.id:
        kitchen = db.get(PartnerKitchen, order.kitchen_id)
        if not (role == UserRole.KITCHEN and kitchen and kitchen.owner_user_id == user.id):
            raise AppError(ErrorCode.NOT_FOUND, "Buyurtma topilmadi", status_code=404)

    return serialize_order(db, order)


@orders_router.patch(
    "/api/v1/orders/{order_id}/status",
    response_model=OrderOut,
    summary="Buyurtma holatini yangilash (delivered bo'lganda kundalikka avtomatik yoziladi)",
    responses=error_responses(401, 403, 404, 409),
)
def update_order_status(
    order_id: int,
    payload: OrderStatusUpdateIn,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> OrderOut:
    """Transition order lifecycle; kitchen/admin advance stages, customer may cancel pending."""
    order = db.scalar(
        select(Order).options(selectinload(Order.items)).where(Order.id == order_id)
    )
    if order is None:
        raise AppError(ErrorCode.NOT_FOUND, "Buyurtma topilmadi", status_code=404)

    role = UserRole(user.role)
    kitchen = db.get(PartnerKitchen, order.kitchen_id)
    is_kitchen_owner = role == UserRole.KITCHEN and kitchen and kitchen.owner_user_id == user.id
    is_customer_cancel = order.user_id == user.id and payload.status == "cancelled"

    if role != UserRole.ADMIN and not is_kitchen_owner and not is_customer_cancel:
        raise AppError(
            ErrorCode.FORBIDDEN_ROLE,
            "Buyurtma holatini o'zgartirish uchun oshxona yoki admin ruxsati kerak",
            status_code=403,
        )

    apply_order_status_transition(db, order=order, new_status=payload.status)
    db.commit()
    return serialize_order(db, order)


@orders_router.post(
    "/api/v1/orders/{order_id}/demo-advance",
    response_model=OrderOut,
    summary="Demo rejimi: buyurtmani keyingi bosqichga o'tkazish (delivered -> auto-log)",
    responses=error_responses(401, 403, 404, 409),
)
def demo_advance_order(
    order_id: int,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> OrderOut:
    """Advance an owner's order one step forward in development/test demo mode."""
    if settings.app_env == "production":
        raise AppError(
            ErrorCode.FORBIDDEN_ROLE,
            "Demo holat o'tkazish production rejimida o'chirilgan",
            status_code=403,
        )
    order = db.scalar(
        select(Order).options(selectinload(Order.items)).where(Order.id == order_id)
    )
    if order is None or (order.user_id != user.id and UserRole(user.role) != UserRole.ADMIN):
        raise AppError(ErrorCode.NOT_FOUND, "Buyurtma topilmadi", status_code=404)

    next_status = DEMO_FORWARD_NEXT.get(order.status)
    if next_status is None:
        raise AppError(
            ErrorCode.CONFLICT,
            f"Buyurtma allaqachon yakuniy '{order.status}' holatida",
            status_code=409,
        )

    apply_order_status_transition(db, order=order, new_status=next_status)
    db.commit()
    return serialize_order(db, order)


@orders_router.post(
    "/api/v1/orders/{order_id}/review",
    response_model=OrderReviewOut,
    status_code=201,
    summary="Yetkazilgan buyurtmani baholash va porsiya aniqligini tasdiqlash",
    responses=error_responses(401, 404, 409, 422),
)
def review_delivered_order(
    order_id: int,
    payload: OrderReviewIn,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> OrderReviewOut:
    """Submit 1–5 rating and explicit portion_accurate boolean after delivery."""
    order = db.scalar(
        select(Order).where(Order.id == order_id, Order.user_id == user.id)
    )
    if order is None:
        raise AppError(ErrorCode.NOT_FOUND, "Buyurtma topilmadi", status_code=404)
    if order.status != "delivered":
        raise AppError(
            ErrorCode.CONFLICT,
            "Faqat yetkazib berilgan buyurtmalarni baholash mumkin",
            status_code=409,
        )
    if db.scalar(select(OrderReview).where(OrderReview.order_id == order.id)) is not None:
        raise AppError(ErrorCode.CONFLICT, "Bu buyurtma allaqachon baholangan", status_code=409)

    review = OrderReview(
        order_id=order.id,
        user_id=user.id,
        kitchen_id=order.kitchen_id,
        rating=payload.rating,
        portion_accurate=payload.portion_accurate,
        comment_uz=payload.comment_uz,
    )
    db.add(review)

    # Update kitchen aggregate rating & portion accuracy
    kitchen = db.get(PartnerKitchen, order.kitchen_id)
    if kitchen is not None:
        old_count = kitchen.ratings_count
        new_count = old_count + 1
        kitchen.rating = round(((kitchen.rating * old_count) + payload.rating) / new_count, 2)
        acc_val = 100.0 if payload.portion_accurate else 0.0
        kitchen.portion_accuracy_pct = round(
            ((kitchen.portion_accuracy_pct * old_count) + acc_val) / new_count, 1
        )
        kitchen.ratings_count = new_count

    db.commit()
    db.refresh(review)
    return OrderReviewOut.model_validate(review)


@orders_router.get(
    "/api/v1/payments/methods",
    response_model=list[PaymentMethodInfoOut],
    summary="O'zbekiston to'lov usullari ro'yxati",
)
def list_payment_methods() -> list[PaymentMethodInfoOut]:
    """List supported Uzbekistan payment methods."""
    return [
        PaymentMethodInfoOut(method=PaymentMethod.PAYME, label_uz="Payme", is_instant_mock=True),
        PaymentMethodInfoOut(method=PaymentMethod.CLICK, label_uz="Click", is_instant_mock=True),
        PaymentMethodInfoOut(method=PaymentMethod.UZUM, label_uz="Uzum Bank", is_instant_mock=True),
        PaymentMethodInfoOut(
            method=PaymentMethod.CASH_ON_DELIVERY,
            label_uz="Yetkazib berilganda naqd pul",
            is_instant_mock=False,
        ),
    ]


@orders_router.get(
    "/api/v1/payments/{transaction_id}",
    response_model=PaymentTransactionOut,
    summary="To'lov tranzaksiyasi holati",
    responses=error_responses(401, 404),
)
def get_payment_transaction(
    transaction_id: int,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> PaymentTransactionOut:
    """Fetch a payment transaction owned by the user."""
    tx = db.scalar(
        select(PaymentTransaction).where(
            PaymentTransaction.id == transaction_id,
            PaymentTransaction.user_id == user.id,
        )
    )
    if tx is None:
        raise AppError(ErrorCode.NOT_FOUND, "To'lov tranzaksiyasi topilmadi", status_code=404)
    return PaymentTransactionOut.model_validate(tx)


@orders_router.post(
    "/api/v1/payments/{transaction_id}/confirm",
    response_model=PaymentTransactionOut,
    summary="Kutilayotgan (masalan, naqd) to'lovni tasdiqlash",
    responses=error_responses(401, 404),
)
def confirm_payment_transaction(
    transaction_id: int,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> PaymentTransactionOut:
    """Confirm a pending payment transaction via the active payment adapter."""
    tx = db.scalar(
        select(PaymentTransaction).where(
            PaymentTransaction.id == transaction_id,
            PaymentTransaction.user_id == user.id,
        )
    )
    if tx is None:
        raise AppError(ErrorCode.NOT_FOUND, "To'lov tranzaksiyasi topilmadi", status_code=404)

    if tx.status != PaymentStatus.PAID.value:
        provider = get_payment_provider(settings)
        res = provider.confirm_payment(
            tx.external_reference, tx.amount_uzs, PaymentMethod(tx.method)
        )
        tx.status = res.status.value
        tx.paid_at = utc_now()
        db.commit()
        db.refresh(tx)

    return PaymentTransactionOut.model_validate(tx)
