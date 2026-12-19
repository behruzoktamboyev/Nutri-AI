from datetime import timedelta
from uuid import uuid4

from fastapi import APIRouter, Depends
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.adapters import get_payment_provider
from app.api.deps import get_current_user
from app.core.config import Settings, get_settings
from app.core.errors import AppError, ErrorCode, error_responses
from app.core.money import format_uzs
from app.core.security import SubscriptionTier
from app.db.base import utc_now
from app.db.models.auth import User
from app.db.models.marketplace import PaymentTransaction
from app.db.models.platform import PlatformSetting
from app.db.models.subscription import PromoCode, Subscription
from app.db.session import get_db
from app.schemas.marketplace import PaymentTransactionOut
from app.schemas.subscription import (
    SubscriptionCancelIn,
    SubscriptionOut,
    SubscriptionPlanFeatureOut,
    SubscriptionPlansOut,
    SubscriptionUpgradeIn,
    SubscriptionUpgradeOut,
)

subscriptions_router = APIRouter(prefix="/api/v1/subscriptions", tags=["Subscriptions"])


@subscriptions_router.get(
    "/plans",
    response_model=SubscriptionPlansOut,
    summary="Bepul va Premium (39 000 so'm/oy) tariflari",
)
def get_subscription_plans(
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> SubscriptionPlansOut:
    """List Free and Premium tiers using live platform_settings pricing."""
    setting = db.get(PlatformSetting, 1)
    premium_uzs = (
        setting.premium_price_uzs if setting else settings.default_premium_price_uzs
    )
    return SubscriptionPlansOut(
        plans=[
            SubscriptionPlanFeatureOut(
                tier=SubscriptionTier.FREE,
                name_uz="Bepul (Free)",
                price_uzs=0,
                price_formatted=format_uzs(0),
                features_uz=[
                    "Biometrik BMR/TDEE kalkulyatori",
                    "O'zbek taomlari bazasidan qidirish",
                    "Qo'lda kaloriya va suv qaydi",
                    "1 kunlik AI ratsion (1 ta almashtirish)",
                    "Urganch hamkor oshxonalaridan buyurtma berish",
                ],
            ),
            SubscriptionPlanFeatureOut(
                tier=SubscriptionTier.PREMIUM,
                name_uz="Premium",
                price_uzs=premium_uzs,
                price_formatted=f"{format_uzs(premium_uzs)}/oy",
                features_uz=[
                    "To'liq 7 kunlik AI shaxsiy ratsionlar",
                    "Cheksiz taom almashtirish va kunni qayta tuzish",
                    "Taom suratini AI tahlil qilish (Foto AI)",
                    "Avtomatik aqlli xarid ro'yxati",
                    "Oila rejimi (porsiya va masalliq masshtablash)",
                ],
            ),
        ]
    )


@subscriptions_router.get(
    "/me",
    response_model=SubscriptionOut,
    summary="Foydalanuvchining joriy obuna holati",
    responses=error_responses(401),
)
def get_my_subscription(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> SubscriptionOut:
    """Return the user's active subscription record (or Free baseline)."""
    sub = db.scalar(
        select(Subscription)
        .where(Subscription.user_id == user.id)
        .order_by(Subscription.id.desc())
    )
    if sub is None:
        return SubscriptionOut(
            id=None,
            user_id=user.id,
            tier=SubscriptionTier(user.subscription_tier),
            status="active" if user.subscription_tier == SubscriptionTier.PREMIUM.value else "free",
            price_uzs=0,
            promo_code_used=None,
            started_at=None,
            current_period_end=None,
            cancelled_at=None,
            auto_renew=False,
        )
    return SubscriptionOut(
        id=sub.id,
        user_id=sub.user_id,
        tier=SubscriptionTier(sub.tier),
        status=sub.status,
        price_uzs=sub.price_uzs,
        promo_code_used=sub.promo_code_used,
        started_at=sub.started_at,
        current_period_end=sub.current_period_end,
        cancelled_at=sub.cancelled_at,
        auto_renew=sub.auto_renew,
    )


@subscriptions_router.post(
    "/upgrade",
    response_model=SubscriptionUpgradeOut,
    status_code=201,
    summary="Premium obunani yoqish (39 000 so'm/oy, sinov yoki promo-kod bilan)",
    responses=error_responses(401, 404, 422),
)
def upgrade_to_premium(
    payload: SubscriptionUpgradeIn,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> SubscriptionUpgradeOut:
    """Start trial or pay for Premium; immediately updates live DB user.subscription_tier."""
    setting = db.get(PlatformSetting, 1)
    base_price_uzs = (
        setting.premium_price_uzs if setting else settings.default_premium_price_uzs
    )

    charge_uzs = base_price_uzs
    period_days = 30
    sub_status = "active"
    used_promo: str | None = None

    if payload.promo_code:
        code_norm = payload.promo_code.strip().upper()
        promo = db.scalar(select(PromoCode).where(PromoCode.code == code_norm))
        if promo is None or not promo.is_active or promo.uses_count >= promo.max_uses:
            raise AppError(
                ErrorCode.VALIDATION_ERROR,
                "Promo-kod noto'g'ri yoki muddati tugagan",
                status_code=422,
            )
        promo.uses_count += 1
        used_promo = promo.code
        if promo.trial_days > 0:
            charge_uzs = 0
            period_days = promo.trial_days
            sub_status = "trialing"
        elif promo.discount_pct > 0:
            charge_uzs = (base_price_uzs * (100 - promo.discount_pct) + 50) // 100

    if payload.start_trial:
        charge_uzs = 0
        period_days = 7
        sub_status = "trialing"

    now = utc_now()
    sub = Subscription(
        user_id=user.id,
        tier=SubscriptionTier.PREMIUM.value,
        status=sub_status,
        price_uzs=charge_uzs,
        promo_code_used=used_promo,
        started_at=now,
        current_period_end=now + timedelta(days=period_days),
        auto_renew=True,
    )
    db.add(sub)
    db.flush()

    tx_out: PaymentTransactionOut | None = None
    if charge_uzs > 0:
        provider = get_payment_provider(settings)
        intent = provider.create_payment(
            order_reference=f"SUB-{sub.id}-{uuid4().hex[:6].upper()}",
            amount_uzs=charge_uzs,
            method=payload.payment_method,
        )
        tx = PaymentTransaction(
            user_id=user.id,
            subscription_id=sub.id,
            purpose="subscription",
            provider=intent.provider,
            method=intent.method.value,
            external_reference=intent.external_reference,
            amount_uzs=intent.amount_uzs,
            status=intent.status.value,
            paid_at=now if intent.status.value == "paid" else None,
        )
        db.add(tx)
        db.flush()
        tx_out = PaymentTransactionOut.model_validate(tx)

    # Live DB entitlement unlock
    user.subscription_tier = SubscriptionTier.PREMIUM.value
    db.commit()
    db.refresh(sub)

    return SubscriptionUpgradeOut(
        subscription=SubscriptionOut(
            id=sub.id,
            user_id=sub.user_id,
            tier=SubscriptionTier(sub.tier),
            status=sub.status,
            price_uzs=sub.price_uzs,
            promo_code_used=sub.promo_code_used,
            started_at=sub.started_at,
            current_period_end=sub.current_period_end,
            cancelled_at=sub.cancelled_at,
            auto_renew=sub.auto_renew,
        ),
        transaction=tx_out,
    )


@subscriptions_router.post(
    "/cancel",
    response_model=SubscriptionOut,
    summary="Premium obunani bekor qilish",
    responses=error_responses(401, 404),
)
def cancel_subscription(
    payload: SubscriptionCancelIn | None = None,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> SubscriptionOut:
    """Disable auto-renew or immediately revert subscription tier to free."""
    sub = db.scalar(
        select(Subscription)
        .where(Subscription.user_id == user.id)
        .order_by(Subscription.id.desc())
    )
    if sub is None:
        raise AppError(ErrorCode.NOT_FOUND, "Faol obuna topilmadi", status_code=404)

    now = utc_now()
    sub.auto_renew = False
    sub.cancelled_at = now
    sub.status = "cancelled"
    if payload and payload.immediate:
        user.subscription_tier = SubscriptionTier.FREE.value
        sub.tier = SubscriptionTier.FREE.value

    db.commit()
    db.refresh(sub)
    return SubscriptionOut(
        id=sub.id,
        user_id=sub.user_id,
        tier=SubscriptionTier(sub.tier),
        status=sub.status,
        price_uzs=sub.price_uzs,
        promo_code_used=sub.promo_code_used,
        started_at=sub.started_at,
        current_period_end=sub.current_period_end,
        cancelled_at=sub.cancelled_at,
        auto_renew=sub.auto_renew,
    )


@subscriptions_router.get(
    "/billing-history",
    response_model=list[PaymentTransactionOut],
    summary="Obuna to'lovlari tarixi (butun so'm)",
    responses=error_responses(401),
)
def get_billing_history(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> list[PaymentTransactionOut]:
    """List subscription payment transactions in integer UZS."""
    rows = db.scalars(
        select(PaymentTransaction)
        .where(
            PaymentTransaction.user_id == user.id,
            PaymentTransaction.purpose == "subscription",
        )
        .order_by(PaymentTransaction.id.desc())
    ).all()
    return [PaymentTransactionOut.model_validate(r) for r in rows]
