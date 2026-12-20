from datetime import date, datetime
from typing import Literal

from pydantic import BaseModel, ConfigDict, Field


class MealPlanGenerateIn(BaseModel):
    """Generate a 1-day (Free/Premium) or 7-day (Premium) Uzbek meal plan."""

    days: Literal[1, 7] = 1
    start_date: date | None = None
    household_multiplier: float = Field(default=1.0, ge=1.0, le=10.0)
    default_mode: Literal["home_cook", "partner_order"] = "home_cook"


class MealSwapIn(BaseModel):
    """Optional preferred dish_id for swapping a single planned meal."""

    preferred_dish_id: int | None = None


class MealModeUpdateIn(BaseModel):
    """Toggle a planned meal between home cooking and partner kitchen ordering."""

    fulfillment_mode: Literal["home_cook", "partner_order"]


class FamilyModeUpdateIn(BaseModel):
    """Update household multiplier for Family Mode portion & grocery scaling."""

    household_multiplier: float = Field(ge=1.0, le=10.0)


class GroceryItemCheckIn(BaseModel):
    """Toggle check-off state on a grocery list item."""

    is_checked: bool


class ScaledRecipeIngredientOut(BaseModel):
    """Ingredient weight scaled to the planned portion and household multiplier."""

    ingredient_name_uz: str
    single_portion_weight_g: float
    family_scaled_weight_g: float


class MealPlanItemOut(BaseModel):
    """Single meal slot in a personalized plan."""

    id: int
    meal_slot: str
    dish_id: int
    dish_name_uz: str
    dish_category: str
    dish_variant_id: int | None
    weight_g: int
    kcal: int
    protein_g: float
    fat_g: float
    carbs_g: float
    fulfillment_mode: str
    is_logged: bool
    recipe_steps_uz: list[str]
    scaled_ingredients: list[ScaledRecipeIngredientOut]


class MealPlanDayOut(BaseModel):
    """Single day in a meal plan with total kcal/macros."""

    id: int
    day_index: int
    plan_date: date
    total_kcal: int
    total_protein_g: float
    total_fat_g: float
    total_carbs_g: float
    items: list[MealPlanItemOut]
    grouped_meals: dict[str, list[MealPlanItemOut]] = Field(default_factory=dict)


class GroceryListItemOut(BaseModel):
    """Auto-aggregated grocery item from home_cook meals."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    ingredient_id: int | None
    ingredient_name_uz: str
    unit: str
    base_quantity: float
    scaled_quantity: float
    is_checked: bool
    image_url: str | None = None


class MealPlanOut(BaseModel):
    """Complete 1-day or 7-day meal plan response."""

    id: int
    user_id: int
    title_uz: str
    days_count: int
    start_date: date
    target_kcal: int
    target_protein_g: int
    target_fat_g: int
    target_carbs_g: int
    tolerance_pct: int
    household_multiplier: float
    swaps_used: int
    provider: str
    source: str
    is_active: bool
    created_at: datetime
    days: list[MealPlanDayOut]
    grocery_items: list[GroceryListItemOut]
