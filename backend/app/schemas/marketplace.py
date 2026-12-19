from datetime import datetime
from typing import Literal

from pydantic import BaseModel, ConfigDict, Field

from app.adapters.payments import PaymentMethod, PaymentStatus


class KitchenMenuItemOut(BaseModel):
    """Standardized-portion partner kitchen menu item."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    kitchen_id: int
    kitchen_name_uz: str | None = None
    dish_id: int | None
    title_uz: str
    description_uz: str
    category: str
    meal_slot: str
    dietary_tags: list[str]
    ingredients_uz: list[str]
    allergens: list[str]
    image_url: str | None
    weight_g: int
    kcal: int
    protein_g: float
    fat_g: float
    carbs_g: float
    price_uzs: int
    price_formatted: str
    daily_stock_qty: int
    is_published: bool


class KitchenSummaryOut(BaseModel):
    """Partner kitchen summary in Urganch marketplace."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    slug: str
    name_uz: str
    description_uz: str
    address_uz: str
    city: str
    served_zone_ids: list[int]
    working_hours: str
    avg_prep_minutes: int
    rating: float
    ratings_count: int
    portion_accuracy_pct: float
    approval_status: str
    is_active: bool


class KitchenDetailOut(KitchenSummaryOut):
    """Partner kitchen detail including standardized menu items."""

    menu_items: list[KitchenMenuItemOut]


class MenuItemCreateIn(BaseModel):
    """Create a kitchen menu item; strict portion validation applies when is_published=True."""

    dish_id: int | None = None
    title_uz: str = Field(min_length=2, max_length=160)
    description_uz: str = ""
    category: str = "asosiy_taom"
    meal_slot: Literal["nonushta", "tushlik", "kechki_ovqat", "tamaddi"] = "tushlik"
    dietary_tags: list[str] = Field(default_factory=list)
    ingredients_uz: list[str] = Field(default_factory=list)
    allergens: list[str] = Field(default_factory=list)
    image_url: str | None = None
    weight_g: int | None = None
    kcal: int | None = None
    protein_g: float | None = None
    fat_g: float | None = None
    carbs_g: float | None = None
    price_uzs: int | None = None
    daily_stock_qty: int | None = None
    is_published: bool = True


class PlanMatchItemOut(BaseModel):
    """Kitchen menu item matching a planned meal within ±10% kcal."""

    menu_item: KitchenMenuItemOut
    kcal_diff: int
    kcal_diff_pct: float


class PlanMatchLinkIn(BaseModel):
    """Link a planned meal item to a partner kitchen menu item."""

    menu_item_id: int


class MealBoxCheckoutIn(BaseModel):
    """Schedule multi-day/weekly standardized meal-box bundle order."""

    kitchen_id: int
    menu_item_ids: list[int] = Field(min_length=1)
    bundle_days: int = Field(default=5, ge=2, le=7)
    delivery_zone_id: int
    delivery_address_uz: str = Field(min_length=4, max_length=255)
    delivery_slot: Literal["asap", "lunch", "dinner"] = "lunch"
    payment_method: PaymentMethod = PaymentMethod.PAYME
    notes: str | None = Field(default=None, max_length=255)


class CartItemAddIn(BaseModel):
    """Add a standardized kitchen menu item to cart."""

    menu_item_id: int
    quantity: int = Field(default=1, ge=1, le=20)
    meal_slot: Literal["nonushta", "tushlik", "kechki_ovqat", "tamaddi"] | None = None
    replace_cart: bool = False


class CartItemUpdateIn(BaseModel):
    """Update cart item quantity."""

    quantity: int = Field(ge=1, le=20)


class CartItemOut(BaseModel):
    """Cart line item with live nutrition and integer UZS subtotal."""

    id: int
    kitchen_id: int
    menu_item_id: int
    title_uz: str
    meal_slot: str
    quantity: int
    weight_g: int
    kcal: int
    protein_g: float
    fat_g: float
    carbs_g: float
    unit_price_uzs: int
    line_total_uzs: int


class CartOut(BaseModel):
    """User's active shopping cart and fee preview."""

    kitchen_id: int | None
    kitchen_name_uz: str | None
    items: list[CartItemOut]
    subtotal_uzs: int
    delivery_fee_uzs: int
    total_uzs: int
    total_kcal: int


class DirectOrderItemIn(BaseModel):
    """Direct item for checkout without pre-populating cart."""

    menu_item_id: int
    quantity: int = Field(default=1, ge=1, le=20)


class CheckoutIn(BaseModel):
    """Order checkout payload (uses cart if direct_items is omitted)."""

    delivery_zone_id: int
    delivery_address_uz: str = Field(min_length=4, max_length=255)
    delivery_slot: Literal["asap", "lunch", "dinner"] = "asap"
    meal_slot: Literal["nonushta", "tushlik", "kechki_ovqat", "tamaddi"] = "tushlik"
    payment_method: PaymentMethod = PaymentMethod.PAYME
    notes: str | None = Field(default=None, max_length=255)
    direct_items: list[DirectOrderItemIn] | None = None


class OrderItemOut(BaseModel):
    """Immutable order item snapshot."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    menu_item_id: int | None
    dish_id: int | None
    quantity: int
    title_uz: str
    weight_g: int
    kcal: int
    protein_g: float
    fat_g: float
    carbs_g: float
    unit_price_uzs: int
    line_total_uzs: int


class PaymentTransactionOut(BaseModel):
    """Payment transaction record in integer UZS."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    purpose: str
    provider: str
    method: str
    external_reference: str
    amount_uzs: int
    status: PaymentStatus
    paid_at: datetime | None
    created_at: datetime


class OrderReviewIn(BaseModel):
    """Post-delivery rating and portion accuracy confirmation."""

    rating: int = Field(ge=1, le=5)
    portion_accurate: bool
    comment_uz: str | None = Field(default=None, max_length=500)


class OrderReviewOut(BaseModel):
    """Stored post-delivery review."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    order_id: int
    rating: int
    portion_accurate: bool
    comment_uz: str | None
    created_at: datetime


class OrderStatusUpdateIn(BaseModel):
    """Transition an order through its lifecycle."""

    status: Literal[
        "confirmed",
        "preparing",
        "ready",
        "out_for_delivery",
        "delivered",
        "cancelled",
        "rejected",
    ]


class OrderOut(BaseModel):
    """Order detail with immutable integer UZS financial & commission snapshots."""

    id: int
    order_number: str
    user_id: int
    kitchen_id: int
    kitchen_name_uz: str
    delivery_zone_id: int
    delivery_address_uz: str
    delivery_slot: str
    meal_slot: str
    notes: str | None
    status: str

    subtotal_uzs: int
    delivery_fee_uzs: int
    total_uzs: int
    commission_rate_bps: int
    commission_uzs: int
    kitchen_payout_uzs: int

    is_bundle: bool
    bundle_days: int

    confirmed_at: datetime | None
    preparing_at: datetime | None
    ready_at: datetime | None
    out_for_delivery_at: datetime | None
    delivered_at: datetime | None
    cancelled_at: datetime | None
    auto_logged_at: datetime | None
    created_at: datetime

    items: list[OrderItemOut]
    payment: PaymentTransactionOut | None = None
    review: OrderReviewOut | None = None


class PaymentMethodInfoOut(BaseModel):
    """Available Uzbekistan payment method metadata."""

    method: PaymentMethod
    label_uz: str
    is_instant_mock: bool
