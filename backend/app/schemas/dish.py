from datetime import datetime
from typing import Literal

from pydantic import BaseModel, ConfigDict, Field


class IngredientOut(BaseModel):
    """Canonical Uzbek ingredient with per-100g nutritional data."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    name_uz: str
    kcal_per_100g: float
    protein_per_100g: float
    fat_per_100g: float
    carbs_per_100g: float
    fiber_per_100g: float
    allergen_tag: str | None
    is_locally_available: bool
    seasonality_tag: str
    estimated_price_per_kg_uzs: int
    image_url: str | None = None


class DishVariantOut(BaseModel):
    """Dish variant (home vs restaurant) with computed per-portion nutrition."""

    id: int
    name_uz: str
    context_type: str
    fat_profile: str
    meat_type: str
    portion_unit: str
    portion_weight_g: int
    kcal_per_100g: float
    protein_g_per_100g: float
    fat_g_per_100g: float
    carbs_g_per_100g: float
    fiber_g_per_100g: float
    portion_kcal: int
    portion_protein_g: float
    portion_fat_g: float
    portion_carbs_g: float
    portion_fiber_g: float
    estimated_price_uzs: int


class DishIngredientOut(BaseModel):
    """Ingredient entry in a dish recipe (metric grams)."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    ingredient_id: int | None
    ingredient_name_uz: str
    weight_g: float


class DishSummaryOut(BaseModel):
    """Dish list item for Uzbek dish search results."""

    id: int
    slug: str
    name_uz: str
    synonyms: list[str]
    category: str
    meal_slots: list[str]
    prep_time_min: int
    kcal_per_100g: float
    protein_g_per_100g: float
    fat_g_per_100g: float
    carbs_g_per_100g: float
    fiber_g_per_100g: float
    default_portion_unit: str
    default_portion_g: int
    default_portion_kcal: int
    allergens: list[str]
    seasonality_tag: str
    estimated_cost_uzs: int
    image_url: str | None
    verified_by_dietitian: bool


class DishListOut(BaseModel):
    """Paginated dish search response."""

    items: list[DishSummaryOut]
    total: int
    limit: int
    offset: int


class DishDetailOut(DishSummaryOut):
    """Full dish record including variants, ingredients in grams, and recipe steps."""

    description_uz: str
    local_availability: str
    recipe_steps_uz: list[str]
    variants: list[DishVariantOut]
    ingredients: list[DishIngredientOut]


class DishVariantCreateIn(BaseModel):
    """Variant input for creating/importing a dish."""

    name_uz: str = Field(min_length=2, max_length=160)
    context_type: Literal["home", "restaurant"] = "home"
    fat_profile: Literal["lean", "standard", "rich"] = "standard"
    meat_type: Literal["beef", "lamb", "chicken", "none", "mixed"] = "beef"
    portion_unit: Literal["porsiya", "kosa", "dona", "bo'lak", "ml"] = "porsiya"
    portion_weight_g: int = Field(gt=0, le=2000)
    kcal_per_100g: float = Field(ge=0, le=1000)
    protein_g_per_100g: float = Field(ge=0, le=100)
    fat_g_per_100g: float = Field(ge=0, le=100)
    carbs_g_per_100g: float = Field(ge=0, le=100)
    fiber_g_per_100g: float = Field(default=0.0, ge=0, le=100)
    estimated_price_uzs: int = Field(default=0, ge=0)


class DishIngredientCreateIn(BaseModel):
    """Ingredient line for creating/importing a dish."""

    ingredient_name_uz: str = Field(min_length=1, max_length=140)
    weight_g: float = Field(gt=0, le=5000)


class DishCreateIn(BaseModel):
    """Admin payload to create or import a canonical Uzbek dish."""

    slug: str = Field(min_length=2, max_length=140)
    name_uz: str = Field(min_length=2, max_length=160)
    synonyms: list[str] = Field(default_factory=list)
    category: Literal[
        "nonushta", "asosiy_taom", "shorva", "salat", "pishiriq", "ichimlik", "tamaddi"
    ]
    meal_slots: list[Literal["nonushta", "tushlik", "kechki_ovqat", "tamaddi"]] = Field(
        min_length=1
    )
    prep_time_min: int = Field(default=30, ge=1, le=600)
    description_uz: str = ""
    kcal_per_100g: float = Field(ge=0, le=1000)
    protein_g_per_100g: float = Field(ge=0, le=100)
    fat_g_per_100g: float = Field(ge=0, le=100)
    carbs_g_per_100g: float = Field(ge=0, le=100)
    fiber_g_per_100g: float = Field(default=0.0, ge=0, le=100)
    default_portion_unit: Literal["porsiya", "kosa", "dona", "bo'lak", "ml"] = "porsiya"
    default_portion_g: int = Field(gt=0, le=2000)
    recipe_steps_uz: list[str] = Field(default_factory=list)
    allergens: list[str] = Field(default_factory=list)
    seasonality_tag: str = "yil_boyi"
    local_availability: str = "har_yerda"
    estimated_cost_uzs: int = Field(default=0, ge=0)
    image_url: str | None = None
    verified_by_dietitian: bool = False
    variants: list[DishVariantCreateIn] = Field(default_factory=list)
    ingredients: list[DishIngredientCreateIn] = Field(default_factory=list)


class DishUpdateIn(BaseModel):
    """Admin partial update for a canonical dish."""

    name_uz: str | None = Field(default=None, min_length=2, max_length=160)
    synonyms: list[str] | None = None
    verified_by_dietitian: bool | None = None
    estimated_cost_uzs: int | None = Field(default=None, ge=0)
    is_archived: bool | None = None


class RecipeIngredientIn(BaseModel):
    """Ingredient + metric weight in grams for custom user recipes."""

    ingredient_id: int
    weight_g: float = Field(gt=0, le=10000)


class RecipeNutritionPreviewIn(BaseModel):
    """Calculate live per-100g and per-serving nutrition from ingredients."""

    servings_count: int = Field(default=1, ge=1, le=50)
    ingredients: list[RecipeIngredientIn] = Field(min_length=1)


class RecipeNutritionSummaryOut(BaseModel):
    """Live computed nutrition for a custom recipe."""

    servings_count: int
    total_weight_g: float
    kcal_per_100g: float
    protein_g_per_100g: float
    fat_g_per_100g: float
    carbs_g_per_100g: float
    fiber_g_per_100g: float
    per_serving_weight_g: float
    per_serving_kcal: float
    per_serving_protein_g: float
    per_serving_fat_g: float
    per_serving_carbs_g: float
    per_serving_fiber_g: float


class CustomRecipeCreateIn(BaseModel):
    """Create a personal recipe from canonical ingredients."""

    name_uz: str = Field(min_length=2, max_length=160)
    portion_unit: Literal["porsiya", "kosa", "dona", "bo'lak", "ml"] = "porsiya"
    servings_count: int = Field(default=1, ge=1, le=50)
    ingredients: list[RecipeIngredientIn] = Field(min_length=1)
    recipe_steps_uz: list[str] = Field(default_factory=list)


class CustomRecipeIngredientOut(BaseModel):
    """Stored ingredient line in a user's custom recipe."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    ingredient_id: int
    ingredient_name_uz: str
    weight_g: float


class CustomRecipeOut(BaseModel):
    """Stored user custom recipe with auto-calculated macros."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    user_id: int
    name_uz: str
    portion_unit: str
    servings_count: int
    total_weight_g: float
    kcal_per_100g: float
    protein_g_per_100g: float
    fat_g_per_100g: float
    carbs_g_per_100g: float
    fiber_g_per_100g: float
    per_serving_weight_g: float
    per_serving_kcal: float
    per_serving_protein_g: float
    per_serving_fat_g: float
    per_serving_carbs_g: float
    per_serving_fiber_g: float
    recipe_steps_uz: list[str]
    ingredients: list[CustomRecipeIngredientOut]
    created_at: datetime


class DishBulkImportIn(BaseModel):
    """Bulk JSON dish import payload for Admin console."""

    dishes: list[DishCreateIn] = Field(min_length=1)


class DishBulkImportOut(BaseModel):
    """Result summary for bulk dish import."""

    created_count: int
    skipped_existing_slugs: list[str]
