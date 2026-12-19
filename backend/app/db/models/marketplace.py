from datetime import datetime

from sqlalchemy import JSON, Boolean, DateTime, Float, ForeignKey, Integer, String, Text
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.db.base import Base, TimestampMixin


class PartnerKitchen(TimestampMixin, Base):
    """Urganch partner kitchen preparing standardized-portion healthy Uzbek meals."""

    __tablename__ = "partner_kitchens"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    owner_user_id: Mapped[int | None] = mapped_column(
        ForeignKey("users.id", ondelete="SET NULL"), nullable=True, index=True
    )
    slug: Mapped[str] = mapped_column(String(140), unique=True, nullable=False, index=True)
    name_uz: Mapped[str] = mapped_column(String(160), nullable=False)
    description_uz: Mapped[str] = mapped_column(Text, nullable=False, default="")
    address_uz: Mapped[str] = mapped_column(String(255), nullable=False)
    city: Mapped[str] = mapped_column(String(80), nullable=False, default="Urganch")
    served_zone_ids: Mapped[list[int]] = mapped_column(JSON, nullable=False, default=list)
    working_hours: Mapped[str] = mapped_column(String(64), nullable=False, default="09:00-22:00")
    avg_prep_minutes: Mapped[int] = mapped_column(Integer, nullable=False, default=30)
    rating: Mapped[float] = mapped_column(Float, nullable=False, default=4.8)
    ratings_count: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    portion_accuracy_pct: Mapped[float] = mapped_column(Float, nullable=False, default=98.0)
    commission_rate_bps: Mapped[int | None] = mapped_column(Integer, nullable=True)
    approval_status: Mapped[str] = mapped_column(
        String(24), nullable=False, default="approved", index=True
    )
    is_active: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True, index=True)

    menu_items: Mapped[list["KitchenMenuItem"]] = relationship(
        back_populates="kitchen",
        cascade="all, delete-orphan",
        order_by="KitchenMenuItem.id",
    )


class KitchenMenuItem(TimestampMixin, Base):
    """Standardized-portion menu item requiring exact weight, macros, ingredients, price, and stock."""

    __tablename__ = "kitchen_menu_items"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    kitchen_id: Mapped[int] = mapped_column(
        ForeignKey("partner_kitchens.id", ondelete="CASCADE"), nullable=False, index=True
    )
    dish_id: Mapped[int | None] = mapped_column(
        ForeignKey("dishes.id", ondelete="SET NULL"), nullable=True
    )
    title_uz: Mapped[str] = mapped_column(String(160), nullable=False)
    description_uz: Mapped[str] = mapped_column(Text, nullable=False, default="")
    category: Mapped[str] = mapped_column(String(40), nullable=False, default="asosiy_taom")
    meal_slot: Mapped[str] = mapped_column(String(24), nullable=False, default="tushlik")
    dietary_tags: Mapped[list[str]] = mapped_column(JSON, nullable=False, default=list)
    ingredients_uz: Mapped[list[str]] = mapped_column(JSON, nullable=False, default=list)
    allergens: Mapped[list[str]] = mapped_column(JSON, nullable=False, default=list)
    image_url: Mapped[str | None] = mapped_column(String(500), nullable=True)

    # Mandatory standardized portion nutrition & pricing
    weight_g: Mapped[int] = mapped_column(Integer, nullable=False)
    kcal: Mapped[int] = mapped_column(Integer, nullable=False)
    protein_g: Mapped[float] = mapped_column(Float, nullable=False)
    fat_g: Mapped[float] = mapped_column(Float, nullable=False)
    carbs_g: Mapped[float] = mapped_column(Float, nullable=False)
    price_uzs: Mapped[int] = mapped_column(Integer, nullable=False)
    daily_stock_qty: Mapped[int] = mapped_column(Integer, nullable=False, default=20)
    is_published: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True, index=True)
    is_archived: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False, index=True)
    macro_audit_status: Mapped[str] = mapped_column(String(24), nullable=False, default="ok")
    macro_audit_note: Mapped[str | None] = mapped_column(String(255), nullable=True)

    kitchen: Mapped[PartnerKitchen] = relationship(back_populates="menu_items")


class CartItem(TimestampMixin, Base):
    """Active user shopping cart item bound to a partner kitchen."""

    __tablename__ = "cart_items"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True
    )
    kitchen_id: Mapped[int] = mapped_column(
        ForeignKey("partner_kitchens.id", ondelete="CASCADE"), nullable=False
    )
    menu_item_id: Mapped[int] = mapped_column(
        ForeignKey("kitchen_menu_items.id", ondelete="CASCADE"), nullable=False
    )
    quantity: Mapped[int] = mapped_column(Integer, nullable=False, default=1)
    meal_slot: Mapped[str] = mapped_column(String(24), nullable=False, default="tushlik")


class Order(TimestampMixin, Base):
    """Customer meal order with immutable integer UZS and commission snapshots."""

    __tablename__ = "orders"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    order_number: Mapped[str] = mapped_column(String(40), unique=True, nullable=False, index=True)
    user_id: Mapped[int] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True
    )
    kitchen_id: Mapped[int] = mapped_column(
        ForeignKey("partner_kitchens.id", ondelete="RESTRICT"), nullable=False, index=True
    )
    delivery_zone_id: Mapped[int] = mapped_column(
        ForeignKey("delivery_zones.id", ondelete="RESTRICT"), nullable=False
    )
    delivery_address_uz: Mapped[str] = mapped_column(String(255), nullable=False)
    delivery_slot: Mapped[str] = mapped_column(String(24), nullable=False, default="asap")
    meal_slot: Mapped[str] = mapped_column(String(24), nullable=False, default="tushlik")
    notes: Mapped[str | None] = mapped_column(String(255), nullable=True)
    status: Mapped[str] = mapped_column(String(32), nullable=False, default="pending", index=True)

    # Immutable financial snapshot in integer UZS & bps
    subtotal_uzs: Mapped[int] = mapped_column(Integer, nullable=False)
    delivery_fee_uzs: Mapped[int] = mapped_column(Integer, nullable=False)
    total_uzs: Mapped[int] = mapped_column(Integer, nullable=False)
    commission_rate_bps: Mapped[int] = mapped_column(Integer, nullable=False)
    commission_uzs: Mapped[int] = mapped_column(Integer, nullable=False)
    kitchen_payout_uzs: Mapped[int] = mapped_column(Integer, nullable=False)

    is_bundle: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    bundle_days: Mapped[int] = mapped_column(Integer, nullable=False, default=1)

    confirmed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    preparing_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    ready_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    out_for_delivery_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
    delivered_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    cancelled_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    auto_logged_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)

    items: Mapped[list["OrderItem"]] = relationship(
        back_populates="order",
        cascade="all, delete-orphan",
        order_by="OrderItem.id",
    )


class OrderItem(TimestampMixin, Base):
    """Immutable order line item snapshot (weight, macros, unit price)."""

    __tablename__ = "order_items"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    order_id: Mapped[int] = mapped_column(
        ForeignKey("orders.id", ondelete="CASCADE"), nullable=False, index=True
    )
    menu_item_id: Mapped[int | None] = mapped_column(
        ForeignKey("kitchen_menu_items.id", ondelete="SET NULL"), nullable=True
    )
    dish_id: Mapped[int | None] = mapped_column(
        ForeignKey("dishes.id", ondelete="SET NULL"), nullable=True
    )
    quantity: Mapped[int] = mapped_column(Integer, nullable=False)
    title_uz: Mapped[str] = mapped_column(String(160), nullable=False)
    weight_g: Mapped[int] = mapped_column(Integer, nullable=False)
    kcal: Mapped[int] = mapped_column(Integer, nullable=False)
    protein_g: Mapped[float] = mapped_column(Float, nullable=False)
    fat_g: Mapped[float] = mapped_column(Float, nullable=False)
    carbs_g: Mapped[float] = mapped_column(Float, nullable=False)
    unit_price_uzs: Mapped[int] = mapped_column(Integer, nullable=False)
    line_total_uzs: Mapped[int] = mapped_column(Integer, nullable=False)

    order: Mapped[Order] = relationship(back_populates="items")


class OrderReview(TimestampMixin, Base):
    """Post-delivery rating + explicit portion accuracy confirmation."""

    __tablename__ = "order_reviews"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    order_id: Mapped[int] = mapped_column(
        ForeignKey("orders.id", ondelete="CASCADE"), unique=True, nullable=False
    )
    user_id: Mapped[int] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    kitchen_id: Mapped[int] = mapped_column(
        ForeignKey("partner_kitchens.id", ondelete="CASCADE"), nullable=False, index=True
    )
    rating: Mapped[int] = mapped_column(Integer, nullable=False)
    portion_accurate: Mapped[bool] = mapped_column(Boolean, nullable=False)
    comment_uz: Mapped[str | None] = mapped_column(String(500), nullable=True)


class PaymentTransaction(TimestampMixin, Base):
    """Payment transaction record for orders and Premium subscriptions (integer UZS)."""

    __tablename__ = "payment_transactions"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True
    )
    order_id: Mapped[int | None] = mapped_column(
        ForeignKey("orders.id", ondelete="SET NULL"), nullable=True, index=True
    )
    subscription_id: Mapped[int | None] = mapped_column(
        ForeignKey("subscriptions.id", ondelete="SET NULL"), nullable=True, index=True
    )
    purpose: Mapped[str] = mapped_column(String(24), nullable=False)
    provider: Mapped[str] = mapped_column(String(32), nullable=False)
    method: Mapped[str] = mapped_column(String(32), nullable=False)
    external_reference: Mapped[str] = mapped_column(String(120), unique=True, nullable=False)
    amount_uzs: Mapped[int] = mapped_column(Integer, nullable=False)
    status: Mapped[str] = mapped_column(String(24), nullable=False, default="pending")
    paid_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
