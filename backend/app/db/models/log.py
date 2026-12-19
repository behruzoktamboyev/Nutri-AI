from datetime import date, datetime

from sqlalchemy import Boolean, Date, DateTime, Float, ForeignKey, Integer, String
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base, TimestampMixin, utc_now


class FoodLog(TimestampMixin, Base):
    """Daily calorie and macro diary entry across planned, manual, AI photo, and order sources."""

    __tablename__ = "food_logs"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True
    )
    logged_date: Mapped[date] = mapped_column(Date, nullable=False, index=True)
    logged_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=utc_now, nullable=False
    )
    meal_slot: Mapped[str] = mapped_column(String(24), nullable=False, index=True)
    source_type: Mapped[str] = mapped_column(String(24), nullable=False, default="manual_dish")

    dish_id: Mapped[int | None] = mapped_column(
        ForeignKey("dishes.id", ondelete="SET NULL"), nullable=True
    )
    custom_recipe_id: Mapped[int | None] = mapped_column(
        ForeignKey("custom_recipes.id", ondelete="SET NULL"), nullable=True
    )
    meal_plan_item_id: Mapped[int | None] = mapped_column(
        ForeignKey("meal_plan_items.id", ondelete="SET NULL"), nullable=True, index=True
    )
    photo_analysis_id: Mapped[int | None] = mapped_column(Integer, nullable=True, index=True)
    order_id: Mapped[int | None] = mapped_column(Integer, nullable=True, index=True)

    title_uz: Mapped[str] = mapped_column(String(160), nullable=False)
    weight_g: Mapped[float] = mapped_column(Float, nullable=False)
    portion_multiplier: Mapped[float] = mapped_column(Float, nullable=False, default=1.0)
    kcal: Mapped[int] = mapped_column(Integer, nullable=False)
    protein_g: Mapped[float] = mapped_column(Float, nullable=False)
    fat_g: Mapped[float] = mapped_column(Float, nullable=False)
    carbs_g: Mapped[float] = mapped_column(Float, nullable=False)
    fiber_g: Mapped[float] = mapped_column(Float, nullable=False, default=0.0)
    is_favorite: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False, index=True)
    notes: Mapped[str | None] = mapped_column(String(255), nullable=True)
