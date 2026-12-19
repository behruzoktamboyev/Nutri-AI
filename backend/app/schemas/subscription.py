from datetime import datetime

from pydantic import BaseModel, ConfigDict, Field

from app.adapters.payments import PaymentMethod
from app.core.security import SubscriptionTier
from app.schemas.marketplace import PaymentTransactionOut


class SubscriptionPlanFeatureOut(BaseModel):
    """Subscription tier comparison entry."""

    tier: SubscriptionTier
    name_uz: str
    price_uzs: int
    price_formatted: str
    features_uz: list[str]


class SubscriptionPlansOut(BaseModel):
    """Available Free and Premium plans."""

    plans: list[SubscriptionPlanFeatureOut]


class SubscriptionOut(BaseModel):
    """Current user's subscription state."""

    model_config = ConfigDict(from_attributes=True)

    id: int | None
    user_id: int
    tier: SubscriptionTier
    status: str
    price_uzs: int
    promo_code_used: str | None
    started_at: datetime | None
    current_period_end: datetime | None
    cancelled_at: datetime | None
    auto_renew: bool


class SubscriptionUpgradeIn(BaseModel):
    """Start trial or upgrade to Premium using mock/Uzbekistan payment adapter."""

    payment_method: PaymentMethod = PaymentMethod.PAYME
    promo_code: str | None = Field(default=None, max_length=64)
    start_trial: bool = False


class SubscriptionUpgradeOut(BaseModel):
    """Result of upgrading or starting a trial."""

    subscription: SubscriptionOut
    transaction: PaymentTransactionOut | None = None


class SubscriptionCancelIn(BaseModel):
    """Cancel auto-renewal (or immediately revert to free for testing/refund)."""

    immediate: bool = False
