from datetime import date, datetime
from typing import Literal

from pydantic import BaseModel, Field

from app.schemas.log import FoodLogOut, MealSlotType


class PhotoAddonOut(BaseModel):
    """Available common Uzbek add-on during photo confirmation."""

    code: str
    label_uz: str
    weight_g: int
    kcal: int
    protein_g: float
    fat_g: float
    carbs_g: float


class PhotoCandidateOut(BaseModel):
    """Detected Uzbek dish candidate from photo analysis."""

    matched_dish_id: int | None
    matched_dish_name_uz: str
    estimated_weight_g: int
    estimated_kcal: int
    protein_g: float
    fat_g: float
    carbs_g: float
    confidence: float


class PhotoAnalysisOut(BaseModel):
    """AI photo analysis draft or confirmed record."""

    id: int
    user_id: int
    status: Literal["draft", "confirmed", "discarded"]
    provider: str
    fallback_used: bool
    original_filename: str
    mime_type: str
    file_size_bytes: int

    primary_candidate: PhotoCandidateOut
    alternatives: list[PhotoCandidateOut]
    available_addons: list[PhotoAddonOut]

    # Confirmed / edited fields (populated after confirm)
    final_dish_id: int | None
    final_dish_name_uz: str | None
    final_weight_g: int | None
    selected_addons: list[str]
    final_kcal: int | None
    final_protein_g: float | None
    final_fat_g: float | None
    final_carbs_g: float | None
    was_corrected: bool
    saved_food_log_id: int | None
    created_at: datetime
    confirmed_at: datetime | None


class PhotoConfirmIn(BaseModel):
    """Mandatory user review/correction step before saving photo analysis to food_logs."""

    dish_id: int | None = None
    dish_name_uz: str | None = Field(default=None, min_length=2, max_length=160)
    weight_g: int = Field(gt=0, le=3000)
    addons: list[Literal["extra_yog", "non", "salat", "qatiq"]] = Field(default_factory=list)
    meal_slot: MealSlotType = "tushlik"
    logged_date: date | None = None


class PhotoConfirmOut(BaseModel):
    """Confirmed photo analysis alongside the newly created food_logs record."""

    analysis: PhotoAnalysisOut
    food_log: FoodLogOut
