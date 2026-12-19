from datetime import date
from typing import Any, Literal

from pydantic import BaseModel, Field


class OnboardingStepIn(BaseModel):
    """Arbitrary step payload merged into the user's resumable onboarding profile."""

    data: dict[str, Any] = Field(default_factory=dict)


class OnboardingStatusOut(BaseModel):
    user_id: int
    completed_steps: list[str]
    missing_steps: list[str]
    missing_fields: dict[str, list[str]]
    completed: bool
    data: dict[str, Any]
    assignment: dict[str, Any] | None = None


class DietInputsPatchIn(BaseModel):
    """Partial update of onboarding/diet inputs that triggers reassignment."""

    updates: dict[str, Any] = Field(default_factory=dict)
    trigger_reason: str = "Profil ma'lumotlari yangilandi"


class DietTableOut(BaseModel):
    id: int
    code: str
    title_uz: str
    summary_uz: str
    indications_uz: str
    allowed_uz: str
    avoid_uz: str
    sample_menu_uz: str
    allowed_methods: list[str]
    banned_methods: list[str]
    sodium_limit_mg: int
    sugar_limit_g: int
    fiber_target_g: int
    recommended_meal_count: int
    clinical_notes_uz: str
    verified_by_dietitian: bool
    review_status: str


class DietTableRuleOut(BaseModel):
    id: int
    meal_slot: str
    rule_type: str
    food_name_uz: str
    dish_id: int | None = None
    ingredient_id: int | None = None
    portion_g: float
    portion_unit: str
    kcal: float
    protein_g: float
    fat_g: float
    carbs_g: float
    cooking_method: str
    allergen_tags: list[str]
    reason_uz: str
    priority: int


class DietTableDetailOut(DietTableOut):
    slots: dict[str, list[DietTableRuleOut]]


class DietAssignmentOut(BaseModel):
    id: int | None
    primary_table_id: int
    primary_table_title_uz: str | None = None
    secondary_table_ids: list[int]
    assignment_source: str
    assignment_reasons: list[str]
    needs_dietitian_review: bool
    review_reasons: list[str]
    computed_targets: dict[str, Any]
    meal_schedule_windows: dict[str, Any]
    active: bool
    reviewed_by_dietitian: bool = False
    review_status: str = "pending_medical_review"
    created_at: Any | None = None
    superseded_at: Any | None = None
    trigger_reason: str | None = None


class KundalikItemOut(BaseModel):
    source_rule_id: int | None = None
    food_name_uz: str
    dish_id: int | None = None
    ingredient_id: int | None = None
    portion_g: float | None = None
    portion_unit: str = "g"
    kcal: float | None = None
    protein_g: float | None = None
    fat_g: float | None = None
    carbs_g: float | None = None
    cooking_method: str | None = None
    reason_tag: str
    reason_uz: str
    severity: Literal["hard", "limit"] = "limit"
    verified_by_dietitian: bool = False


class KundalikSlotOut(BaseModel):
    key: str
    title_uz: str
    start_time: str | None = None
    end_time: str | None = None
    can_eat: list[KundalikItemOut] = Field(default_factory=list)
    limit: list[KundalikItemOut] = Field(default_factory=list)
    avoid: list[KundalikItemOut] = Field(default_factory=list)
    empty_notice_uz: str | None = None


class KundalikOut(BaseModel):
    date: date
    table: DietTableOut
    secondary_tables: list[DietTableOut] = Field(default_factory=list)
    assignment: DietAssignmentOut
    needs_dietitian_review: bool
    review_reasons: list[str]
    assignment_reasons: list[str]
    targets: dict[str, Any]
    today: dict[str, Any] = Field(default_factory=dict)
    meal_slots: list[KundalikSlotOut]
    notice_uz: str
    verified_by_dietitian: bool
    review_status: str


class FoodCheckOut(BaseModel):
    query: str
    normalized_query: str
    matched_name_uz: str | None = None
    dish_id: int | None = None
    ingredient_id: int | None = None
    verdict: Literal["allowed", "limited", "forbidden"]
    verdict_label_uz: str
    reasons: list[dict[str, str]]
    safe_portion_uz: str | None = None
    table_id: int | None = None
    verified_by_dietitian: bool = False
