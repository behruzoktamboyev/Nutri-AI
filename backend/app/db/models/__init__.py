"""SQLAlchemy ORM models for Nutri AI."""

from app.db.models.auth import InviteCode, OTPChallenge, User, UserSession, WaitlistEntry
from app.db.models.chat import UserAiMemory
from app.db.models.diet import (
    DietAssignment,
    DietTable,
    DietTableSlotRule,
    MedicalConditionCatalog,
    OnboardingProfile,
    UserAllergy,
    UserDislikedFood,
    UserMedicalCondition,
)
from app.db.models.dish import (
    CustomRecipe,
    CustomRecipeIngredient,
    Dish,
    DishIngredient,
    DishVariant,
    Ingredient,
)
from app.db.models.log import FoodLog
from app.db.models.marketplace import (
    CartItem,
    KitchenMenuItem,
    Order,
    OrderItem,
    OrderReview,
    PartnerKitchen,
    PaymentTransaction,
)
from app.db.models.photo import AIPhotoAnalysis
from app.db.models.plan import GroceryListItem, MealPlan, MealPlanDay, MealPlanItem
from app.db.models.platform import (
    DEFAULT_URGANCH_ZONES,
    DeliveryZone,
    PlatformSetting,
    seed_platform_defaults,
)
from app.db.models.portals import (
    B2BMember,
    B2BOrganization,
    BulkOrderSchedule,
    ClientConsent,
    Consultation,
    DietitianProfile,
)
from app.db.models.profile import BodyMetricSnapshot, UserProfile, WaterLog, WeightLog
from app.db.models.subscription import PromoCode, Subscription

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
    "BodyMetricSnapshot",
    "UserAiMemory",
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
    "PartnerKitchen",
    "KitchenMenuItem",
    "CartItem",
    "Order",
    "OrderItem",
    "OrderReview",
    "PaymentTransaction",
    "Subscription",
    "PromoCode",
    "DietitianProfile",
    "ClientConsent",
    "Consultation",
    "B2BOrganization",
    "B2BMember",
    "BulkOrderSchedule",
    "OnboardingProfile",
    "MedicalConditionCatalog",
    "UserMedicalCondition",
    "UserAllergy",
    "UserDislikedFood",
    "DietTable",
    "DietTableSlotRule",
    "DietAssignment",
]
