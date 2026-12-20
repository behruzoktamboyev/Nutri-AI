from datetime import date

from fastapi import APIRouter, Body, Depends
from sqlalchemy import select
from sqlalchemy.orm import Session, selectinload

from app.api.deps import get_current_user, require_db_premium
from app.core.config import Settings, get_settings
from app.core.errors import AppError, ErrorCode, error_responses
from app.core.security import SubscriptionTier, UserRole
from app.db.models.auth import User
from app.db.models.dish import Dish, Ingredient
from app.db.models.plan import GroceryListItem, MealPlan, MealPlanDay, MealPlanItem
from app.db.session import get_db
from app.schemas.plan import (
    FamilyModeUpdateIn,
    GroceryItemCheckIn,
    GroceryListItemOut,
    MealModeUpdateIn,
    MealPlanDayOut,
    MealPlanGenerateIn,
    MealPlanItemOut,
    MealPlanOut,
    MealSwapIn,
    ScaledRecipeIngredientOut,
)
from app.services.meal_planner import (
    generate_and_persist_meal_plan,
    load_full_plan,
    rebuild_grocery_list,
    regenerate_plan_day,
    swap_single_plan_item,
)

plans_router = APIRouter(prefix="/api/v1/meal-plans", tags=["Meal Plans"])


def _is_premium(user: User) -> bool:
    return (
        UserRole(user.role) == UserRole.ADMIN
        or SubscriptionTier(user.subscription_tier) == SubscriptionTier.PREMIUM
    )


def _serialize_grocery_items(
    db: Session,
    items: list[GroceryListItem],
) -> list[GroceryListItemOut]:
    ing_ids = {g.ingredient_id for g in items if g.ingredient_id is not None}
    ing_images: dict[int, str | None] = {}
    if ing_ids:
        for ing_id, img_url in db.execute(
            select(Ingredient.id, Ingredient.image_url).where(Ingredient.id.in_(ing_ids))
        ).all():
            ing_images[ing_id] = img_url
    return [
        GroceryListItemOut(
            id=g.id,
            ingredient_id=g.ingredient_id,
            ingredient_name_uz=g.ingredient_name_uz,
            unit=g.unit,
            base_quantity=g.base_quantity,
            scaled_quantity=g.scaled_quantity,
            is_checked=g.is_checked,
            image_url=ing_images.get(g.ingredient_id) if g.ingredient_id is not None else None,
        )
        for g in items
    ]


def _serialize_plan(db: Session, plan: MealPlan) -> MealPlanOut:
    dish_ids = {item.dish_id for day in plan.days for item in day.items}
    dish_by_id: dict[int, Dish] = {}
    if dish_ids:
        dishes = db.scalars(
            select(Dish)
            .options(selectinload(Dish.ingredients))
            .where(Dish.id.in_(dish_ids))
        ).all()
        dish_by_id = {d.id: d for d in dishes}

    days_out: list[MealPlanDayOut] = []
    for day in plan.days:
        items_out: list[MealPlanItemOut] = []
        for item in day.items:
            dish = dish_by_id.get(item.dish_id)
            dish_name = dish.name_uz if dish else "Taom"
            dish_category = dish.category if dish else "asosiy_taom"
            steps = dish.recipe_steps_uz if (dish and item.fulfillment_mode == "home_cook") else []
            scaled_ings: list[ScaledRecipeIngredientOut] = []
            if dish and item.fulfillment_mode == "home_cook":
                portion_ratio = item.weight_g / max(1, dish.default_portion_g)
                for ing in dish.ingredients:
                    single_g = round(ing.weight_g * portion_ratio, 1)
                    scaled_ings.append(
                        ScaledRecipeIngredientOut(
                            ingredient_name_uz=ing.ingredient_name_uz,
                            single_portion_weight_g=single_g,
                            family_scaled_weight_g=round(
                                single_g * plan.household_multiplier, 1
                            ),
                        )
                    )
            items_out.append(
                MealPlanItemOut(
                    id=item.id,
                    meal_slot=item.meal_slot,
                    dish_id=item.dish_id,
                    dish_name_uz=dish_name,
                    dish_category=dish_category,
                    dish_variant_id=item.dish_variant_id,
                    weight_g=item.weight_g,
                    kcal=item.kcal,
                    protein_g=item.protein_g,
                    fat_g=item.fat_g,
                    carbs_g=item.carbs_g,
                    fulfillment_mode=item.fulfillment_mode,
                    is_logged=item.is_logged,
                    recipe_steps_uz=steps,
                    scaled_ingredients=scaled_ings,
                )
            )
        grouped: dict[str, list[MealPlanItemOut]] = {
            "nonushta": [],
            "tushlik": [],
            "kechki_ovqat": [],
            "tamaddi": [],
        }
        for item_out in items_out:
            grouped.setdefault(item_out.meal_slot, []).append(item_out)
        days_out.append(
            MealPlanDayOut(
                id=day.id,
                day_index=day.day_index,
                plan_date=day.plan_date,
                total_kcal=day.total_kcal,
                total_protein_g=day.total_protein_g,
                total_fat_g=day.total_fat_g,
                total_carbs_g=day.total_carbs_g,
                items=items_out,
                grouped_meals=grouped,
            )
        )

    return MealPlanOut(
        id=plan.id,
        user_id=plan.user_id,
        title_uz=plan.title_uz,
        days_count=plan.days_count,
        start_date=plan.start_date,
        target_kcal=plan.target_kcal,
        target_protein_g=plan.target_protein_g,
        target_fat_g=plan.target_fat_g,
        target_carbs_g=plan.target_carbs_g,
        tolerance_pct=plan.tolerance_pct,
        household_multiplier=plan.household_multiplier,
        swaps_used=plan.swaps_used,
        provider=plan.provider,
        source=plan.source,
        is_active=plan.is_active,
        created_at=plan.created_at,
        days=days_out,
        grocery_items=_serialize_grocery_items(db, plan.grocery_items),
    )


def _get_owned_plan(db: Session, plan_id: int, user_id: int) -> MealPlan:
    plan = db.scalar(
        select(MealPlan)
        .options(
            selectinload(MealPlan.days).selectinload(MealPlanDay.items),
            selectinload(MealPlan.grocery_items),
        )
        .where(MealPlan.id == plan_id, MealPlan.user_id == user_id)
    )
    if plan is None:
        raise AppError(ErrorCode.NOT_FOUND, "Ovqatlanish rejasi topilmadi", status_code=404)
    return plan


@plans_router.post(
    "/generate",
    response_model=MealPlanOut,
    status_code=201,
    summary="1 kunlik (Bepul) yoki 7 kunlik (Premium) shaxsiy o'zbekcha ratsion tuzish",
    responses=error_responses(401, 403, 422),
)
def generate_meal_plan(
    payload: MealPlanGenerateIn = Body(default_factory=MealPlanGenerateIn),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> MealPlanOut:
    """Generate a personalized 1-day or 7-day Uzbek meal plan scaled within ±5% kcal."""
    if payload.days == 7 and not _is_premium(user):
        raise AppError(
            ErrorCode.PREMIUM_REQUIRED,
            "7 kunlik shaxsiy ratsion faqat Premium obuna foydalanuvchilari uchun",
            status_code=403,
        )
    if payload.household_multiplier != 1.0 and not _is_premium(user):
        raise AppError(
            ErrorCode.PREMIUM_REQUIRED,
            "Oila rejimi (porsiya masshtablash) faqat Premium obuna foydalanuvchilari uchun",
            status_code=403,
        )

    plan = generate_and_persist_meal_plan(
        db,
        user_id=user.id,
        days_count=payload.days,
        start_date=payload.start_date or date.today(),
        household_multiplier=payload.household_multiplier,
        default_mode=payload.default_mode,
        settings=settings,
    )
    return _serialize_plan(db, plan)


@plans_router.get(
    "/active",
    response_model=MealPlanOut,
    summary="Foydalanuvchining faol ovqatlanish rejasi",
    responses=error_responses(401, 404),
)
def get_active_meal_plan(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> MealPlanOut:
    """Fetch the user's current active meal plan."""
    plan = db.scalar(
        select(MealPlan)
        .options(
            selectinload(MealPlan.days).selectinload(MealPlanDay.items),
            selectinload(MealPlan.grocery_items),
        )
        .where(MealPlan.user_id == user.id, MealPlan.is_active.is_(True))
        .order_by(MealPlan.id.desc())
    )
    if plan is None:
        raise AppError(ErrorCode.NOT_FOUND, "Faol ovqatlanish rejasi topilmadi", status_code=404)
    return _serialize_plan(db, plan)


@plans_router.get(
    "/{plan_id}",
    response_model=MealPlanOut,
    summary="Tanlangan ovqatlanish rejasini ko'rish",
    responses=error_responses(401, 404),
)
def get_meal_plan(
    plan_id: int,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> MealPlanOut:
    """Get a specific meal plan owned by the authenticated user."""
    plan = _get_owned_plan(db, plan_id, user.id)
    return _serialize_plan(db, plan)


@plans_router.post(
    "/{plan_id}/items/{item_id}/swap",
    response_model=MealPlanOut,
    summary="Bitta taomni makro muvozanatini saqlagan holda almashtirish",
    responses=error_responses(401, 403, 404),
)
def swap_meal_item(
    plan_id: int,
    item_id: int,
    payload: MealSwapIn | None = None,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> MealPlanOut:
    """Swap a single planned meal while keeping the day's calories within ±5%."""
    plan = _get_owned_plan(db, plan_id, user.id)
    if not _is_premium(user) and plan.swaps_used >= 1:
        raise AppError(
            ErrorCode.PREMIUM_REQUIRED,
            "Cheksiz taom almashtirish faqat Premium obuna foydalanuvchilari uchun",
            status_code=403,
        )

    target_item: MealPlanItem | None = None
    for day in plan.days:
        for item in day.items:
            if item.id == item_id:
                target_item = item
                break
        if target_item:
            break

    if target_item is None:
        raise AppError(ErrorCode.NOT_FOUND, "Rejadagi taom topilmadi", status_code=404)

    updated = swap_single_plan_item(
        db,
        plan=plan,
        item=target_item,
        preferred_dish_id=payload.preferred_dish_id if payload else None,
    )
    return _serialize_plan(db, updated)


@plans_router.post(
    "/{plan_id}/days/{day_index}/regenerate",
    response_model=MealPlanOut,
    summary="Butun kunlik taomlar ro'yxatini qayta tuzish",
    responses=error_responses(401, 403, 404),
)
def regenerate_day(
    plan_id: int,
    day_index: int,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> MealPlanOut:
    """Regenerate all meals for a given day_index while preserving ±5% daily kcal balance."""
    plan = _get_owned_plan(db, plan_id, user.id)
    if not _is_premium(user) and plan.swaps_used >= 1:
        raise AppError(
            ErrorCode.PREMIUM_REQUIRED,
            "Cheksiz qayta tuzish faqat Premium obuna foydalanuvchilari uchun",
            status_code=403,
        )

    day = next((d for d in plan.days if d.day_index == day_index), None)
    if day is None:
        raise AppError(ErrorCode.NOT_FOUND, "Reja kuni topilmadi", status_code=404)

    updated = regenerate_plan_day(db, plan=plan, day=day, settings=settings)
    return _serialize_plan(db, updated)


@plans_router.patch(
    "/{plan_id}/items/{item_id}/mode",
    response_model=MealPlanOut,
    summary="Taomni 'uyda pishirish' va 'oshxonadan buyurtma' o'rtasida almashtirish",
    responses=error_responses(401, 404, 422),
)
def toggle_meal_fulfillment_mode(
    plan_id: int,
    item_id: int,
    payload: MealModeUpdateIn,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> MealPlanOut:
    """Toggle a meal item between home_cook and partner_order and rebuild grocery list."""
    plan = _get_owned_plan(db, plan_id, user.id)
    target_item: MealPlanItem | None = None
    for day in plan.days:
        for item in day.items:
            if item.id == item_id:
                target_item = item
                break
        if target_item:
            break

    if target_item is None:
        raise AppError(ErrorCode.NOT_FOUND, "Rejadagi taom topilmadi", status_code=404)

    target_item.fulfillment_mode = payload.fulfillment_mode
    rebuild_grocery_list(db, plan)
    db.commit()
    return _serialize_plan(db, load_full_plan(db, plan.id))


@plans_router.get(
    "/{plan_id}/grocery-list",
    response_model=list[GroceryListItemOut],
    summary="Uyda pishiriladigan taomlardan avtomatik xarid ro'yxati (Premium)",
    responses=error_responses(401, 403, 404),
)
def get_grocery_list(
    plan_id: int,
    user: User = Depends(require_db_premium),
    db: Session = Depends(get_db),
) -> list[GroceryListItemOut]:
    """Return deduplicated grocery list items scaled by Family Mode multiplier (Premium only)."""
    plan = _get_owned_plan(db, plan_id, user.id)
    return _serialize_grocery_items(db, plan.grocery_items)


@plans_router.patch(
    "/{plan_id}/grocery-list/{grocery_item_id}",
    response_model=GroceryListItemOut,
    summary="Xarid ro'yxatidagi mahsulotni belgilash (Premium)",
    responses=error_responses(401, 403, 404),
)
def toggle_grocery_item(
    plan_id: int,
    grocery_item_id: int,
    payload: GroceryItemCheckIn,
    user: User = Depends(require_db_premium),
    db: Session = Depends(get_db),
) -> GroceryListItemOut:
    """Persist check-off state for a grocery list item (Premium only)."""
    plan = _get_owned_plan(db, plan_id, user.id)
    item = db.scalar(
        select(GroceryListItem).where(
            GroceryListItem.id == grocery_item_id,
            GroceryListItem.meal_plan_id == plan.id,
        )
    )
    if item is None:
        raise AppError(ErrorCode.NOT_FOUND, "Xarid ro'yxati elementi topilmadi", status_code=404)
    item.is_checked = payload.is_checked
    db.commit()
    db.refresh(item)
    return _serialize_grocery_items(db, [item])[0]


@plans_router.patch(
    "/{plan_id}/family-mode",
    response_model=MealPlanOut,
    summary="Oila rejimi koeffitsiyentini o'zgartirish (Premium)",
    responses=error_responses(401, 403, 404, 422),
)
def update_family_mode(
    plan_id: int,
    payload: FamilyModeUpdateIn,
    user: User = Depends(require_db_premium),
    db: Session = Depends(get_db),
) -> MealPlanOut:
    """Update household multiplier for Family Mode recipe & grocery scaling (Premium only)."""
    plan = _get_owned_plan(db, plan_id, user.id)
    plan.household_multiplier = payload.household_multiplier
    rebuild_grocery_list(db, plan)
    db.commit()
    return _serialize_plan(db, load_full_plan(db, plan.id))
