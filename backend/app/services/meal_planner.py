from dataclasses import dataclass
from datetime import date, timedelta

from sqlalchemy import select
from sqlalchemy.orm import Session, selectinload

from app.adapters.llm import (
    SLOTS_BY_MEALS_COUNT,
    MealCandidateInput,
    MealPlanGenerationRequest,
    get_llm_planner,
)
from app.core.config import Settings
from app.core.errors import AppError, ErrorCode
from app.core.uzbek import normalize_uzbek_latin
from app.db.models.diet import (
    DietAssignment,
    DietTableSlotRule,
    OnboardingProfile,
    UserAllergy,
    UserDislikedFood,
)
from app.db.models.dish import Dish, DishVariant
from app.db.models.plan import GroceryListItem, MealPlan, MealPlanDay, MealPlanItem
from app.db.models.profile import UserProfile
from app.services.diet_engine import _ALLERGY_ALIASES, _term_matches

_CANONICAL_SLOT_RANK = {
    "nonushta": 0,
    "tushlik": 1,
    "kechki_ovqat": 2,
    "tamaddi": 3,
}


@dataclass(slots=True)
class _WorkingMealItem:
    meal_slot: str
    dish: Dish
    variant: DishVariant | None
    weight_g: int
    fulfillment_mode: str = "home_cook"
    sort_order: int = 0

    @property
    def kcal_per_100g(self) -> float:
        return self.variant.kcal_per_100g if self.variant else self.dish.kcal_per_100g

    @property
    def protein_per_100g(self) -> float:
        return self.variant.protein_g_per_100g if self.variant else self.dish.protein_g_per_100g

    @property
    def fat_per_100g(self) -> float:
        return self.variant.fat_g_per_100g if self.variant else self.dish.fat_g_per_100g

    @property
    def carbs_per_100g(self) -> float:
        return self.variant.carbs_g_per_100g if self.variant else self.dish.carbs_g_per_100g

    @property
    def kcal(self) -> int:
        return round(self.kcal_per_100g * self.weight_g / 100.0)

    @property
    def protein_g(self) -> float:
        return round(self.protein_per_100g * self.weight_g / 100.0, 1)

    @property
    def fat_g(self) -> float:
        return round(self.fat_per_100g * self.weight_g / 100.0, 1)

    @property
    def carbs_g(self) -> float:
        return round(self.carbs_per_100g * self.weight_g / 100.0, 1)


@dataclass(slots=True)
class _PlanConstraints:
    allergies: set[str]
    dislikes: set[str]
    restrictions: set[str]
    forbidden_dish_ids: set[int]
    forbidden_ingredient_ids: set[int]
    forbidden_names: set[str]
    target_kcal: int
    target_protein_g: int
    target_fat_g: int
    target_carbs_g: int
    meals_per_day: int
    goal: str
    budget_level: str


def _resolve_plan_constraints(
    db: Session,
    user_id: int,
    profile: UserProfile | None,
) -> _PlanConstraints:
    onboarding = db.scalar(
        select(OnboardingProfile).where(OnboardingProfile.user_id == user_id)
    )
    assignment = db.scalar(
        select(DietAssignment)
        .where(DietAssignment.user_id == user_id, DietAssignment.active.is_(True))
        .order_by(DietAssignment.id.desc())
        .limit(1)
    )

    allergies: set[str] = set()
    if profile and profile.allergies:
        allergies.update(normalize_uzbek_latin(a) for a in profile.allergies if a.strip())
    for row in db.scalars(select(UserAllergy).where(UserAllergy.user_id == user_id)).all():
        for raw in (row.allergen_slug, row.allergen_name_uz):
            norm = normalize_uzbek_latin(raw or "")
            if norm:
                allergies.add(norm)
    if onboarding and isinstance(onboarding.data, dict):
        prefs = onboarding.data.get("preferences") or {}
        if isinstance(prefs, dict):
            for item in prefs.get("allergies") or []:
                if isinstance(item, str) and item.strip():
                    allergies.add(normalize_uzbek_latin(item))
                elif isinstance(item, dict):
                    for k in ("slug", "name_uz", "name"):
                        if item.get(k):
                            allergies.add(normalize_uzbek_latin(str(item[k])))

    # Expand Uzbek allergy aliases (e.g. yong'oq -> yongoq, yeryongoq, findiq)
    expanded_allergies = set(allergies)
    for key in list(allergies):
        for alias in _ALLERGY_ALIASES.get(key, []):
            expanded_allergies.add(normalize_uzbek_latin(alias))
    allergies = {a for a in expanded_allergies if a}

    dislikes: set[str] = set()
    if profile and profile.disliked_foods:
        dislikes.update(normalize_uzbek_latin(d) for d in profile.disliked_foods if d.strip())
    for row in db.scalars(select(UserDislikedFood).where(UserDislikedFood.user_id == user_id)).all():
        norm = normalize_uzbek_latin(row.food_name_uz or "")
        if norm:
            dislikes.add(norm)

    restrictions = {
        normalize_uzbek_latin(r)
        for r in (profile.dietary_restrictions if profile and profile.dietary_restrictions else ())
        if r.strip()
    }

    forbidden_dish_ids: set[int] = set()
    forbidden_ingredient_ids: set[int] = set()
    forbidden_names: set[str] = set()
    if assignment is not None:
        table_ids = [assignment.primary_table_id, *(assignment.secondary_table_ids or ())]
        avoid_rules = db.scalars(
            select(DietTableSlotRule).where(
                DietTableSlotRule.diet_table_id.in_(table_ids),
                DietTableSlotRule.rule_type == "avoid",
            )
        ).all()
        for rule in avoid_rules:
            if rule.dish_id is not None:
                forbidden_dish_ids.add(rule.dish_id)
            if rule.ingredient_id is not None:
                forbidden_ingredient_ids.add(rule.ingredient_id)
            norm = normalize_uzbek_latin(rule.food_name_uz or "")
            if norm:
                forbidden_names.add(norm)

    assigned_targets = assignment.computed_targets if (assignment and assignment.computed_targets) else {}
    target_kcal = (
        (profile.manual_target_kcal if profile and profile.manual_target_kcal else None)
        or (profile.calculated_target_kcal if profile else None)
        or int(assigned_targets.get("target_kcal") or 2000)
    )
    target_protein_g = (
        (profile.manual_protein_g if profile and profile.manual_protein_g else None)
        or (profile.calculated_protein_g if profile else None)
        or int(assigned_targets.get("protein_g") or 110)
    )
    target_fat_g = (
        (profile.manual_fat_g if profile and profile.manual_fat_g else None)
        or (profile.calculated_fat_g if profile else None)
        or int(assigned_targets.get("fat_g") or 60)
    )
    target_carbs_g = (
        (profile.manual_carbs_g if profile and profile.manual_carbs_g else None)
        or (profile.calculated_carbs_g if profile else None)
        or int(assigned_targets.get("carbs_g") or 240)
    )
    meals_per_day = (
        profile.meals_per_day
        if profile is not None
        else int(assigned_targets.get("meal_count") or 3)
    )
    return _PlanConstraints(
        allergies=allergies,
        dislikes=dislikes,
        restrictions=restrictions,
        forbidden_dish_ids=forbidden_dish_ids,
        forbidden_ingredient_ids=forbidden_ingredient_ids,
        forbidden_names=forbidden_names,
        target_kcal=int(target_kcal),
        target_protein_g=int(target_protein_g),
        target_fat_g=int(target_fat_g),
        target_carbs_g=int(target_carbs_g),
        meals_per_day=max(2, min(6, int(meals_per_day))),
        goal=profile.goal if profile else "maintain",
        budget_level=profile.budget_level if profile else "standard",
    )


def _is_dish_forbidden(dish: Dish, constraints: _PlanConstraints) -> bool:
    if dish.id in constraints.forbidden_dish_ids:
        return True
    dish_allergens = {normalize_uzbek_latin(a) for a in (dish.allergens or [])}
    if constraints.allergies & dish_allergens:
        return True
    if "laktozasiz" in constraints.restrictions and "sut" in dish_allergens:
        return True
    if "glutensiz" in constraints.restrictions and "gluten" in dish_allergens:
        return True

    for ing in dish.ingredients or []:
        if ing.ingredient_id and ing.ingredient_id in constraints.forbidden_ingredient_ids:
            return True
        ing_norm = normalize_uzbek_latin(ing.ingredient_name_uz or "")
        if any(_term_matches(a, ing_norm) for a in constraints.allergies if a):
            return True
        if any(_term_matches(d, ing_norm) for d in constraints.dislikes if d):
            return True

    if any(
        _term_matches(term, dish.name_normalized)
        or _term_matches(term, dish.search_text_normalized)
        for term in (*constraints.allergies, *constraints.dislikes, *constraints.forbidden_names)
        if term
    ):
        return True

    return False


def _select_variant_for_mode(dish: Dish, mode: str) -> DishVariant | None:
    target_ctx = "home" if mode == "home_cook" else "restaurant"
    for v in dish.variants:
        if v.context_type == target_ctx:
            return v
    return dish.variants[0] if dish.variants else None


def _filter_dishes_for_constraints(
    dishes: list[Dish],
    constraints: _PlanConstraints,
) -> list[Dish]:
    filtered = [dish for dish in dishes if not _is_dish_forbidden(dish, constraints)]
    if filtered:
        return filtered
    # Safety fallback: never return allergen/forbidden_dish_id dishes even if catalog is sparse
    hard_safe = [
        d
        for d in dishes
        if d.id not in constraints.forbidden_dish_ids
        and not (constraints.allergies & {normalize_uzbek_latin(a) for a in (d.allergens or [])})
    ]
    return hard_safe or dishes


def _scale_day_items_to_target(
    items: list[_WorkingMealItem],
    target_kcal: int,
) -> None:
    """Scale item weights proportionally and fine-tune so day total hits target_kcal within ±5%."""
    if not items:
        return

    current_total = sum(it.kcal for it in items)
    if current_total <= 0:
        return

    ratio = target_kcal / current_total
    for it in items:
        scaled = round(it.weight_g * ratio)
        it.weight_g = max(50, min(950, scaled))

    for _ in range(3):
        current_total = sum(it.kcal for it in items)
        diff_kcal = target_kcal - current_total
        if abs(diff_kcal) <= max(15, int(target_kcal * 0.015)):
            break
        adjustable = sorted(items, key=lambda x: x.kcal_per_100g, reverse=True)
        for it in adjustable:
            if it.kcal_per_100g <= 0:
                continue
            delta_g = round((diff_kcal * 100.0) / it.kcal_per_100g)
            new_weight = max(40, min(1000, it.weight_g + delta_g))
            if new_weight != it.weight_g:
                it.weight_g = new_weight
                break


def _build_candidates(dishes: list[Dish]) -> tuple[MealCandidateInput, ...]:
    candidates: list[MealCandidateInput] = []
    for dish in dishes:
        if dish.category == "ichimlik" and dish.kcal_per_100g < 50:
            continue
        for slot in dish.meal_slots or ["tushlik"]:
            candidates.append(
                MealCandidateInput(
                    dish_id=dish.id,
                    name_uz=dish.name_uz,
                    meal_slot=slot,
                    kcal_per_100g=max(20, round(dish.kcal_per_100g)),
                    default_portion_g=dish.default_portion_g,
                    protein_g_per_100g=dish.protein_g_per_100g,
                    fat_g_per_100g=dish.fat_g_per_100g,
                    carbs_g_per_100g=dish.carbs_g_per_100g,
                )
            )
    return tuple(candidates)


def _normalize_day_working_items(
    raw_items: list[_WorkingMealItem],
    *,
    eligible_dishes: list[Dish],
    meals_per_day: int,
    target_kcal: int,
    default_mode: str,
) -> list[_WorkingMealItem]:
    """Ensure clean meal_slot grouping (unique primary slots, no duplicate breakfasts, valid safe dishes)."""
    expected_slots = list(
        SLOTS_BY_MEALS_COUNT.get(
            meals_per_day,
            ("nonushta", "tushlik", "kechki_ovqat", "tamaddi")[:meals_per_day],
        )
    )
    selected: list[_WorkingMealItem] = []
    used_dish_ids: set[int] = set()
    used_primary_slots: set[str] = set()

    # Keep valid non-duplicate items first
    for wi in raw_items:
        if wi.meal_slot in ("nonushta", "tushlik", "kechki_ovqat"):
            if wi.meal_slot in used_primary_slots:
                continue
            used_primary_slots.add(wi.meal_slot)
        if wi.dish.id in used_dish_ids and len(eligible_dishes) > len(used_dish_ids):
            continue
        used_dish_ids.add(wi.dish.id)
        selected.append(wi)

    # Backfill any missing expected slots cleanly from eligible catalog dishes
    current_slot_counts: dict[str, int] = {}
    for wi in selected:
        current_slot_counts[wi.meal_slot] = current_slot_counts.get(wi.meal_slot, 0) + 1

    needed_slot_counts: dict[str, int] = {}
    for slot in expected_slots:
        needed_slot_counts[slot] = needed_slot_counts.get(slot, 0) + 1

    per_meal_kcal = max(150, target_kcal // max(1, len(expected_slots)))
    meal_pool = [d for d in eligible_dishes if not (d.category == "ichimlik" and d.kcal_per_100g < 50)] or eligible_dishes

    for slot, need_cnt in needed_slot_counts.items():
        have_cnt = current_slot_counts.get(slot, 0)
        while have_cnt < need_cnt and meal_pool:
            slot_matches = [
                d for d in meal_pool if slot in (d.meal_slots or []) and d.id not in used_dish_ids
            ]
            if not slot_matches:
                slot_matches = [d for d in meal_pool if d.id not in used_dish_ids] or meal_pool
            dish = slot_matches[0]
            used_dish_ids.add(dish.id)
            variant = _select_variant_for_mode(dish, default_mode)
            kcal_100 = max(1.0, variant.kcal_per_100g if variant else dish.kcal_per_100g)
            weight_g = max(50, min(800, round((per_meal_kcal * 100) / kcal_100)))
            selected.append(
                _WorkingMealItem(
                    meal_slot=slot,
                    dish=dish,
                    variant=variant,
                    weight_g=weight_g,
                    fulfillment_mode=default_mode,
                    sort_order=len(selected),
                )
            )
            have_cnt += 1

    selected.sort(key=lambda it: (_CANONICAL_SLOT_RANK.get(it.meal_slot, 99), it.sort_order))
    return selected


def recalculate_day_totals(day: MealPlanDay) -> None:
    """Recompute MealPlanDay totals from its MealPlanItem rows."""
    day.total_kcal = sum(item.kcal for item in day.items)
    day.total_protein_g = round(sum(item.protein_g for item in day.items), 1)
    day.total_fat_g = round(sum(item.fat_g for item in day.items), 1)
    day.total_carbs_g = round(sum(item.carbs_g for item in day.items), 1)


def rebuild_grocery_list(db: Session, plan: MealPlan) -> None:
    """Aggregate deduplicated ingredients from all home_cook items, preserving checked state."""
    existing_checked = {
        normalize_uzbek_latin(g.ingredient_name_uz): g.is_checked
        for g in plan.grocery_items
    }
    plan.grocery_items.clear()
    db.flush()

    dish_ids = {
        item.dish_id
        for day in plan.days
        for item in day.items
        if item.fulfillment_mode == "home_cook"
    }
    if not dish_ids:
        return

    dishes = db.scalars(
        select(Dish)
        .options(selectinload(Dish.ingredients))
        .where(Dish.id.in_(dish_ids))
    ).all()
    dish_by_id = {d.id: d for d in dishes}

    totals: dict[str, dict[str, object]] = {}
    for day in plan.days:
        for item in day.items:
            if item.fulfillment_mode != "home_cook":
                continue
            dish = dish_by_id.get(item.dish_id)
            if dish is None:
                continue
            portion_ratio = item.weight_g / max(1, dish.default_portion_g)
            for ing in dish.ingredients:
                norm_name = normalize_uzbek_latin(ing.ingredient_name_uz)
                qty_g = ing.weight_g * portion_ratio
                if norm_name not in totals:
                    totals[norm_name] = {
                        "ingredient_id": ing.ingredient_id,
                        "ingredient_name_uz": ing.ingredient_name_uz,
                        "base_g": 0.0,
                    }
                totals[norm_name]["base_g"] = float(totals[norm_name]["base_g"]) + qty_g

    for norm_name, data in sorted(totals.items(), key=lambda kv: str(kv[1]["ingredient_name_uz"])):
        base_g = round(float(data["base_g"]), 1)
        scaled_g = round(base_g * plan.household_multiplier, 1)
        if scaled_g >= 1000.0:
            unit = "kg"
            base_qty = round(base_g / 1000.0, 2)
            scaled_qty = round(scaled_g / 1000.0, 2)
        else:
            unit = "g"
            base_qty = base_g
            scaled_qty = scaled_g

        plan.grocery_items.append(
            GroceryListItem(
                ingredient_id=data["ingredient_id"],  # type: ignore[arg-type]
                ingredient_name_uz=str(data["ingredient_name_uz"]),
                unit=unit,
                base_quantity=base_qty,
                scaled_quantity=scaled_qty,
                is_checked=existing_checked.get(norm_name, False),
            )
        )


def generate_and_persist_meal_plan(
    db: Session,
    *,
    user_id: int,
    days_count: int,
    start_date: date,
    household_multiplier: float,
    default_mode: str,
    settings: Settings,
) -> MealPlan:
    """Build a 1-day or 7-day Uzbek meal plan using real DB dishes, diet constraints, and ±5% scaling."""
    profile = db.scalar(select(UserProfile).where(UserProfile.user_id == user_id))
    constraints = _resolve_plan_constraints(db, user_id, profile)

    all_dishes = db.scalars(
        select(Dish)
        .options(selectinload(Dish.variants), selectinload(Dish.ingredients))
        .where(Dish.is_archived.is_(False))
        .order_by(Dish.id.asc())
    ).all()
    eligible_dishes = _filter_dishes_for_constraints(list(all_dishes), constraints)
    dish_by_id = {d.id: d for d in eligible_dishes}
    candidates = _build_candidates(eligible_dishes)

    planner = get_llm_planner(settings)
    gen_result = planner.generate_plan(
        MealPlanGenerationRequest(
            days=days_count,
            meals_per_day=constraints.meals_per_day,
            target_kcal=constraints.target_kcal,
            tolerance_pct=5,
            candidates=candidates,
            target_protein_g=constraints.target_protein_g,
            target_fat_g=constraints.target_fat_g,
            target_carbs_g=constraints.target_carbs_g,
            goal=constraints.goal,
            budget_level=constraints.budget_level,
        )
    )

    prev_plans = db.scalars(
        select(MealPlan).where(MealPlan.user_id == user_id, MealPlan.is_active.is_(True))
    ).all()
    for prev in prev_plans:
        prev.is_active = False

    # Server-side validation of LLM items against eligible/allowed dishes + duplicate slot prevention
    slots_by_day: dict[int, list[_WorkingMealItem]] = {d: [] for d in range(1, days_count + 1)}
    rejected_forbidden = False
    for idx, slot_item in enumerate(gen_result.items):
        dish = dish_by_id.get(slot_item.dish_id)
        if dish is None or _is_dish_forbidden(dish, constraints):
            rejected_forbidden = True
            continue
        variant = _select_variant_for_mode(dish, default_mode)
        slots_by_day.setdefault(slot_item.day_index, []).append(
            _WorkingMealItem(
                meal_slot=slot_item.meal_slot,
                dish=dish,
                variant=variant,
                weight_g=slot_item.weight_g,
                fulfillment_mode=default_mode,
                sort_order=idx,
            )
        )

    provider_label = gen_result.provider
    if rejected_forbidden and provider_label == "deepseek":
        provider_label = "deepseek_filtered"

    plan = MealPlan(
        user_id=user_id,
        title_uz=f"{days_count} kunlik shaxsiy o'zbekcha ratsion",
        days_count=days_count,
        start_date=start_date,
        target_kcal=constraints.target_kcal,
        target_protein_g=constraints.target_protein_g,
        target_fat_g=constraints.target_fat_g,
        target_carbs_g=constraints.target_carbs_g,
        tolerance_pct=5,
        household_multiplier=household_multiplier,
        provider=provider_label,
        source="ai",
        is_active=True,
    )
    db.add(plan)
    db.flush()

    for day_idx in range(1, days_count + 1):
        working_items = _normalize_day_working_items(
            slots_by_day.get(day_idx, []),
            eligible_dishes=eligible_dishes,
            meals_per_day=constraints.meals_per_day,
            target_kcal=constraints.target_kcal,
            default_mode=default_mode,
        )
        _scale_day_items_to_target(working_items, constraints.target_kcal)

        day_row = MealPlanDay(
            meal_plan_id=plan.id,
            day_index=day_idx,
            plan_date=start_date + timedelta(days=day_idx - 1),
        )
        plan.days.append(day_row)
        db.flush()

        for order_i, wi in enumerate(working_items):
            day_row.items.append(
                MealPlanItem(
                    meal_slot=wi.meal_slot,
                    dish_id=wi.dish.id,
                    dish_variant_id=wi.variant.id if wi.variant else None,
                    weight_g=wi.weight_g,
                    kcal=wi.kcal,
                    protein_g=wi.protein_g,
                    fat_g=wi.fat_g,
                    carbs_g=wi.carbs_g,
                    fulfillment_mode=wi.fulfillment_mode,
                    sort_order=order_i,
                )
            )
        recalculate_day_totals(day_row)

    rebuild_grocery_list(db, plan)
    db.commit()
    return load_full_plan(db, plan.id)


def swap_single_plan_item(
    db: Session,
    *,
    plan: MealPlan,
    item: MealPlanItem,
    preferred_dish_id: int | None = None,
) -> MealPlan:
    """Swap one meal item for a different safe catalog dish while keeping the day within ±5% kcal."""
    profile = db.scalar(select(UserProfile).where(UserProfile.user_id == plan.user_id))
    constraints = _resolve_plan_constraints(db, plan.user_id, profile)
    all_dishes = db.scalars(
        select(Dish)
        .options(selectinload(Dish.variants), selectinload(Dish.ingredients))
        .where(Dish.is_archived.is_(False))
        .order_by(Dish.id.asc())
    ).all()
    eligible = _filter_dishes_for_constraints(list(all_dishes), constraints)
    dish_by_id = {d.id: d for d in eligible}

    day = item.meal_plan_day
    sibling_dish_ids = {si.dish_id for si in day.items}

    if preferred_dish_id is not None:
        raw_dish = db.scalar(
            select(Dish)
            .options(selectinload(Dish.variants), selectinload(Dish.ingredients))
            .where(Dish.id == preferred_dish_id, Dish.is_archived.is_(False))
        )
        if raw_dish is None:
            raise AppError(ErrorCode.NOT_FOUND, "Tanlangan taom topilmadi", status_code=404)
        if _is_dish_forbidden(raw_dish, constraints):
            raise AppError(
                ErrorCode.VALIDATION_ERROR,
                "Allergiya yoki parhez cheklovi sababli ushbu taomni tanlab bo'lmaydi",
                status_code=422,
                details={"dish_id": preferred_dish_id},
            )
        new_dish = dish_by_id.get(preferred_dish_id) or raw_dish
    else:
        slot_matches = [
            d
            for d in eligible
            if item.meal_slot in (d.meal_slots or [])
            and d.id != item.dish_id
            and d.id not in sibling_dish_ids
            and not (d.category == "ichimlik" and d.kcal_per_100g < 50)
        ]
        if not slot_matches:
            slot_matches = [d for d in eligible if d.id != item.dish_id]
        new_dish = slot_matches[item.id % len(slot_matches)] if slot_matches else None

    if new_dish is None:
        return load_full_plan(db, plan.id)

    variant = _select_variant_for_mode(new_dish, item.fulfillment_mode)
    kcal_100 = variant.kcal_per_100g if variant else new_dish.kcal_per_100g
    p_100 = variant.protein_g_per_100g if variant else new_dish.protein_g_per_100g
    f_100 = variant.fat_g_per_100g if variant else new_dish.fat_g_per_100g
    c_100 = variant.carbs_g_per_100g if variant else new_dish.carbs_g_per_100g

    other_kcal = sum(si.kcal for si in day.items if si.id != item.id)
    desired_item_kcal = max(120, plan.target_kcal - other_kcal)
    new_weight_g = max(50, min(950, round((desired_item_kcal * 100.0) / max(1.0, kcal_100))))

    item.dish_id = new_dish.id
    item.dish_variant_id = variant.id if variant else None
    item.weight_g = new_weight_g
    item.kcal = round(kcal_100 * new_weight_g / 100.0)
    item.protein_g = round(p_100 * new_weight_g / 100.0, 1)
    item.fat_g = round(f_100 * new_weight_g / 100.0, 1)
    item.carbs_g = round(c_100 * new_weight_g / 100.0, 1)

    recalculate_day_totals(day)
    plan.swaps_used += 1
    rebuild_grocery_list(db, plan)
    db.commit()
    return load_full_plan(db, plan.id)


def regenerate_plan_day(
    db: Session,
    *,
    plan: MealPlan,
    day: MealPlanDay,
    settings: Settings,
) -> MealPlan:
    """Regenerate all items for one day while enforcing diet constraints & ±5% target kcal balance."""
    profile = db.scalar(select(UserProfile).where(UserProfile.user_id == plan.user_id))
    constraints = _resolve_plan_constraints(db, plan.user_id, profile)
    all_dishes = db.scalars(
        select(Dish)
        .options(selectinload(Dish.variants), selectinload(Dish.ingredients))
        .where(Dish.is_archived.is_(False))
        .order_by(Dish.id.asc())
    ).all()
    eligible = _filter_dishes_for_constraints(list(all_dishes), constraints)
    current_ids = {it.dish_id for it in day.items}
    rotated = [d for d in eligible if d.id not in current_ids] + [
        d for d in eligible if d.id in current_ids
    ]
    dish_by_id = {d.id: d for d in rotated}

    planner = get_llm_planner(settings)
    meals_count = max(2, len(day.items) or constraints.meals_per_day)
    gen = planner.generate_plan(
        MealPlanGenerationRequest(
            days=1,
            meals_per_day=meals_count,
            target_kcal=plan.target_kcal,
            tolerance_pct=plan.tolerance_pct,
            candidates=_build_candidates(rotated),
            target_protein_g=plan.target_protein_g,
            target_fat_g=plan.target_fat_g,
            target_carbs_g=plan.target_carbs_g,
            goal=constraints.goal,
            budget_level=constraints.budget_level,
        )
    )

    working: list[_WorkingMealItem] = []
    for idx, gen_item in enumerate(gen.items):
        dish = dish_by_id.get(gen_item.dish_id)
        if dish is None or _is_dish_forbidden(dish, constraints):
            continue
        mode = day.items[idx].fulfillment_mode if idx < len(day.items) else "home_cook"
        variant = _select_variant_for_mode(dish, mode)
        working.append(
            _WorkingMealItem(
                meal_slot=gen_item.meal_slot,
                dish=dish,
                variant=variant,
                weight_g=gen_item.weight_g,
                fulfillment_mode=mode,
                sort_order=idx,
            )
        )

    normalized_working = _normalize_day_working_items(
        working,
        eligible_dishes=rotated,
        meals_per_day=meals_count,
        target_kcal=plan.target_kcal,
        default_mode="home_cook",
    )
    _scale_day_items_to_target(normalized_working, plan.target_kcal)
    day.items.clear()
    db.flush()

    for idx, wi in enumerate(normalized_working):
        day.items.append(
            MealPlanItem(
                meal_slot=wi.meal_slot,
                dish_id=wi.dish.id,
                dish_variant_id=wi.variant.id if wi.variant else None,
                weight_g=wi.weight_g,
                kcal=wi.kcal,
                protein_g=wi.protein_g,
                fat_g=wi.fat_g,
                carbs_g=wi.carbs_g,
                fulfillment_mode=wi.fulfillment_mode,
                sort_order=idx,
            )
        )

    recalculate_day_totals(day)
    plan.swaps_used += 1
    rebuild_grocery_list(db, plan)
    db.commit()
    return load_full_plan(db, plan.id)


def load_full_plan(db: Session, plan_id: int) -> MealPlan:
    """Load a MealPlan with days, items, and grocery list eagerly populated."""
    plan = db.scalar(
        select(MealPlan)
        .options(
            selectinload(MealPlan.days).selectinload(MealPlanDay.items),
            selectinload(MealPlan.grocery_items),
        )
        .where(MealPlan.id == plan_id)
    )
    assert plan is not None
    return plan
