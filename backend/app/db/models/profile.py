from datetime import date, datetime

from sqlalchemy import JSON, Date, DateTime, Float, ForeignKey, Integer, String, Text
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base, TimestampMixin, utc_now


class UserProfile(TimestampMixin, Base):
    """Biometric onboarding profile and calculated/overridden nutrition targets (metric units)."""

    __tablename__ = "user_profiles"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), unique=True, nullable=False, index=True
    )
    age: Mapped[int] = mapped_column(Integer, nullable=False)
    gender: Mapped[str] = mapped_column(String(16), nullable=False)
    height_cm: Mapped[float] = mapped_column(Float, nullable=False)
    current_weight_kg: Mapped[float] = mapped_column(Float, nullable=False)
    target_weight_kg: Mapped[float] = mapped_column(Float, nullable=False)
    activity_level: Mapped[str] = mapped_column(String(32), nullable=False)
    goal: Mapped[str] = mapped_column(String(24), nullable=False)
    meals_per_day: Mapped[int] = mapped_column(Integer, nullable=False, default=3)

    dietary_restrictions: Mapped[list[str]] = mapped_column(JSON, nullable=False, default=list)
    allergies: Mapped[list[str]] = mapped_column(JSON, nullable=False, default=list)
    disliked_foods: Mapped[list[str]] = mapped_column(JSON, nullable=False, default=list)
    home_cooking_habit: Mapped[str] = mapped_column(String(32), nullable=False, default="balanced")
    budget_level: Mapped[str] = mapped_column(String(32), nullable=False, default="standard")
    household_size: Mapped[int] = mapped_column(Integer, nullable=False, default=1)
    delivery_zone_id: Mapped[int | None] = mapped_column(
        ForeignKey("delivery_zones.id", ondelete="SET NULL"), nullable=True
    )
    health_conditions: Mapped[list[str]] = mapped_column(JSON, nullable=False, default=list)
    medications: Mapped[str] = mapped_column(String(500), nullable=False, default="")
    health_notes: Mapped[str] = mapped_column(Text, nullable=False, default="")

    # Calculated Mifflin-St Jeor values
    bmr_kcal: Mapped[int] = mapped_column(Integer, nullable=False)
    tdee_kcal: Mapped[int] = mapped_column(Integer, nullable=False)
    calculated_target_kcal: Mapped[int] = mapped_column(Integer, nullable=False)
    calculated_protein_g: Mapped[int] = mapped_column(Integer, nullable=False)
    calculated_fat_g: Mapped[int] = mapped_column(Integer, nullable=False)
    calculated_carbs_g: Mapped[int] = mapped_column(Integer, nullable=False)
    calculated_water_ml: Mapped[int] = mapped_column(Integer, nullable=False)

    # Optional manual overrides
    manual_target_kcal: Mapped[int | None] = mapped_column(Integer, nullable=True)
    manual_protein_g: Mapped[int | None] = mapped_column(Integer, nullable=True)
    manual_fat_g: Mapped[int | None] = mapped_column(Integer, nullable=True)
    manual_carbs_g: Mapped[int | None] = mapped_column(Integer, nullable=True)
    manual_water_ml: Mapped[int | None] = mapped_column(Integer, nullable=True)


class WeightLog(TimestampMixin, Base):
    """Daily or periodic metric weight tracking entry (kg)."""

    __tablename__ = "weight_logs"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True
    )
    weight_kg: Mapped[float] = mapped_column(Float, nullable=False)
    logged_date: Mapped[date] = mapped_column(Date, nullable=False, index=True)
    note: Mapped[str | None] = mapped_column(String(255), nullable=True)


class WaterLog(TimestampMixin, Base):
    """Metric water intake log entry (ml)."""

    __tablename__ = "water_logs"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True
    )
    amount_ml: Mapped[int] = mapped_column(Integer, nullable=False)
    logged_date: Mapped[date] = mapped_column(Date, nullable=False, index=True)
    logged_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, nullable=False
    )


class BodyMetricSnapshot(TimestampMixin, Base):
    """Audit timeline of user body-metric updates and resulting target shifts."""

    __tablename__ = "body_metric_snapshots"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True
    )
    logged_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, nullable=False, index=True
    )
    age: Mapped[int | None] = mapped_column(Integer, nullable=True)
    height_cm: Mapped[float | None] = mapped_column(Float, nullable=True)
    weight_kg: Mapped[float | None] = mapped_column(Float, nullable=True)
    target_weight_kg: Mapped[float | None] = mapped_column(Float, nullable=True)
    goal: Mapped[str | None] = mapped_column(String(24), nullable=True)
    household_size: Mapped[int | None] = mapped_column(Integer, nullable=True)
    calculated_target_kcal: Mapped[int | None] = mapped_column(Integer, nullable=True)
    changed_fields: Mapped[list[str]] = mapped_column(JSON, nullable=False, default=list)
    previous: Mapped[dict[str, object]] = mapped_column(JSON, nullable=False, default=dict)
