from dataclasses import dataclass
import json
from typing import Protocol

import httpx

from app.core.config import Settings, get_settings

SLOTS_BY_MEALS_COUNT: dict[int, tuple[str, ...]] = {
    2: ("nonushta", "kechki_ovqat"),
    3: ("nonushta", "tushlik", "kechki_ovqat"),
    4: ("nonushta", "tushlik", "tamaddi", "kechki_ovqat"),
    5: ("nonushta", "tamaddi", "tushlik", "tamaddi", "kechki_ovqat"),
    6: ("nonushta", "tamaddi", "tushlik", "tamaddi", "kechki_ovqat", "tamaddi"),
}


@dataclass(frozen=True, slots=True)
class MealCandidateInput:
    """Catalog dish candidate passed to the meal planner adapter."""

    dish_id: int
    name_uz: str
    meal_slot: str
    kcal_per_100g: int
    default_portion_g: int
    protein_g_per_100g: float = 0.0
    fat_g_per_100g: float = 0.0
    carbs_g_per_100g: float = 0.0


@dataclass(frozen=True, slots=True)
class PlannedMealSlot:
    """Structured planned meal slot bound to a real catalog dish_id."""

    day_index: int
    meal_slot: str
    dish_id: int
    weight_g: int
    mode: str = "home_cook"


@dataclass(frozen=True, slots=True)
class MealPlanGenerationRequest:
    """Input parameters for 1-day or 7-day Uzbek meal plan generation."""

    days: int
    meals_per_day: int
    target_kcal: int
    tolerance_pct: int
    candidates: tuple[MealCandidateInput, ...]
    target_protein_g: int = 0
    target_fat_g: int = 0
    target_carbs_g: int = 0
    goal: str = "maintain"
    budget_level: str = "standard"


@dataclass(frozen=True, slots=True)
class MealPlanGenerationResult:
    """Structured meal plan output validated against real DB dish IDs."""

    provider: str
    items: tuple[PlannedMealSlot, ...]
    fallback_used: bool = False


class LLMPlannerProvider(Protocol):
    """Protocol for AI meal plan generators (DeepSeek LLM or deterministic local planner)."""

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

        slots_order = SLOTS_BY_MEALS_COUNT.get(
            request.meals_per_day,
            ("nonushta", "tushlik", "kechki_ovqat", "tamaddi")[: request.meals_per_day],
        )
        per_meal_kcal = max(150, request.target_kcal // len(slots_order))
        planned: list[PlannedMealSlot] = []

        for day_idx in range(1, request.days + 1):
            used_dish_ids_today: set[int] = set()
            for slot_idx, slot in enumerate(slots_order):
                matching = [c for c in request.candidates if c.meal_slot == slot] or list(
                    request.candidates
                )
                unused = [c for c in matching if c.dish_id not in used_dish_ids_today]
                pool = unused or matching
                dish = pool[(day_idx * 3 + slot_idx) % len(pool)]
                used_dish_ids_today.add(dish.dish_id)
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


class DeepSeekLLMPlannerProvider:
    """DeepSeek OpenAI-compatible structured JSON meal planner with local mock fallback."""

    provider_name = "deepseek"

    def __init__(self, settings: Settings) -> None:
        self._settings = settings
        self._fallback = MockLLMPlannerProvider()

    def generate_plan(self, request: MealPlanGenerationRequest) -> MealPlanGenerationResult:
        if not request.candidates or request.days <= 0 or request.meals_per_day <= 0:
            return MealPlanGenerationResult(provider=self.provider_name, items=())

        slots_order = SLOTS_BY_MEALS_COUNT.get(
            request.meals_per_day,
            ("nonushta", "tushlik", "kechki_ovqat", "tamaddi")[: request.meals_per_day],
        )
        valid_ids = {c.dish_id for c in request.candidates}

        catalog_summary = [
            {
                "dish_id": c.dish_id,
                "name_uz": c.name_uz,
                "slot": c.meal_slot,
                "kcal_per_100g": c.kcal_per_100g,
                "default_g": c.default_portion_g,
            }
            for c in request.candidates[:60]
        ]

        prompt = (
            f"Create a {request.days}-day Uzbek meal plan with {len(slots_order)} meals/day "
            f"(slots in order: {list(slots_order)}). Daily target: {request.target_kcal} kcal "
            f"(tolerance +/-{request.tolerance_pct}%), goal={request.goal}, budget={request.budget_level}. "
            "Use ONLY dish_id values from the provided catalog JSON. Never invent dish_ids. "
            'Return strict JSON: {"items": [{"day_index": 1, "meal_slot": "...", "dish_id": 1, "weight_g": 250}]}. '
            f"Catalog: {json.dumps(catalog_summary, ensure_ascii=False)}"
        )

        url = f"{self._settings.deepseek_base_url.rstrip('/')}/chat/completions"
        headers = {
            "Authorization": f"Bearer {self._settings.deepseek_api_key}",
            "Content-Type": "application/json",
        }
        body = {
            "model": self._settings.deepseek_model,
            "messages": [
                {
                    "role": "system",
                    "content": (
                        "You are Nutri AI Uzbekistan nutrition planner. "
                        "Respond strictly with valid JSON using only provided dish_id integers."
                    ),
                },
                {"role": "user", "content": prompt},
            ],
            "response_format": {"type": "json_object"},
            "reasoning_effort": "none",
            "temperature": 0.3,
        }

        try:
            with httpx.Client(timeout=25.0) as client:
                resp = client.post(url, headers=headers, json=body)
                resp.raise_for_status()
                content = resp.json()["choices"][0]["message"]["content"]
                parsed = json.loads(content)
                raw_items = parsed.get("items", [])

                validated: list[PlannedMealSlot] = []
                seen_primary_slots: set[tuple[int, str]] = set()
                for item in raw_items:
                    dish_id = int(item["dish_id"])
                    day_index = int(item["day_index"])
                    meal_slot = str(item["meal_slot"])
                    weight_g = max(50, min(900, int(item["weight_g"])))
                    if dish_id not in valid_ids:
                        continue
                    if not (1 <= day_index <= request.days):
                        continue
                    if meal_slot not in slots_order:
                        continue
                    if meal_slot in ("nonushta", "tushlik", "kechki_ovqat"):
                        if (day_index, meal_slot) in seen_primary_slots:
                            continue
                        seen_primary_slots.add((day_index, meal_slot))
                    validated.append(
                        PlannedMealSlot(
                            day_index=day_index,
                            meal_slot=meal_slot,
                            dish_id=dish_id,
                            weight_g=weight_g,
                        )
                    )

                expected_count = request.days * len(slots_order)
                if len(validated) < expected_count:
                    fallback_res = self._fallback.generate_plan(request)
                    return MealPlanGenerationResult(
                        provider=self.provider_name,
                        items=fallback_res.items,
                        fallback_used=True,
                    )

                return MealPlanGenerationResult(
                    provider=self.provider_name,
                    items=tuple(validated[:expected_count]),
                    fallback_used=False,
                )
        except Exception:
            fallback_res = self._fallback.generate_plan(request)
            return MealPlanGenerationResult(
                provider=self.provider_name,
                items=fallback_res.items,
                fallback_used=True,
            )


def get_llm_planner(settings: Settings | None = None) -> LLMPlannerProvider:
    """Use DeepSeek LLM automatically when DEEPSEEK_API_KEY is set, else MockLLMPlannerProvider."""
    cfg = settings or get_settings()
    if cfg.deepseek_api_key and cfg.deepseek_api_key.strip():
        return DeepSeekLLMPlannerProvider(cfg)
    return MockLLMPlannerProvider()
