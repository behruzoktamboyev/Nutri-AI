from sqlalchemy import JSON, Boolean, Float, ForeignKey, Integer, String, Text
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.db.base import Base, TimestampMixin


class Ingredient(TimestampMixin, Base):
    """Canonical local Uzbek ingredient with nutrition per 100g."""

    __tablename__ = "ingredients"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    name_uz: Mapped[str] = mapped_column(String(120), unique=True, nullable=False)
    name_normalized: Mapped[str] = mapped_column(String(120), nullable=False, index=True)
    kcal_per_100g: Mapped[float] = mapped_column(Float, nullable=False)
    protein_per_100g: Mapped[float] = mapped_column(Float, nullable=False)
    fat_per_100g: Mapped[float] = mapped_column(Float, nullable=False)
    carbs_per_100g: Mapped[float] = mapped_column(Float, nullable=False)
    fiber_per_100g: Mapped[float] = mapped_column(Float, nullable=False, default=0.0)
    allergen_tag: Mapped[str | None] = mapped_column(String(64), nullable=True)
    is_locally_available: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)
    seasonality_tag: Mapped[str] = mapped_column(String(40), nullable=False, default="yil_boyi")
    estimated_price_per_kg_uzs: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    image_url: Mapped[str | None] = mapped_column(String(500), nullable=True)


class Dish(TimestampMixin, Base):
    """Canonical Uzbek dish with per-100g nutrition, local portions, recipe, and variants."""

    __tablename__ = "dishes"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    slug: Mapped[str] = mapped_column(String(140), unique=True, nullable=False, index=True)
    name_uz: Mapped[str] = mapped_column(String(160), nullable=False)
    name_normalized: Mapped[str] = mapped_column(String(160), nullable=False, index=True)
    synonyms: Mapped[list[str]] = mapped_column(JSON, nullable=False, default=list)
    search_text_normalized: Mapped[str] = mapped_column(Text, nullable=False, index=True)
    category: Mapped[str] = mapped_column(String(40), nullable=False, index=True)
    meal_slots: Mapped[list[str]] = mapped_column(JSON, nullable=False, default=list)
    prep_time_min: Mapped[int] = mapped_column(Integer, nullable=False, default=30)
    description_uz: Mapped[str] = mapped_column(Text, nullable=False, default="")

    kcal_per_100g: Mapped[float] = mapped_column(Float, nullable=False)
    protein_g_per_100g: Mapped[float] = mapped_column(Float, nullable=False)
    fat_g_per_100g: Mapped[float] = mapped_column(Float, nullable=False)
    carbs_g_per_100g: Mapped[float] = mapped_column(Float, nullable=False)
    fiber_g_per_100g: Mapped[float] = mapped_column(Float, nullable=False, default=0.0)

    default_portion_unit: Mapped[str] = mapped_column(String(32), nullable=False, default="porsiya")
    default_portion_g: Mapped[int] = mapped_column(Integer, nullable=False, default=300)

    recipe_steps_uz: Mapped[list[str]] = mapped_column(JSON, nullable=False, default=list)
    allergens: Mapped[list[str]] = mapped_column(JSON, nullable=False, default=list)
    seasonality_tag: Mapped[str] = mapped_column(String(40), nullable=False, default="yil_boyi")
    local_availability: Mapped[str] = mapped_column(String(40), nullable=False, default="har_yerda")
    estimated_cost_uzs: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    image_url: Mapped[str | None] = mapped_column(String(500), nullable=True)
    verified_by_dietitian: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    is_archived: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False, index=True)
    created_by_user_id: Mapped[int | None] = mapped_column(
        ForeignKey("users.id", ondelete="SET NULL"), nullable=True
    )

    variants: Mapped[list["DishVariant"]] = relationship(
        back_populates="dish", cascade="all, delete-orphan", order_by="DishVariant.id"
    )
    ingredients: Mapped[list["DishIngredient"]] = relationship(
        back_populates="dish", cascade="all, delete-orphan", order_by="DishIngredient.id"
    )


class DishVariant(TimestampMixin, Base):
    """Home vs restaurant, fat profile, meat type, and local portion variant for a dish."""

    __tablename__ = "dish_variants"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    dish_id: Mapped[int] = mapped_column(
        ForeignKey("dishes.id", ondelete="CASCADE"), nullable=False, index=True
    )
    name_uz: Mapped[str] = mapped_column(String(160), nullable=False)
    context_type: Mapped[str] = mapped_column(String(24), nullable=False, default="home")
    fat_profile: Mapped[str] = mapped_column(String(24), nullable=False, default="standard")
    meat_type: Mapped[str] = mapped_column(String(24), nullable=False, default="beef")
    portion_unit: Mapped[str] = mapped_column(String(32), nullable=False, default="porsiya")
    portion_weight_g: Mapped[int] = mapped_column(Integer, nullable=False, default=300)

    kcal_per_100g: Mapped[float] = mapped_column(Float, nullable=False)
    protein_g_per_100g: Mapped[float] = mapped_column(Float, nullable=False)
    fat_g_per_100g: Mapped[float] = mapped_column(Float, nullable=False)
    carbs_g_per_100g: Mapped[float] = mapped_column(Float, nullable=False)
    fiber_g_per_100g: Mapped[float] = mapped_column(Float, nullable=False, default=0.0)
    estimated_price_uzs: Mapped[int] = mapped_column(Integer, nullable=False, default=0)

    dish: Mapped[Dish] = relationship(back_populates="variants")


class DishIngredient(TimestampMixin, Base):
    """Ingredient weight breakdown for a canonical dish (metric grams)."""

    __tablename__ = "dish_ingredients"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    dish_id: Mapped[int] = mapped_column(
        ForeignKey("dishes.id", ondelete="CASCADE"), nullable=False, index=True
    )
    ingredient_id: Mapped[int | None] = mapped_column(
        ForeignKey("ingredients.id", ondelete="SET NULL"), nullable=True
    )
    ingredient_name_uz: Mapped[str] = mapped_column(String(140), nullable=False)
    weight_g: Mapped[float] = mapped_column(Float, nullable=False)

    dish: Mapped[Dish] = relationship(back_populates="ingredients")


class CustomRecipe(TimestampMixin, Base):
    """User-authored personal recipe with live computed per-100g and per-serving macros."""

    __tablename__ = "custom_recipes"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True
    )
    name_uz: Mapped[str] = mapped_column(String(160), nullable=False)
    name_normalized: Mapped[str] = mapped_column(String(160), nullable=False, index=True)
    portion_unit: Mapped[str] = mapped_column(String(32), nullable=False, default="porsiya")
    servings_count: Mapped[int] = mapped_column(Integer, nullable=False, default=1)
    total_weight_g: Mapped[float] = mapped_column(Float, nullable=False)

    kcal_per_100g: Mapped[float] = mapped_column(Float, nullable=False)
    protein_g_per_100g: Mapped[float] = mapped_column(Float, nullable=False)
    fat_g_per_100g: Mapped[float] = mapped_column(Float, nullable=False)
    carbs_g_per_100g: Mapped[float] = mapped_column(Float, nullable=False)
    fiber_g_per_100g: Mapped[float] = mapped_column(Float, nullable=False, default=0.0)

    per_serving_weight_g: Mapped[float] = mapped_column(Float, nullable=False)
    per_serving_kcal: Mapped[float] = mapped_column(Float, nullable=False)
    per_serving_protein_g: Mapped[float] = mapped_column(Float, nullable=False)
    per_serving_fat_g: Mapped[float] = mapped_column(Float, nullable=False)
    per_serving_carbs_g: Mapped[float] = mapped_column(Float, nullable=False)
    per_serving_fiber_g: Mapped[float] = mapped_column(Float, nullable=False, default=0.0)

    recipe_steps_uz: Mapped[list[str]] = mapped_column(JSON, nullable=False, default=list)
    is_archived: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)

    ingredients: Mapped[list["CustomRecipeIngredient"]] = relationship(
        back_populates="recipe",
        cascade="all, delete-orphan",
        order_by="CustomRecipeIngredient.id",
    )


class CustomRecipeIngredient(TimestampMixin, Base):
    """Ingredient entry in a user's custom recipe."""

    __tablename__ = "custom_recipe_ingredients"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    recipe_id: Mapped[int] = mapped_column(
        ForeignKey("custom_recipes.id", ondelete="CASCADE"), nullable=False, index=True
    )
    ingredient_id: Mapped[int] = mapped_column(
        ForeignKey("ingredients.id", ondelete="RESTRICT"), nullable=False
    )
    ingredient_name_uz: Mapped[str] = mapped_column(String(140), nullable=False)
    weight_g: Mapped[float] = mapped_column(Float, nullable=False)

    recipe: Mapped[CustomRecipe] = relationship(back_populates="ingredients")
