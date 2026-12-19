from datetime import timedelta

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.config import Settings, get_settings
from app.core.security import SubscriptionTier, UserRole, hash_secret_value, verify_secret_value
from app.db.base import utc_now
from app.db.models.auth import User
from app.db.models.marketplace import PaymentTransaction
from app.db.models.platform import DeliveryZone
from app.db.models.portals import (
    B2BMember,
    B2BOrganization,
    ClientConsent,
    Consultation,
    DietitianProfile,
)
from app.db.models.subscription import Subscription


def seed_portals_and_analytics_baseline(db: Session, settings: Settings | None = None) -> None:
    """Idempotently seed 2 verified dietitians, 1 B2B org with roster, and baseline subscription/consultation."""
    cfg = settings or get_settings()
    # 1. Seed 2 verified Dietitian users & profiles
    diet_specs = (
        (
            "+998900000005",
            "dietitian1@nutriai.uz",
            "Dr. Dilnoza Karimova",
            "Vazn nazorati va metabolik ovqatlanish",
            "Toshkent tibbiyot akademiyasi bitiruvchisi, Xorazm hududida 7 yillik tajribaga ega dietolog.",
            7,
            120000,
        ),
        (
            "+998900000006",
            "dietitian2@nutriai.uz",
            "Dr. Bobur Matyoqubov",
            "Sport ovqatlanishi va milliy ratsionlar",
            "Sportchilar va band mutaxassislar uchun o'zbek taomlari asosida shaxsiy menyular tuzuvchi mutaxassis.",
            5,
            150000,
        ),
    )

    seeded_dietitians: list[DietitianProfile] = []
    for phone, email, name, spec, bio, exp_yrs, price_uzs in diet_specs:
        user = db.scalar(select(User).where(User.phone_e164 == phone))
        if user is None:
            user = User(
                phone_e164=phone,
                email=email,
                full_name=name,
                password_hash=hash_secret_value(cfg.demo_password),
                role=UserRole.DIETITIAN.value,
                subscription_tier=SubscriptionTier.PREMIUM.value,
                is_active=True,
            )
            db.add(user)
            db.flush()
        elif not user.password_hash or not verify_secret_value(
            cfg.demo_password, user.password_hash
        ):
            user.password_hash = hash_secret_value(cfg.demo_password)

        prof = db.scalar(select(DietitianProfile).where(DietitianProfile.user_id == user.id))
        if prof is None:
            prof = DietitianProfile(
                user_id=user.id,
                full_name=name,
                specialty_uz=spec,
                bio_uz=bio,
                experience_years=exp_yrs,
                consultation_price_uzs=price_uzs,
                rating=4.9,
                available_slots=["10:00", "14:00", "17:00"],
                is_verified=True,
            )
            db.add(prof)
            db.flush()
        seeded_dietitians.append(prof)

    # 2. Seed 1 B2B Corporate / Fitness Organization + Member Roster
    b2b_user = db.scalar(select(User).where(User.phone_e164 == "+998900000007"))
    if b2b_user is None:
        b2b_user = User(
            phone_e164="+998900000007",
            email="b2b@nutriai.uz",
            full_name="Xorazm Tech Hub & FitClub",
            password_hash=hash_secret_value(cfg.demo_password),
            role=UserRole.B2B.value,
            subscription_tier=SubscriptionTier.PREMIUM.value,
            is_active=True,
        )
        db.add(b2b_user)
        db.flush()
    elif not b2b_user.password_hash or not verify_secret_value(
        cfg.demo_password, b2b_user.password_hash
    ):
        b2b_user.password_hash = hash_secret_value(cfg.demo_password)

    default_zone = db.scalar(select(DeliveryZone).order_by(DeliveryZone.id.asc()).limit(1))
    org = db.scalar(select(B2BOrganization).where(B2BOrganization.owner_user_id == b2b_user.id))
    if org is None:
        org = B2BOrganization(
            owner_user_id=b2b_user.id,
            name_uz="Xorazm Tech Hub & FitClub",
            org_type="corporate",
            city="Urganch",
            delivery_zone_id=default_zone.id if default_zone else None,
            delivery_address_uz="Urganch sh., IT Park ko'chasi 1",
            package_name_uz="Korporativ Standart (20 o'rin)",
            seats_limit=20,
            monthly_package_uzs=1800000,
            is_active=True,
        )
        db.add(org)
        db.flush()

        free_user = db.scalar(select(User).where(User.phone_e164 == "+998900000002"))
        prem_user = db.scalar(select(User).where(User.phone_e164 == "+998900000003"))
        roster = (
            ("Aziza Rahmonova", "+998900000002", "free@nutriai.uz", 35000, 1800, free_user.id if free_user else None),
            ("Sardor Bekchanov", "+998900000003", "premium@nutriai.uz", 42000, 2300, prem_user.id if prem_user else None),
            ("Kamola Jumaniyozova", "+998911112233", "kamola@xorazmtech.uz", 35000, 1900, None),
            ("Javohir Olimov", "+998914445566", "javohir@xorazmtech.uz", 40000, 2400, None),
        )
        for name, phone, email, budget, kcal, linked_id in roster:
            db.add(
                B2BMember(
                    organization_id=org.id,
                    linked_user_id=linked_id,
                    full_name=name,
                    phone_e164=phone,
                    email=email,
                    daily_budget_uzs=budget,
                    target_kcal=kcal,
                )
            )

    # 3. Ensure demo Premium user has a Subscription + sample Consultation for MRR analytics
    prem_user = db.scalar(select(User).where(User.phone_e164 == "+998900000003"))
    if prem_user is not None:
        now = utc_now()
        if db.scalar(select(Subscription).where(Subscription.user_id == prem_user.id)) is None:
            sub = Subscription(
                user_id=prem_user.id,
                tier=SubscriptionTier.PREMIUM.value,
                status="active",
                price_uzs=39000,
                started_at=now - timedelta(days=5),
                current_period_end=now + timedelta(days=25),
                auto_renew=True,
            )
            db.add(sub)
            db.flush()
            db.add(
                PaymentTransaction(
                    user_id=prem_user.id,
                    subscription_id=sub.id,
                    purpose="subscription",
                    provider="mock",
                    method="payme",
                    external_reference="mock-payme-SEED-SUB-001",
                    amount_uzs=39000,
                    status="paid",
                    paid_at=now - timedelta(days=5),
                )
            )

        if seeded_dietitians and db.scalar(select(Consultation.id).limit(1)) is None:
            diet0 = seeded_dietitians[0]
            tx = PaymentTransaction(
                user_id=prem_user.id,
                purpose="consultation",
                provider="mock",
                method="click",
                external_reference="mock-click-SEED-CONS-001",
                amount_uzs=diet0.consultation_price_uzs,
                status="paid",
                paid_at=now - timedelta(days=2),
            )
            db.add(tx)
            db.flush()
            db.add(
                Consultation(
                    client_user_id=prem_user.id,
                    dietitian_id=diet0.id,
                    scheduled_at=now + timedelta(days=2),
                    topic_uz="Haftalik o'zbekcha ratsionni optimallashtirish",
                    price_uzs=diet0.consultation_price_uzs,
                    status="scheduled",
                    payment_transaction_id=tx.id,
                )
            )
            db.add(
                ClientConsent(
                    client_user_id=prem_user.id,
                    grantee_type="dietitian",
                    grantee_id=diet0.id,
                    share_biometrics=True,
                    share_food_logs=True,
                    share_weight_logs=True,
                    is_active=True,
                    granted_at=now - timedelta(days=2),
                )
            )

    db.commit()
