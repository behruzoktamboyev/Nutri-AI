from sqlalchemy import Boolean, Integer, String, UniqueConstraint, select
from sqlalchemy.orm import Mapped, Session, mapped_column

from app.core.config import Settings
from app.db.base import Base, TimestampMixin


class DeliveryZone(TimestampMixin, Base):
    """Configurable geographic delivery zone entity (seeded for Urganch, never hardcoded)."""

    __tablename__ = "delivery_zones"
    __table_args__ = (UniqueConstraint("city", "slug", name="uq_delivery_zone_city_slug"),)

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    city: Mapped[str] = mapped_column(String(80), nullable=False, index=True)
    name: Mapped[str] = mapped_column(String(120), nullable=False)
    slug: Mapped[str] = mapped_column(String(120), nullable=False)
    delivery_fee_uzs: Mapped[int] = mapped_column(Integer, nullable=False, default=10000)
    estimated_minutes: Mapped[int] = mapped_column(Integer, nullable=False, default=35)
    is_active: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)


class PlatformSetting(TimestampMixin, Base):
    """Singleton-style platform configuration stored in DB for admin updates."""

    __tablename__ = "platform_settings"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, default=1)
    default_city: Mapped[str] = mapped_column(String(80), nullable=False, default="Urganch")
    premium_price_uzs: Mapped[int] = mapped_column(Integer, nullable=False, default=39000)
    default_commission_bps: Mapped[int] = mapped_column(Integer, nullable=False, default=1300)
    pilot_invite_only: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)


DEFAULT_URGANCH_ZONES: tuple[dict[str, object], ...] = (
    {
        "city": "Urganch",
        "name": "Urganch Markaz",
        "slug": "urganch-markaz",
        "delivery_fee_uzs": 8000,
        "estimated_minutes": 30,
    },
    {
        "city": "Urganch",
        "name": "Al-Xorazmiy shaharchasi",
        "slug": "al-xorazmiy",
        "delivery_fee_uzs": 10000,
        "estimated_minutes": 35,
    },
    {
        "city": "Urganch",
        "name": "UrDU va Talabalar hududi",
        "slug": "urdu-hududi",
        "delivery_fee_uzs": 9000,
        "estimated_minutes": 30,
    },
    {
        "city": "Urganch",
        "name": "G'aybu va Janubiy Urganch",
        "slug": "gaybu-janubiy",
        "delivery_fee_uzs": 12000,
        "estimated_minutes": 40,
    },
)


def seed_platform_defaults(db: Session, settings: Settings) -> None:
    """Idempotently seed default platform settings and Urganch delivery zones."""
    existing_setting = db.get(PlatformSetting, 1)
    if existing_setting is None:
        db.add(
            PlatformSetting(
                id=1,
                default_city=settings.default_city,
                premium_price_uzs=settings.default_premium_price_uzs,
                default_commission_bps=settings.default_commission_bps,
                pilot_invite_only=settings.pilot_invite_only,
            )
        )

    existing_slugs = set(
        db.scalars(
            select(DeliveryZone.slug).where(DeliveryZone.city == settings.default_city)
        ).all()
    )
    for zone_data in DEFAULT_URGANCH_ZONES:
        if zone_data["slug"] not in existing_slugs:
            db.add(DeliveryZone(**zone_data))

    db.commit()
