from datetime import datetime

from sqlalchemy import JSON, Boolean, DateTime, Float, ForeignKey, Integer, String, Text
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base, TimestampMixin


class DietitianProfile(TimestampMixin, Base):
    """Verified nutrition specialist offering 1-on-1 consultations and client meal plans."""

    __tablename__ = "dietitian_profiles"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), unique=True, nullable=False, index=True
    )
    full_name: Mapped[str] = mapped_column(String(120), nullable=False)
    specialty_uz: Mapped[str] = mapped_column(String(160), nullable=False)
    bio_uz: Mapped[str] = mapped_column(Text, nullable=False, default="")
    experience_years: Mapped[int] = mapped_column(Integer, nullable=False, default=5)
    consultation_price_uzs: Mapped[int] = mapped_column(Integer, nullable=False, default=120000)
    rating: Mapped[float] = mapped_column(Float, nullable=False, default=4.9)
    available_slots: Mapped[list[str]] = mapped_column(JSON, nullable=False, default=list)
    is_verified: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)


class ClientConsent(TimestampMixin, Base):
    """Explicit revocable B2C consent to share biometrics, food logs, and weight history."""

    __tablename__ = "client_consents"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    client_user_id: Mapped[int] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True
    )
    grantee_type: Mapped[str] = mapped_column(String(24), nullable=False)  # dietitian | b2b_org
    grantee_id: Mapped[int] = mapped_column(Integer, nullable=False, index=True)
    share_biometrics: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)
    share_food_logs: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)
    share_weight_logs: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)
    is_active: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True, index=True)
    granted_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    revoked_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)


class Consultation(TimestampMixin, Base):
    """Paid 1-on-1 dietitian consultation booking."""

    __tablename__ = "consultations"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    client_user_id: Mapped[int] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True
    )
    dietitian_id: Mapped[int] = mapped_column(
        ForeignKey("dietitian_profiles.id", ondelete="CASCADE"), nullable=False, index=True
    )
    scheduled_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    topic_uz: Mapped[str] = mapped_column(String(255), nullable=False)
    price_uzs: Mapped[int] = mapped_column(Integer, nullable=False)
    status: Mapped[str] = mapped_column(String(24), nullable=False, default="scheduled")
    payment_transaction_id: Mapped[int | None] = mapped_column(
        ForeignKey("payment_transactions.id", ondelete="SET NULL"), nullable=True
    )
    notes_uz: Mapped[str | None] = mapped_column(String(500), nullable=True)


class B2BOrganization(TimestampMixin, Base):
    """Corporate lunch organizer or fitness club managing B2B seats & bulk orders."""

    __tablename__ = "b2b_organizations"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    owner_user_id: Mapped[int] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), unique=True, nullable=False, index=True
    )
    name_uz: Mapped[str] = mapped_column(String(160), nullable=False)
    org_type: Mapped[str] = mapped_column(String(24), nullable=False, default="corporate")
    city: Mapped[str] = mapped_column(String(80), nullable=False, default="Urganch")
    delivery_zone_id: Mapped[int | None] = mapped_column(
        ForeignKey("delivery_zones.id", ondelete="SET NULL"), nullable=True
    )
    delivery_address_uz: Mapped[str] = mapped_column(String(255), nullable=False)
    package_name_uz: Mapped[str] = mapped_column(
        String(120), nullable=False, default="Korporativ Standart (20 o'rin)"
    )
    seats_limit: Mapped[int] = mapped_column(Integer, nullable=False, default=20)
    monthly_package_uzs: Mapped[int] = mapped_column(Integer, nullable=False, default=1800000)
    is_active: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)


class B2BMember(TimestampMixin, Base):
    """Employee or fitness club member belonging to a B2B organization."""

    __tablename__ = "b2b_members"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    organization_id: Mapped[int] = mapped_column(
        ForeignKey("b2b_organizations.id", ondelete="CASCADE"), nullable=False, index=True
    )
    linked_user_id: Mapped[int | None] = mapped_column(
        ForeignKey("users.id", ondelete="SET NULL"), nullable=True, index=True
    )
    full_name: Mapped[str] = mapped_column(String(120), nullable=False)
    phone_e164: Mapped[str | None] = mapped_column(String(20), nullable=True)
    email: Mapped[str | None] = mapped_column(String(255), nullable=True)
    daily_budget_uzs: Mapped[int] = mapped_column(Integer, nullable=False, default=35000)
    target_kcal: Mapped[int] = mapped_column(Integer, nullable=False, default=2000)
    is_active: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)


class BulkOrderSchedule(TimestampMixin, Base):
    """Recurring or bulk corporate lunch order schedule."""

    __tablename__ = "bulk_order_schedules"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    organization_id: Mapped[int] = mapped_column(
        ForeignKey("b2b_organizations.id", ondelete="CASCADE"), nullable=False, index=True
    )
    kitchen_id: Mapped[int] = mapped_column(
        ForeignKey("partner_kitchens.id", ondelete="RESTRICT"), nullable=False
    )
    delivery_zone_id: Mapped[int] = mapped_column(
        ForeignKey("delivery_zones.id", ondelete="RESTRICT"), nullable=False
    )
    delivery_address_uz: Mapped[str] = mapped_column(String(255), nullable=False)
    delivery_slot: Mapped[str] = mapped_column(String(24), nullable=False, default="lunch")
    schedule_frequency: Mapped[str] = mapped_column(
        String(24), nullable=False, default="daily_weekdays"
    )
    headcount: Mapped[int] = mapped_column(Integer, nullable=False, default=5)
    menu_item_ids: Mapped[list[int]] = mapped_column(JSON, nullable=False, default=list)
    per_order_total_uzs: Mapped[int] = mapped_column(Integer, nullable=False)
    status: Mapped[str] = mapped_column(String(24), nullable=False, default="active")
    last_order_id: Mapped[int | None] = mapped_column(
        ForeignKey("orders.id", ondelete="SET NULL"), nullable=True
    )
