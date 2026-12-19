from datetime import date

from sqlalchemy import Boolean, Date, Float, ForeignKey, Integer, String
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.db.base import Base, TimestampMixin


class MealPlan(TimestampMixin, Base):
    """1-day or 7-day personalized Uzbek meal plan with Family Mode multiplier."""

    __tablename__ = "meal_plans"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True
    )
    title_uz: Mapped[str] = mapped_column(String(160), nullable=False)
    days_count: Mapped[int] = mapped_column(Integer, nullable=False, default=1)
    start_date: Mapped[date] = mapped_column(Date, nullable=False)
    target_kcal: Mapped[int] = mapped_column(Integer, nullable=False)
    target_protein_g: Mapped[int] = mapped_column(Integer, nullable=False)
    target_fat_g: Mapped[int] = mapped_column(Integer, nullable=False)
    target_carbs_g: Mapped[int] = mapped_column(Integer, nullable=False)
    tolerance_pct: Mapped[int] = mapped_column(Integer, nullable=False, default=5)
    household_multiplier: Mapped[float] = mapped_column(Float, nullable=False, default=1.0)
    swaps_used: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    provider: Mapped[str] = mapped_column(String(32), nullable=False, default="mock")
    source: Mapped[str] = mapped_column(String(24), nullable=False, default="ai")
    is_active: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True, index=True)

    days: Mapped[list["MealPlanDay"]] = relationship(
        back_populates="meal_plan",
        cascade="all, delete-orphan",
        order_by="MealPlanDay.day_index",
    )
    grocery_items: Mapped[list["GroceryListItem"]] = relationship(
        back_populates="meal_plan",
        cascade="all, delete-orphan",
        order_by="GroceryListItem.id",
    )


class MealPlanDay(TimestampMixin, Base):
    """Single day inside a meal plan with aggregated kcal/macros."""

    __tablename__ = "meal_plan_days"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    meal_plan_id: Mapped[int] = mapped_column(
        ForeignKey("meal_plans.id", ondelete="CASCADE"), nullable=False, index=True
    )
    day_index: Mapped[int] = mapped_column(Integer, nullable=False)
    plan_date: Mapped[date] = mapped_column(Date, nullable=False)
    total_kcal: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    total_protein_g: Mapped[float] = mapped_column(Float, nullable=False, default=0.0)
    total_fat_g: Mapped[float] = mapped_column(Float, nullable=False, default=0.0)
    total_carbs_g: Mapped[float] = mapped_column(Float, nullable=False, default=0.0)

    meal_plan: Mapped[MealPlan] = relationship(back_populates="days")
    items: Mapped[list["MealPlanItem"]] = relationship(
        back_populates="meal_plan_day",
        cascade="all, delete-orphan",
        order_by="MealPlanItem.sort_order",
    )


class MealPlanItem(TimestampMixin, Base):
    """Single planned meal slot bound to a real catalog dish_id and scaled metric weight_g."""

    __tablename__ = "meal_plan_items"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    meal_plan_day_id: Mapped[int] = mapped_column(
        ForeignKey("meal_plan_days.id", ondelete="CASCADE"), nullable=False, index=True
    )
    meal_slot: Mapped[str] = mapped_column(String(24), nullable=False)
    dish_id: Mapped[int] = mapped_column(
        ForeignKey("dishes.id", ondelete="RESTRICT"), nullable=False
    )
    dish_variant_id: Mapped[int | None] = mapped_column(
        ForeignKey("dish_variants.id", ondelete="SET NULL"), nullable=True
    )
    weight_g: Mapped[int] = mapped_column(Integer, nullable=False)
    kcal: Mapped[int] = mapped_column(Integer, nullable=False)
    protein_g: Mapped[float] = mapped_column(Float, nullable=False)
    fat_g: Mapped[float] = mapped_column(Float, nullable=False)
    carbs_g: Mapped[float] = mapped_column(Float, nullable=False)
    fulfillment_mode: Mapped[str] = mapped_column(String(24), nullable=False, default="home_cook")
    is_logged: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    sort_order: Mapped[int] = mapped_column(Integer, nullable=False, default=0)

    meal_plan_day: Mapped[MealPlanDay] = relationship(back_populates="items")


class GroceryListItem(TimestampMixin, Base):
    """Deduplicated grocery item aggregated from home_cook plan meals."""

    __tablename__ = "grocery_list_items"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    meal_plan_id: Mapped[int] = mapped_column(
        ForeignKey("meal_plans.id", ondelete="CASCADE"), nullable=False, index=True
    )
    ingredient_id: Mapped[int | None] = mapped_column(
        ForeignKey("ingredients.id", ondelete="SET NULL"), nullable=True
    )
    ingredient_name_uz: Mapped[str] = mapped_column(String(140), nullable=False)
    unit: Mapped[str] = mapped_column(String(16), nullable=False, default="g")
    base_quantity: Mapped[float] = mapped_column(Float, nullable=False)
    scaled_quantity: Mapped[float] = mapped_column(Float, nullable=False)
    is_checked: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)

    meal_plan: Mapped[MealPlan] = relationship(back_populates="grocery_items")
