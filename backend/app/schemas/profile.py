from datetime import date, datetime
from typing import Literal

from pydantic import BaseModel, ConfigDict, Field

from app.services.nutrition import ActivityLevel, Gender, NutritionGoal


class ProfileUpsertIn(BaseModel):
    """Onboarding biometrics and lifestyle preferences (metric units)."""

    age: int = Field(ge=14, le=100)
    gender: Gender
    height_cm: float = Field(ge=100.0, le=250.0)
    current_weight_kg: float = Field(ge=30.0, le=300.0)
    target_weight_kg: float = Field(ge=30.0, le=300.0)
    activity_level: ActivityLevel = ActivityLevel.MODERATE
    goal: NutritionGoal
    meals_per_day: int = Field(default=3, ge=2, le=6)

    dietary_restrictions: list[str] = Field(default_factory=list)
    allergies: list[str] = Field(default_factory=list)
    disliked_foods: list[str] = Field(default_factory=list)
    home_cooking_habit: Literal["mostly_home", "balanced", "mostly_order"] = "balanced"
    budget_level: Literal["economy", "standard", "flexible"] = "standard"
    household_size: int = Field(default=1, ge=1, le=20)
    delivery_zone_id: int | None = None
    health_conditions: list[str] = Field(default_factory=list)
    medications: str = Field(default="", max_length=500)
    health_notes: str = Field(default="", max_length=2000)


class TargetOverrideIn(BaseModel):
    """Manual override or reset for daily calorie, macro, and water targets."""

    manual_target_kcal: int | None = Field(default=None, ge=900, le=6000)
    manual_protein_g: int | None = Field(default=None, ge=20, le=400)
    manual_fat_g: int | None = Field(default=None, ge=15, le=250)
    manual_carbs_g: int | None = Field(default=None, ge=20, le=700)
    manual_water_ml: int | None = Field(default=None, ge=500, le=8000)
    clear_overrides: bool = False


class ProfileOut(BaseModel):
    """Biometric profile with both Mifflin-St Jeor calculated and effective targets."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    user_id: int
    age: int
    gender: Gender
    height_cm: float
    current_weight_kg: float
    target_weight_kg: float
    activity_level: ActivityLevel
    goal: NutritionGoal
    meals_per_day: int

    dietary_restrictions: list[str]
    allergies: list[str]
    disliked_foods: list[str]
    home_cooking_habit: str
    budget_level: str
    household_size: int
    delivery_zone_id: int | None
    health_conditions: list[str] = Field(default_factory=list)
    medications: str = ""
    health_notes: str = ""

    bmr_kcal: int
    tdee_kcal: int
    calculated_target_kcal: int
    calculated_protein_g: int
    calculated_fat_g: int
    calculated_carbs_g: int
    calculated_water_ml: int

    manual_target_kcal: int | None
    manual_protein_g: int | None
    manual_fat_g: int | None
    manual_carbs_g: int | None
    manual_water_ml: int | None

    effective_target_kcal: int
    effective_protein_g: int
    effective_fat_g: int
    effective_carbs_g: int
    effective_water_ml: int


class WeightLogIn(BaseModel):
    """Create a metric weight log entry (kg)."""

    weight_kg: float = Field(ge=30.0, le=300.0)
    logged_date: date | None = None
    note: str | None = Field(default=None, max_length=255)


class WeightLogOut(BaseModel):
    """Recorded weight entry."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    weight_kg: float
    logged_date: date
    note: str | None
    created_at: datetime


class WaterLogIn(BaseModel):
    """Log metric water consumption (ml)."""

    amount_ml: int = Field(gt=0, le=5000)
    logged_date: date | None = None


class WaterLogOut(BaseModel):
    """Recorded water entry."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    amount_ml: int
    logged_date: date
    logged_at: datetime


class WaterDailySummaryOut(BaseModel):
    """Daily water intake summary vs metric target."""

    logged_date: date
    total_ml: int
    target_ml: int
    remaining_ml: int
    entries: list[WaterLogOut]


class ProfileProgressOut(BaseModel):
    """Weight trend, goal delta, water progress, and active logging streak."""

    current_weight_kg: float
    start_weight_kg: float
    target_weight_kg: float
    weight_change_kg: float
    remaining_to_goal_kg: float
    today_water_ml: int
    target_water_ml: int
    streak_days: int
    weight_history: list[WeightLogOut]


class BodyMetricSnapshotOut(BaseModel):
    """Single body-metric change snapshot for timeline display."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    logged_at: datetime
    weight_kg: float | None = None
    height_cm: float | None = None
    age: int | None = None
    goal: str | None = None
    target_weight_kg: float | None = None
    household_size: int | None = None
    calculated_target_kcal: int | None = None
    changed_fields: list[str] = Field(default_factory=list)
    previous: dict[str, object] = Field(default_factory=dict)
