from datetime import datetime

from sqlalchemy import JSON, Boolean, DateTime, Float, ForeignKey, Index, Integer, String, Text
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base, TimestampMixin


class OnboardingProfile(TimestampMixin, Base):
    """Resumable comprehensive onboarding profile and step completion state."""

    __tablename__ = "user_onboarding_profiles"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), unique=True, nullable=False, index=True
    )
    completed_steps: Mapped[list[str]] = mapped_column(JSON, nullable=False, default=list)
    data: Mapped[dict] = mapped_column(JSON, nullable=False, default=dict)
    safety_consent: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    dietitian_sharing_consent: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    completed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)


class MedicalConditionCatalog(TimestampMixin, Base):
    """Editable catalog of diet-related medical conditions mapped to 15 Pevzner tables."""

    __tablename__ = "medical_conditions_catalog"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    slug: Mapped[str] = mapped_column(String(80), unique=True, nullable=False, index=True)
    name_uz: Mapped[str] = mapped_column(String(180), nullable=False)
    category: Mapped[str] = mapped_column(String(60), nullable=False)
    default_diet_table_id: Mapped[int] = mapped_column(Integer, nullable=False)
    priority_weight: Mapped[int] = mapped_column(Integer, nullable=False, default=50)
    description_uz: Mapped[str] = mapped_column(Text, nullable=False, default="")


class UserMedicalCondition(TimestampMixin, Base):
    """User-selected condition with active/chronic_remission/past_history status."""

    __tablename__ = "user_medical_conditions"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True
    )
    condition_slug: Mapped[str] = mapped_column(String(80), nullable=False, index=True)
    status: Mapped[str] = mapped_column(String(32), nullable=False, default="active")
    notes: Mapped[str | None] = mapped_column(Text, nullable=True)


class UserAllergy(TimestampMixin, Base):
    """Structured allergen/intolerance with severity."""

    __tablename__ = "user_allergies"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True
    )
    allergen_slug: Mapped[str] = mapped_column(String(80), nullable=False)
    allergen_name_uz: Mapped[str] = mapped_column(String(120), nullable=False)
    severity: Mapped[str] = mapped_column(String(32), nullable=False, default="allergy")
    notes: Mapped[str | None] = mapped_column(Text, nullable=True)


class UserDislikedFood(TimestampMixin, Base):
    """Foods/dishes the user dislikes and that must never be recommended."""

    __tablename__ = "user_disliked_foods"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True
    )
    food_name_uz: Mapped[str] = mapped_column(String(160), nullable=False)
    food_tag: Mapped[str | None] = mapped_column(String(100), nullable=True)
    dish_id: Mapped[int | None] = mapped_column(
        ForeignKey("dishes.id", ondelete="SET NULL"), nullable=True
    )


class DietTable(TimestampMixin, Base):
    """One of the 15 classic Pevzner therapeutic diet tables."""

    __tablename__ = "diet_tables"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=False)
    code: Mapped[str] = mapped_column(String(16), unique=True, nullable=False, index=True)
    title_uz: Mapped[str] = mapped_column(String(180), nullable=False)
    summary_uz: Mapped[str] = mapped_column(Text, nullable=False)
    indications_uz: Mapped[str] = mapped_column(Text, nullable=False)
    allowed_uz: Mapped[str] = mapped_column(Text, nullable=False)
    avoid_uz: Mapped[str] = mapped_column(Text, nullable=False)
    sample_menu_uz: Mapped[str] = mapped_column(Text, nullable=False)
    allowed_methods: Mapped[list[str]] = mapped_column(JSON, nullable=False, default=list)
    banned_methods: Mapped[list[str]] = mapped_column(JSON, nullable=False, default=list)
    sodium_limit_mg: Mapped[int] = mapped_column(Integer, nullable=False, default=2300)
    sugar_limit_g: Mapped[int] = mapped_column(Integer, nullable=False, default=50)
    fiber_target_g: Mapped[int] = mapped_column(Integer, nullable=False, default=25)
    recommended_meal_count: Mapped[int] = mapped_column(Integer, nullable=False, default=4)
    clinical_notes_uz: Mapped[str] = mapped_column(Text, nullable=False, default="")
    verified_by_dietitian: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    review_status: Mapped[str] = mapped_column(
        String(40), nullable=False, default="pending_medical_review"
    )


class DietTableSlotRule(TimestampMixin, Base):
    """Editable meal-slot rule attached to a Pevzner diet table."""

    __tablename__ = "diet_table_slot_rules"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    diet_table_id: Mapped[int] = mapped_column(
        ForeignKey("diet_tables.id", ondelete="CASCADE"), nullable=False, index=True
    )
    meal_slot: Mapped[str] = mapped_column(String(16), nullable=False, index=True)
    rule_type: Mapped[str] = mapped_column(String(16), nullable=False, default="allow")
    food_name_uz: Mapped[str] = mapped_column(String(160), nullable=False)
    dish_id: Mapped[int | None] = mapped_column(
        ForeignKey("dishes.id", ondelete="SET NULL"), nullable=True
    )
    ingredient_id: Mapped[int | None] = mapped_column(
        ForeignKey("ingredients.id", ondelete="SET NULL"), nullable=True
    )
    portion_g: Mapped[float] = mapped_column(Float, nullable=False, default=150.0)
    portion_unit: Mapped[str] = mapped_column(String(32), nullable=False, default="g")
    kcal: Mapped[float] = mapped_column(Float, nullable=False, default=0.0)
    protein_g: Mapped[float] = mapped_column(Float, nullable=False, default=0.0)
    fat_g: Mapped[float] = mapped_column(Float, nullable=False, default=0.0)
    carbs_g: Mapped[float] = mapped_column(Float, nullable=False, default=0.0)
    cooking_method: Mapped[str] = mapped_column(String(80), nullable=False, default="qaynatilgan")
    allergen_tags: Mapped[list[str]] = mapped_column(JSON, nullable=False, default=list)
    food_tags: Mapped[list[str]] = mapped_column(JSON, nullable=False, default=list)
    reason_uz: Mapped[str] = mapped_column(Text, nullable=False, default="")
    priority: Mapped[int] = mapped_column(Integer, nullable=False, default=50)


class DietAssignment(TimestampMixin, Base):
    """Deterministic assignment result; old rows are archived with superseded_at."""

    __tablename__ = "diet_assignments"
    __table_args__ = (
        Index("ix_diet_assignments_user_active", "user_id", "active"),
    )

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True
    )
    primary_table_id: Mapped[int] = mapped_column(
        ForeignKey("diet_tables.id", ondelete="RESTRICT"), nullable=False
    )
    secondary_table_ids: Mapped[list[int]] = mapped_column(JSON, nullable=False, default=list)
    assignment_source: Mapped[str] = mapped_column(
        String(32), nullable=False, default="rule_engine"
    )
    assignment_reasons: Mapped[list[str]] = mapped_column(JSON, nullable=False, default=list)
    needs_dietitian_review: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    review_reasons: Mapped[list[str]] = mapped_column(JSON, nullable=False, default=list)
    computed_targets: Mapped[dict] = mapped_column(JSON, nullable=False, default=dict)
    meal_schedule_windows: Mapped[dict] = mapped_column(JSON, nullable=False, default=dict)
    active: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True, index=True)
    superseded_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    trigger_reason: Mapped[str | None] = mapped_column(String(255), nullable=True)
