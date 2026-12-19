from datetime import date, datetime
from typing import Literal

from pydantic import BaseModel, ConfigDict, Field, model_validator

MealSlotType = Literal["nonushta", "tushlik", "kechki_ovqat", "tamaddi"]


class ManualFoodLogIn(BaseModel):
    """Log food manually by dish_id, custom_recipe_id, or direct macro entry."""

    logged_date: date | None = None
    meal_slot: MealSlotType = "tushlik"
    dish_id: int | None = None
    custom_recipe_id: int | None = None
    weight_g: float | None = Field(default=None, gt=0, le=5000)
    portion_multiplier: float | None = Field(default=None, gt=0, le=10)

    # Quick custom macro mode (when neither dish_id nor custom_recipe_id is supplied)
    title_uz: str | None = Field(default=None, min_length=2, max_length=160)
    kcal: int | None = Field(default=None, ge=0, le=5000)
    protein_g: float | None = Field(default=None, ge=0, le=300)
    fat_g: float | None = Field(default=None, ge=0, le=300)
    carbs_g: float | None = Field(default=None, ge=0, le=500)
    fiber_g: float = Field(default=0.0, ge=0, le=100)
    notes: str | None = Field(default=None, max_length=255)

    @model_validator(mode="after")
    def _validate_source(self) -> "ManualFoodLogIn":
        if self.dish_id is not None or self.custom_recipe_id is not None:
            return self
        if not self.title_uz or self.kcal is None:
            raise ValueError(
                "dish_id, custom_recipe_id yoki tezkor kiritish (title_uz va kcal) kerak"
            )
        return self


class FromPlanLogIn(BaseModel):
    """Optional overrides when marking a planned meal item as eaten."""

    logged_date: date | None = None
    portion_multiplier: float = Field(default=1.0, gt=0, le=5)


class FoodLogUpdateIn(BaseModel):
    """Edit logged portion weight or macros."""

    weight_g: float | None = Field(default=None, gt=0, le=5000)
    kcal: int | None = Field(default=None, ge=0, le=5000)
    protein_g: float | None = Field(default=None, ge=0, le=300)
    fat_g: float | None = Field(default=None, ge=0, le=300)
    carbs_g: float | None = Field(default=None, ge=0, le=500)
    meal_slot: MealSlotType | None = None
    notes: str | None = Field(default=None, max_length=255)


class FoodLogOut(BaseModel):
    """Recorded food diary entry."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    user_id: int
    logged_date: date
    logged_at: datetime
    meal_slot: str
    source_type: str
    dish_id: int | None
    custom_recipe_id: int | None
    meal_plan_item_id: int | None
    photo_analysis_id: int | None
    order_id: int | None
    title_uz: str
    weight_g: float
    portion_multiplier: float
    kcal: int
    protein_g: float
    fat_g: float
    carbs_g: float
    fiber_g: float
    is_favorite: bool
    notes: str | None


class MealSlotSummaryOut(BaseModel):
    """Grouped daily entries for one meal slot."""

    meal_slot: str
    label_uz: str
    total_kcal: int
    total_protein_g: float
    total_fat_g: float
    total_carbs_g: float
    entries: list[FoodLogOut]


class DailyDiaryDashboardOut(BaseModel):
    """Daily calorie, macro, water, and meal-slot breakdown dashboard."""

    logged_date: date
    target_kcal: int
    target_protein_g: int
    target_fat_g: int
    target_carbs_g: int
    target_water_ml: int

    consumed_kcal: int
    consumed_protein_g: float
    consumed_fat_g: float
    consumed_carbs_g: float
    consumed_water_ml: int

    remaining_kcal: int
    remaining_protein_g: float
    remaining_fat_g: float
    remaining_carbs_g: float
    remaining_water_ml: int

    slots: list[MealSlotSummaryOut]


class RecentsFavoritesOut(BaseModel):
    """Recent and favorite logged items for quick re-entry."""

    favorites: list[FoodLogOut]
    recents: list[FoodLogOut]


class CalendarDayEntryOut(BaseModel):
    """Single day cell in the calorie/macro calendar view."""

    logged_date: date
    consumed_kcal: int
    target_kcal: int
    protein_g: float
    fat_g: float
    carbs_g: float
    adherence_pct: float
    status: Literal["empty", "under", "on_target", "over"]


class DiaryCalendarOut(BaseModel):
    """Monthly calendar view of daily consumption & adherence."""

    month: str
    days: list[CalendarDayEntryOut]


class AdherenceStatsOut(BaseModel):
    """Weekly or monthly nutrition adherence summary."""

    period: Literal["week", "month"]
    start_date: date
    end_date: date
    days_in_period: int
    days_logged: int
    days_on_target: int
    adherence_rate_pct: float
    avg_kcal: int
    avg_protein_g: float
    avg_fat_g: float
    avg_carbs_g: float
    target_kcal: int
