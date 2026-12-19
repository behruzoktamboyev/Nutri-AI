"""SQLAlchemy ORM models for Nutri AI."""

from app.db.models.auth import InviteCode, OTPChallenge, User, UserSession, WaitlistEntry
from app.db.models.dish import (
    CustomRecipe,
    CustomRecipeIngredient,
    Dish,
    DishIngredient,
    DishVariant,
    Ingredient,
)
from app.db.models.log import FoodLog
from app.db.models.photo import AIPhotoAnalysis
from app.db.models.plan import GroceryListItem, MealPlan, MealPlanDay, MealPlanItem
from app.db.models.platform import (
    DEFAULT_URGANCH_ZONES,
    DeliveryZone,
    PlatformSetting,
    seed_platform_defaults,
)
from app.db.models.profile import UserProfile, WaterLog, WeightLog

__all__ = [
    "DeliveryZone",
    "PlatformSetting",
    "DEFAULT_URGANCH_ZONES",
    "seed_platform_defaults",
    "User",
    "OTPChallenge",
    "UserSession",
    "InviteCode",
    "WaitlistEntry",
    "UserProfile",
    "WeightLog",
    "WaterLog",
    "Ingredient",
    "Dish",
    "DishVariant",
    "DishIngredient",
    "CustomRecipe",
    "CustomRecipeIngredient",
    "MealPlan",
    "MealPlanDay",
    "MealPlanItem",
    "GroceryListItem",
    "FoodLog",
    "AIPhotoAnalysis",
]
