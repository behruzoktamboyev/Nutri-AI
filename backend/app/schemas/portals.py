from datetime import date, datetime
from typing import Literal

from pydantic import BaseModel, ConfigDict, Field

from app.adapters.payments import PaymentMethod
from app.schemas.log import FoodLogOut
from app.schemas.marketplace import PaymentTransactionOut
from app.schemas.plan import MealPlanOut
from app.schemas.profile import ProfileOut, WeightLogOut

# ---------- KITCH-01 ----------


class KitchenProfileUpdateIn(BaseModel):
    """Partner kitchen profile update payload."""

    name_uz: str | None = Field(default=None, min_length=2, max_length=160)
    description_uz: str | None = None
    address_uz: str | None = Field(default=None, min_length=4, max_length=255)
    served_zone_ids: list[int] | None = None
    working_hours: str | None = Field(default=None, max_length=64)
    avg_prep_minutes: int | None = Field(default=None, ge=5, le=180)


class KitchenPortalProfileOut(BaseModel):
    """Partner kitchen portal view including commission rate & approval state."""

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
    commission_rate_bps: int | None
    approval_status: str
    is_active: bool


class CloneDishToMenuIn(BaseModel):
    """Clone canonical Uzbek dish nutrition template into kitchen menu."""

    weight_g: int = Field(gt=0, le=2000)
    price_uzs: int = Field(gt=0)
    daily_stock_qty: int = Field(default=20, ge=0)
    meal_slot: Literal["nonushta", "tushlik", "kechki_ovqat", "tamaddi"] = "tushlik"
    title_uz: str | None = None
    is_published: bool = True


class KitchenMenuItemUpdateIn(BaseModel):
    """Partial update for a standardized kitchen menu item."""

    title_uz: str | None = Field(default=None, min_length=2, max_length=160)
    description_uz: str | None = None
    weight_g: int | None = None
    kcal: int | None = None
    protein_g: float | None = None
    fat_g: float | None = None
    carbs_g: float | None = None
    ingredients_uz: list[str] | None = None
    allergens: list[str] | None = None
    price_uzs: int | None = None
    daily_stock_qty: int | None = None
    is_published: bool | None = None


class PackingLabelItemOut(BaseModel):
    """Single item nutrition and weight line on a kitchen packing label."""

    title_uz: str
    quantity: int
    weight_g: int
    kcal: int
    protein_g: float
    fat_g: float
    carbs_g: float


class PackingLabelOut(BaseModel):
    """Structured printable/viewable kitchen packing label."""

    order_id: int
    order_number: str
    kitchen_name_uz: str
    delivery_slot: str
    delivery_address_uz: str
    customer_name: str
    customer_allergens: list[str]
    items: list[PackingLabelItemOut]
    total_kcal: int
    printed_at: datetime


class KitchenLedgerOrderOut(BaseModel):
    """Single settled order entry in the kitchen payout ledger (integer UZS)."""

    order_id: int
    order_number: str
    delivered_at: datetime | None
    subtotal_uzs: int
    commission_rate_bps: int
    commission_uzs: int
    net_payout_uzs: int


class KitchenPayoutLedgerOut(BaseModel):
    """Kitchen earnings, platform commission, and net payout summary in integer UZS."""

    kitchen_id: int
    kitchen_name_uz: str
    start_date: date | None
    end_date: date | None
    completed_orders_count: int
    gross_revenue_uzs: int
    total_commission_uzs: int
    net_payout_uzs: int
    orders: list[KitchenLedgerOrderOut]


# ---------- DIET-01 ----------


class DietitianOut(BaseModel):
    """Verified dietitian directory item."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    user_id: int
    full_name: str
    specialty_uz: str
    bio_uz: str
    experience_years: int
    consultation_price_uzs: int
    rating: float
    available_slots: list[str]
    is_verified: bool


class ConsultationBookIn(BaseModel):
    """Book a 1-on-1 paid dietitian consultation."""

    dietitian_id: int
    scheduled_at: datetime
    topic_uz: str = Field(min_length=3, max_length=255)
    payment_method: PaymentMethod = PaymentMethod.PAYME


class ConsultationOut(BaseModel):
    """Consultation booking record."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    client_user_id: int
    dietitian_id: int
    scheduled_at: datetime
    topic_uz: str
    price_uzs: int
    status: str
    payment_transaction_id: int | None
    notes_uz: str | None
    created_at: datetime


class ConsultationBookOut(BaseModel):
    """Booked consultation + payment transaction."""

    consultation: ConsultationOut
    transaction: PaymentTransactionOut


class ConsentGrantIn(BaseModel):
    """Explicit client consent preferences."""

    share_biometrics: bool = True
    share_food_logs: bool = True
    share_weight_logs: bool = True


class ClientConsentOut(BaseModel):
    """Stored revocable consent record."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    client_user_id: int
    grantee_type: str
    grantee_id: int
    share_biometrics: bool
    share_food_logs: bool
    share_weight_logs: bool
    is_active: bool
    granted_at: datetime
    revoked_at: datetime | None


class ConsentedClientSummaryOut(BaseModel):
    """Client metrics, logs, and weights visible only with active ClientConsent."""

    client_user_id: int
    full_name: str | None
    consent: ClientConsentOut
    profile: ProfileOut | None
    recent_food_logs: list[FoodLogOut]
    weight_history: list[WeightLogOut]
    adherence_7d_pct: float


class DietitianTargetPushIn(BaseModel):
    """Push custom daily macro targets to a consented client's profile."""

    target_kcal: int = Field(ge=900, le=6000)
    protein_g: int = Field(ge=20, le=400)
    fat_g: int = Field(ge=15, le=250)
    carbs_g: int = Field(ge=20, le=700)
    water_ml: int | None = Field(default=None, ge=500, le=8000)


class DietitianPlanPushItemIn(BaseModel):
    """Single meal slot item in a dietitian-prescribed meal plan."""

    day_index: int = Field(ge=1, le=7)
    meal_slot: Literal["nonushta", "tushlik", "kechki_ovqat", "tamaddi"]
    dish_id: int
    weight_g: int = Field(ge=30, le=1500)


class DietitianPlanPushIn(BaseModel):
    """Push a personalized meal plan directly into a consented client's active schedule."""

    title_uz: str = Field(min_length=2, max_length=160)
    days_count: Literal[1, 7] = 7
    start_date: date | None = None
    items: list[DietitianPlanPushItemIn] = Field(min_length=1)


# ---------- B2B-01 ----------


class B2BOrganizationOut(BaseModel):
    """Corporate or fitness club organization profile & package seats."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    owner_user_id: int
    name_uz: str
    org_type: str
    city: str
    delivery_zone_id: int | None
    delivery_address_uz: str
    package_name_uz: str
    seats_limit: int
    monthly_package_uzs: int
    used_seats: int = 0
    is_active: bool


class B2BOrganizationUpdateIn(BaseModel):
    """Update B2B organization profile."""

    name_uz: str | None = Field(default=None, min_length=2, max_length=160)
    org_type: Literal["corporate", "fitness_club"] | None = None
    delivery_zone_id: int | None = None
    delivery_address_uz: str | None = Field(default=None, min_length=4, max_length=255)


class B2BMemberCreateIn(BaseModel):
    """Add an employee or club member to B2B roster."""

    full_name: str = Field(min_length=2, max_length=120)
    phone_e164: str | None = None
    email: str | None = None
    linked_user_id: int | None = None
    daily_budget_uzs: int = Field(default=35000, ge=0)
    target_kcal: int = Field(default=2000, ge=800, le=6000)


class B2BMemberUpdateIn(BaseModel):
    """Update B2B roster member budget/kcal or active status."""

    daily_budget_uzs: int | None = Field(default=None, ge=0)
    target_kcal: int | None = Field(default=None, ge=800, le=6000)
    is_active: bool | None = None


class B2BMemberOut(BaseModel):
    """B2B roster member record."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    organization_id: int
    linked_user_id: int | None
    full_name: str
    phone_e164: str | None
    email: str | None
    daily_budget_uzs: int
    target_kcal: int
    is_active: bool


class BulkOrderCreateIn(BaseModel):
    """Place a corporate bulk order & recurring schedule from a partner kitchen."""

    kitchen_id: int
    delivery_zone_id: int
    delivery_address_uz: str = Field(min_length=4, max_length=255)
    delivery_slot: Literal["lunch", "dinner"] = "lunch"
    schedule_frequency: Literal["once", "daily_weekdays", "weekly"] = "daily_weekdays"
    headcount: int = Field(ge=1, le=500)
    menu_item_ids: list[int] = Field(min_length=1)
    payment_method: PaymentMethod = PaymentMethod.PAYME
    notes: str | None = None


class BulkOrderScheduleOut(BaseModel):
    """Recurring corporate bulk order schedule."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    organization_id: int
    kitchen_id: int
    delivery_zone_id: int
    delivery_address_uz: str
    delivery_slot: str
    schedule_frequency: str
    headcount: int
    menu_item_ids: list[int]
    per_order_total_uzs: int
    status: str
    last_order_id: int | None
    created_at: datetime


class B2BClientAdherenceOut(BaseModel):
    """Consent-gated B2C member adherence for fitness club / corporate coach."""

    client_user_id: int
    full_name: str | None
    adherence_7d_pct: float
    avg_kcal_7d: int
    target_kcal: int
    latest_weight_kg: float | None


# ---------- ADM-01 ----------


class AdminKitchenUpdateIn(BaseModel):
    """Admin kitchen approval/suspension and per-kitchen commission rate override."""

    approval_status: Literal["approved", "pending", "suspended"] | None = None
    is_active: bool | None = None
    commission_rate_bps: int | None = Field(default=None, ge=1200, le=1500)


class AdminMenuAuditIn(BaseModel):
    """Flag or clear suspicious macro labels on a kitchen menu item."""

    macro_audit_status: Literal["ok", "flagged"]
    macro_audit_note: str | None = Field(default=None, max_length=255)


class AdminDeliveryZoneCreateIn(BaseModel):
    """Create a configurable delivery zone."""

    city: str = Field(default="Urganch", min_length=2, max_length=80)
    name: str = Field(min_length=2, max_length=120)
    slug: str = Field(min_length=2, max_length=120)
    delivery_fee_uzs: int = Field(ge=0)
    estimated_minutes: int = Field(default=35, ge=5, le=180)
    is_active: bool = True


class AdminDeliveryZoneUpdateIn(BaseModel):
    """Update delivery zone pricing, ETA, or active status."""

    name: str | None = Field(default=None, min_length=2, max_length=120)
    delivery_fee_uzs: int | None = Field(default=None, ge=0)
    estimated_minutes: int | None = Field(default=None, ge=5, le=180)
    is_active: bool | None = None


class AdminPlatformSettingsOut(BaseModel):
    """Platform commercial & pilot configuration."""

    model_config = ConfigDict(from_attributes=True)

    default_city: str
    premium_price_uzs: int
    default_commission_bps: int
    pilot_invite_only: bool


class AdminPlatformSettingsUpdateIn(BaseModel):
    """Update default Premium price, default commission bps, or Urganch pilot mode."""

    premium_price_uzs: int | None = Field(default=None, ge=0)
    default_commission_bps: int | None = Field(default=None, ge=1200, le=1500)
    pilot_invite_only: bool | None = None


class AdminMRRBreakdownOut(BaseModel):
    """Monthly recurring & platform revenue breakdown in integer UZS."""

    subscriptions_uzs: int
    order_commissions_uzs: int
    b2b_packages_uzs: int
    consultations_uzs: int
    total_mrr_uzs: int


class AdminRetentionCohortsOut(BaseModel):
    """User retention cohorts."""

    d7_pct: float
    d30_pct: float
    month_1_pct: float
    month_2_pct: float
    month_3_pct: float


class AdminPartnerAccuracyOut(BaseModel):
    """Portion accuracy and rating per partner kitchen."""

    kitchen_id: int
    name_uz: str
    rating: float
    portion_accuracy_pct: float


class AdminAnalyticsOut(BaseModel):
    """Comprehensive admin retention, revenue, and operational analytics."""

    registered_users: int
    mau: int
    active_premium_subscribers: int
    mrr_breakdown_uzs: AdminMRRBreakdownOut
    completed_orders_count: int
    gmv_uzs: int
    aov_uzs: int
    retention_cohorts: AdminRetentionCohortsOut
    plan_adherence_pct: float
    photo_correction_rate_pct: float
    partner_portion_accuracy: list[AdminPartnerAccuracyOut]


class AdminCommercialOverviewOut(BaseModel):
    """Summary of subscriptions, consultations, and B2B organizations."""

    active_subscriptions_count: int
    consultations_count: int
    b2b_organizations: list[B2BOrganizationOut]
