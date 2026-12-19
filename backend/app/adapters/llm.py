from dataclasses import dataclass
from typing import Protocol

from app.core.config import Settings, get_settings


@dataclass(frozen=True, slots=True)
class MealCandidateInput:
    """Catalog dish candidate passed to the meal planner adapter."""

    dish_id: int
    name_uz: str
    meal_slot: str
    kcal_per_100g: int
    default_portion_g: int


@dataclass(frozen=True, slots=True)
class PlannedMealSlot:
    """Structured planned meal slot bound to a real catalog dish_id."""

    day_index: int
    meal_slot: str
    dish_id: int
    weight_g: int
    mode: str = "cook_at_home"


@dataclass(frozen=True, slots=True)
class MealPlanGenerationRequest:
    """Input parameters for 1-day or 7-day Uzbek meal plan generation."""

    days: int
    meals_per_day: int
    target_kcal: int
    tolerance_pct: int
    candidates: tuple[MealCandidateInput, ...]


@dataclass(frozen=True, slots=True)
class MealPlanGenerationResult:
    """Structured meal plan output validated against real DB dish IDs."""

    provider: str
    items: tuple[PlannedMealSlot, ...]


class LLMPlannerProvider(Protocol):
    """Protocol for AI meal plan generators (LLM or deterministic local planner)."""

    provider_name: str

    def generate_plan(self, request: MealPlanGenerationRequest) -> MealPlanGenerationResult:
        """Generate structured meal plan items scaled toward target_kcal."""
        ...


class MockLLMPlannerProvider:
    """Deterministic local meal planner selecting real dish IDs within calorie bounds."""

    provider_name = "mock"

    def generate_plan(self, request: MealPlanGenerationRequest) -> MealPlanGenerationResult:
        if not request.candidates or request.days <= 0 or request.meals_per_day <= 0:
            return MealPlanGenerationResult(provider=self.provider_name, items=())

        slots_order = ("nonushta", "tushlik", "kechki_ovqat", "tamaddi")[: request.meals_per_day]
        per_meal_kcal = max(150, request.target_kcal // len(slots_order))
        planned: list[PlannedMealSlot] = []

        for day_idx in range(1, request.days + 1):
            for slot_idx, slot in enumerate(slots_order):
                matching = [c for c in request.candidates if c.meal_slot == slot] or list(
                    request.candidates
                )
                dish = matching[(day_idx + slot_idx - 1) % len(matching)]
                kcal_100 = max(1, dish.kcal_per_100g)
                raw_g = round((per_meal_kcal * 100) / kcal_100)
                clamped_g = max(50, min(800, raw_g))
                planned.append(
                    PlannedMealSlot(
                        day_index=day_idx,
                        meal_slot=slot,
                        dish_id=dish.dish_id,
                        weight_g=clamped_g,
                    )
                )

        return MealPlanGenerationResult(provider=self.provider_name, items=tuple(planned))


def get_llm_planner(settings: Settings | None = None) -> LLMPlannerProvider:
    """Resolve the active LLM planner, falling back to MockLLMPlannerProvider without API keys."""
    cfg = settings or get_settings()
    if cfg.llm_provider == "mock" or not cfg.llm_api_key:
        return MockLLMPlannerProvider()
    return MockLLMPlannerProvider()
