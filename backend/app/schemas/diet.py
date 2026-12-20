from datetime import date
from typing import Any, Literal

from pydantic import BaseModel, ConfigDict, Field


class OnboardingStepIn(BaseModel):
    """Step payload merged into the user's resumable onboarding profile."""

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
    """Partial update of onboarding/diet inputs that triggers atomic validation & reassignment."""

    updates: dict[str, Any] = Field(default_factory=dict)
    trigger_reason: str = Field(default="Profil ma'lumotlari yangilandi", max_length=255)


class MedicalConditionOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    slug: str
    name_uz: str
    category: str
    default_diet_table_id: int
    priority_weight: int
    description_uz: str = ""


class MedicalConditionCreateIn(BaseModel):
    slug: str = Field(min_length=2, max_length=80, pattern=r"^[a-z0-9_]+$")
    name_uz: str = Field(min_length=2, max_length=180)
    category: str = Field(min_length=2, max_length=60)
    default_diet_table_id: int = Field(ge=1, le=15)
    priority_weight: int = Field(default=50, ge=1, le=100)
    description_uz: str = Field(default="", max_length=500)


class MedicalConditionPatchIn(BaseModel):
    name_uz: str | None = Field(default=None, min_length=2, max_length=180)
    category: str | None = Field(default=None, min_length=2, max_length=60)
    default_diet_table_id: int | None = Field(default=None, ge=1, le=15)
    priority_weight: int | None = Field(default=None, ge=1, le=100)
    description_uz: str | None = Field(default=None, max_length=500)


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


class DietTableUpdateIn(BaseModel):
    title_uz: str | None = Field(default=None, min_length=2, max_length=180)
    summary_uz: str | None = None
    indications_uz: str | None = None
    allowed_uz: str | None = None
    avoid_uz: str | None = None
    sample_menu_uz: str | None = None
    allowed_methods: list[str] | None = None
    banned_methods: list[str] | None = None
    sodium_limit_mg: int | None = Field(default=None, ge=200, le=5000)
    sugar_limit_g: int | None = Field(default=None, ge=0, le=200)
    fiber_target_g: int | None = Field(default=None, ge=0, le=100)
    recommended_meal_count: int | None = Field(default=None, ge=2, le=6)
    clinical_notes_uz: str | None = None
    verified_by_dietitian: bool | None = None
    review_status: Literal[
        "pending_medical_review", "in_review", "approved", "rejected"
    ] | None = None


class DietTableAuditIn(BaseModel):
    verified_by_dietitian: bool
    review_status: Literal["pending_medical_review", "in_review", "approved", "rejected"]
    clinical_notes_uz: str | None = None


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


class DietTableRuleCreateIn(BaseModel):
    meal_slot: Literal["breakfast", "lunch", "supper", "snack"]
    rule_type: Literal["allow", "limit", "avoid"]
    food_name_uz: str = Field(min_length=1, max_length=160)
    dish_id: int | None = Field(default=None, ge=1)
    ingredient_id: int | None = Field(default=None, ge=1)
    portion_g: float = Field(default=150.0, gt=0, le=2000)
    portion_unit: str = Field(default="g", max_length=32)
    kcal: float | None = Field(default=None, ge=0, le=5000)
    protein_g: float | None = Field(default=None, ge=0, le=500)
    fat_g: float | None = Field(default=None, ge=0, le=500)
    carbs_g: float | None = Field(default=None, ge=0, le=500)
    cooking_method: str = Field(default="qaynatilgan", min_length=1, max_length=80)
    allergen_tags: list[str] = Field(default_factory=list)
    reason_uz: str = Field(min_length=3, max_length=500)
    priority: int = Field(default=50, ge=1, le=200)


class DietTableRulePatchIn(BaseModel):
    meal_slot: Literal["breakfast", "lunch", "supper", "snack"] | None = None
    rule_type: Literal["allow", "limit", "avoid"] | None = None
    food_name_uz: str | None = Field(default=None, min_length=1, max_length=160)
    dish_id: int | None = Field(default=None, ge=1)
    ingredient_id: int | None = Field(default=None, ge=1)
    portion_g: float | None = Field(default=None, gt=0, le=2000)
    portion_unit: str | None = Field(default=None, max_length=32)
    kcal: float | None = Field(default=None, ge=0, le=5000)
    protein_g: float | None = Field(default=None, ge=0, le=500)
    fat_g: float | None = Field(default=None, ge=0, le=500)
    carbs_g: float | None = Field(default=None, ge=0, le=500)
    cooking_method: str | None = Field(default=None, min_length=1, max_length=80)
    allergen_tags: list[str] | None = None
    reason_uz: str | None = Field(default=None, min_length=3, max_length=500)
    priority: int | None = Field(default=None, ge=1, le=200)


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
    name_uz: str | None = None
    dish_id: int | None = None
    ingredient_id: int | None = None
    image_url: str | None = None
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
    suggested_meals: list[KundalikItemOut] = Field(default_factory=list)
    notice_uz: str
    verified_by_dietitian: bool
    review_status: str


class FoodCheckOut(BaseModel):
    query: str
    normalized_query: str
    matched_name_uz: str | None = None
    dish_id: int | None = None
    ingredient_id: int | None = None
    verdict: Literal["allowed", "limited", "forbidden", "unknown"]
    verdict_label_uz: str
    reasons: list[dict[str, str]]
    safe_portion_uz: str | None = None
    table_id: int | None = None
    verified_by_dietitian: bool = False


class OnboardingConclusionIn(BaseModel):
    """Pre-completion onboarding metrics, symptoms, and preferences for AI summary."""

    age: int = Field(ge=14, le=100)
    gender: Literal["male", "female"]
    height_cm: float = Field(ge=100.0, le=250.0)
    current_weight_kg: float = Field(ge=30.0, le=300.0)
    target_weight_kg: float = Field(ge=30.0, le=300.0)
    goal: Literal["lose", "maintain", "gain"] | None = None
    health_conditions: list[str] = Field(default_factory=list)
    allergies: list[str] = Field(default_factory=list)
    disliked_foods: list[str] = Field(default_factory=list)
    dietary_restrictions: list[str] = Field(default_factory=list)


class OnboardingConclusionOut(BaseModel):
    """AI-assisted onboarding conclusion combined with deterministic Parhez stoli."""

    bmi: float
    bmi_category: Literal["underweight", "normal", "overweight", "obese"]
    inferred_goal: Literal["lose", "maintain", "gain"]
    recommended_table_id: int
    recommended_table_code: str
    recommended_table_title_uz: str
    target_kcal: int
    protein_g: int
    fat_g: int
    carbs_g: int
    water_ml: int
    needs_dietitian_review: bool
    review_reasons: list[str] = Field(default_factory=list)
    conclusion_text: str
    key_focus_points: list[str] = Field(default_factory=list)
    provider: str
    fallback_used: bool = False
