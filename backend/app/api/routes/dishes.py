import csv
import io

from fastapi import APIRouter, Depends, Query, Response
from sqlalchemy import or_, select
from sqlalchemy.orm import Session, selectinload

from app.api.deps import get_current_user, require_db_roles
from app.core.errors import AppError, ErrorCode, error_responses
from app.core.security import UserRole
from app.core.uzbek import expand_uzbek_search_terms, normalize_uzbek_latin
from app.db.models.auth import User
from app.db.models.dish import (
    CustomRecipe,
    CustomRecipeIngredient,
    Dish,
    DishIngredient,
    DishVariant,
    Ingredient,
)
from app.db.session import get_db
from app.schemas.dish import (
    CustomRecipeCreateIn,
    CustomRecipeIngredientOut,
    CustomRecipeOut,
    DishBulkImportIn,
    DishBulkImportOut,
    DishCreateIn,
    DishDetailOut,
    DishIngredientOut,
    DishListOut,
    DishSummaryOut,
    DishUpdateIn,
    DishVariantOut,
    IngredientOut,
    RecipeIngredientIn,
    RecipeNutritionPreviewIn,
    RecipeNutritionSummaryOut,
)

dishes_router = APIRouter(tags=["Dishes"])


def _to_variant_out(variant: DishVariant) -> DishVariantOut:
    factor = variant.portion_weight_g / 100.0
    return DishVariantOut(
        id=variant.id,
        name_uz=variant.name_uz,
        context_type=variant.context_type,
        fat_profile=variant.fat_profile,
        meat_type=variant.meat_type,
        portion_unit=variant.portion_unit,
        portion_weight_g=variant.portion_weight_g,
        kcal_per_100g=variant.kcal_per_100g,
        protein_g_per_100g=variant.protein_g_per_100g,
        fat_g_per_100g=variant.fat_g_per_100g,
        carbs_g_per_100g=variant.carbs_g_per_100g,
        fiber_g_per_100g=variant.fiber_g_per_100g,
        portion_kcal=round(variant.kcal_per_100g * factor),
        portion_protein_g=round(variant.protein_g_per_100g * factor, 1),
        portion_fat_g=round(variant.fat_g_per_100g * factor, 1),
        portion_carbs_g=round(variant.carbs_g_per_100g * factor, 1),
        portion_fiber_g=round(variant.fiber_g_per_100g * factor, 1),
        estimated_price_uzs=variant.estimated_price_uzs,
    )


def _to_dish_summary(dish: Dish) -> DishSummaryOut:
    return DishSummaryOut(
        id=dish.id,
        slug=dish.slug,
        name_uz=dish.name_uz,
        synonyms=dish.synonyms,
        category=dish.category,
        meal_slots=dish.meal_slots,
        prep_time_min=dish.prep_time_min,
        kcal_per_100g=dish.kcal_per_100g,
        protein_g_per_100g=dish.protein_g_per_100g,
        fat_g_per_100g=dish.fat_g_per_100g,
        carbs_g_per_100g=dish.carbs_g_per_100g,
        fiber_g_per_100g=dish.fiber_g_per_100g,
        default_portion_unit=dish.default_portion_unit,
        default_portion_g=dish.default_portion_g,
        default_portion_kcal=round(dish.kcal_per_100g * dish.default_portion_g / 100.0),
        allergens=dish.allergens,
        seasonality_tag=dish.seasonality_tag,
        estimated_cost_uzs=dish.estimated_cost_uzs,
        image_url=dish.image_url,
        verified_by_dietitian=dish.verified_by_dietitian,
    )


def _to_dish_detail(dish: Dish) -> DishDetailOut:
    summary = _to_dish_summary(dish)
    return DishDetailOut(
        **summary.model_dump(),
        description_uz=dish.description_uz,
        local_availability=dish.local_availability,
        recipe_steps_uz=dish.recipe_steps_uz,
        variants=[_to_variant_out(v) for v in dish.variants],
        ingredients=[DishIngredientOut.model_validate(i) for i in dish.ingredients],
    )


def _compute_recipe_nutrition(
    db: Session,
    servings_count: int,
    lines: list[RecipeIngredientIn],
) -> tuple[RecipeNutritionSummaryOut, list[tuple[Ingredient, float]]]:
    ingredient_ids = [line.ingredient_id for line in lines]
    rows = db.scalars(select(Ingredient).where(Ingredient.id.in_(ingredient_ids))).all()
    by_id = {row.id: row for row in rows}

    total_weight_g = 0.0
    total_kcal = 0.0
    total_p = 0.0
    total_f = 0.0
    total_c = 0.0
    total_fib = 0.0
    resolved: list[tuple[Ingredient, float]] = []

    for line in lines:
        ing = by_id.get(line.ingredient_id)
        if ing is None:
            raise AppError(
                ErrorCode.NOT_FOUND,
                f"Masalliq topilmadi (id={line.ingredient_id})",
                status_code=404,
            )
        factor = line.weight_g / 100.0
        total_weight_g += line.weight_g
        total_kcal += ing.kcal_per_100g * factor
        total_p += ing.protein_per_100g * factor
        total_f += ing.fat_per_100g * factor
        total_c += ing.carbs_per_100g * factor
        total_fib += ing.fiber_per_100g * factor
        resolved.append((ing, line.weight_g))

    per_100_factor = 100.0 / total_weight_g
    summary = RecipeNutritionSummaryOut(
        servings_count=servings_count,
        total_weight_g=round(total_weight_g, 1),
        kcal_per_100g=round(total_kcal * per_100_factor, 1),
        protein_g_per_100g=round(total_p * per_100_factor, 1),
        fat_g_per_100g=round(total_f * per_100_factor, 1),
        carbs_g_per_100g=round(total_c * per_100_factor, 1),
        fiber_g_per_100g=round(total_fib * per_100_factor, 1),
        per_serving_weight_g=round(total_weight_g / servings_count, 1),
        per_serving_kcal=round(total_kcal / servings_count, 1),
        per_serving_protein_g=round(total_p / servings_count, 1),
        per_serving_fat_g=round(total_f / servings_count, 1),
        per_serving_carbs_g=round(total_c / servings_count, 1),
        per_serving_fiber_g=round(total_fib / servings_count, 1),
    )
    return summary, resolved


def _create_dish_record(db: Session, payload: DishCreateIn, created_by_user_id: int | None) -> Dish:
    synonyms = list(dict.fromkeys(payload.synonyms))
    search_blob = " ".join([payload.name_uz, *synonyms, payload.category])
    dish = Dish(
        slug=payload.slug.strip().lower(),
        name_uz=payload.name_uz.strip(),
        name_normalized=normalize_uzbek_latin(payload.name_uz),
        synonyms=synonyms,
        search_text_normalized=normalize_uzbek_latin(search_blob),
        category=payload.category,
        meal_slots=list(payload.meal_slots),
        prep_time_min=payload.prep_time_min,
        description_uz=payload.description_uz,
        kcal_per_100g=payload.kcal_per_100g,
        protein_g_per_100g=payload.protein_g_per_100g,
        fat_g_per_100g=payload.fat_g_per_100g,
        carbs_g_per_100g=payload.carbs_g_per_100g,
        fiber_g_per_100g=payload.fiber_g_per_100g,
        default_portion_unit=payload.default_portion_unit,
        default_portion_g=payload.default_portion_g,
        recipe_steps_uz=payload.recipe_steps_uz,
        allergens=payload.allergens,
        seasonality_tag=payload.seasonality_tag,
        local_availability=payload.local_availability,
        estimated_cost_uzs=payload.estimated_cost_uzs,
        image_url=payload.image_url,
        verified_by_dietitian=payload.verified_by_dietitian,
        created_by_user_id=created_by_user_id,
    )
    db.add(dish)
    db.flush()

    for var in payload.variants:
        db.add(
            DishVariant(
                dish_id=dish.id,
                name_uz=var.name_uz,
                context_type=var.context_type,
                fat_profile=var.fat_profile,
                meat_type=var.meat_type,
                portion_unit=var.portion_unit,
                portion_weight_g=var.portion_weight_g,
                kcal_per_100g=var.kcal_per_100g,
                protein_g_per_100g=var.protein_g_per_100g,
                fat_g_per_100g=var.fat_g_per_100g,
                carbs_g_per_100g=var.carbs_g_per_100g,
                fiber_g_per_100g=var.fiber_g_per_100g,
                estimated_price_uzs=var.estimated_price_uzs,
            )
        )

    for ing in payload.ingredients:
        db.add(
            DishIngredient(
                dish_id=dish.id,
                ingredient_name_uz=ing.ingredient_name_uz,
                weight_g=ing.weight_g,
            )
        )

    return dish


@dishes_router.get(
    "/api/v1/dishes",
    response_model=DishListOut,
    summary="O'zbek taomlari bazasidan qidirish (apostrof va sinonim normallashtirish bilan)",
)
def search_dishes(
    q: str | None = Query(default=None, description="Taom nomi yoki sinonimi"),
    category: str | None = Query(default=None),
    meal_slot: str | None = Query(default=None),
    exclude_allergen: list[str] | None = Query(default=None),
    verified_only: bool = Query(default=False),
    max_kcal_per_100g: float | None = Query(default=None, ge=0),
    limit: int = Query(default=20, ge=1, le=100),
    offset: int = Query(default=0, ge=0),
    db: Session = Depends(get_db),
) -> DishListOut:
    """Search canonical Uzbek dishes using apostrophe-normalized Latin + synonym matching."""
    stmt = select(Dish).where(Dish.is_archived.is_(False))
    if category:
        stmt = stmt.where(Dish.category == category)
    if verified_only:
        stmt = stmt.where(Dish.verified_by_dietitian.is_(True))
    if max_kcal_per_100g is not None:
        stmt = stmt.where(Dish.kcal_per_100g <= max_kcal_per_100g)

    if q:
        terms = expand_uzbek_search_terms(q)
        if terms:
            stmt = stmt.where(
                or_(*[Dish.search_text_normalized.contains(term) for term in terms])
            )

    rows = db.scalars(stmt.order_by(Dish.id.asc())).all()

    # Filter JSON array fields cleanly in Python for SQLite/Postgres portability
    excluded = {normalize_uzbek_latin(a) for a in (exclude_allergen or []) if a.strip()}
    filtered: list[Dish] = []
    for dish in rows:
        if meal_slot and meal_slot not in dish.meal_slots:
            continue
        if excluded:
            dish_allergens = {normalize_uzbek_latin(a) for a in dish.allergens}
            if dish_allergens & excluded:
                continue
        filtered.append(dish)

    total = len(filtered)
    paged = filtered[offset : offset + limit]
    return DishListOut(
        items=[_to_dish_summary(d) for d in paged],
        total=total,
        limit=limit,
        offset=offset,
    )


@dishes_router.get(
    "/api/v1/dishes/{dish_id}",
    response_model=DishDetailOut,
    summary="Taom haqida to'liq ma'lumot, variantlar va masalliqlar",
    responses=error_responses(404),
)
def get_dish_detail(dish_id: int, db: Session = Depends(get_db)) -> DishDetailOut:
    """Return full dish details including home/restaurant variants and gram breakdown."""
    dish = db.scalar(
        select(Dish)
        .options(selectinload(Dish.variants), selectinload(Dish.ingredients))
        .where(Dish.id == dish_id, Dish.is_archived.is_(False))
    )
    if dish is None:
        raise AppError(ErrorCode.NOT_FOUND, "Taom topilmadi", status_code=404)
    return _to_dish_detail(dish)


@dishes_router.get(
    "/api/v1/ingredients",
    response_model=list[IngredientOut],
    summary="Mahalliy masalliqlar ro'yxati va qidiruvi",
)
def list_ingredients(
    q: str | None = Query(default=None),
    limit: int = Query(default=50, ge=1, le=200),
    db: Session = Depends(get_db),
) -> list[IngredientOut]:
    """List or search canonical Uzbek ingredients for custom recipe building."""
    stmt = select(Ingredient)
    if q:
        norm = normalize_uzbek_latin(q)
        if norm:
            stmt = stmt.where(Ingredient.name_normalized.contains(norm))
    rows = db.scalars(stmt.order_by(Ingredient.id.asc()).limit(limit)).all()
    return [IngredientOut.model_validate(r) for r in rows]


@dishes_router.post(
    "/api/v1/recipes/preview-nutrition",
    response_model=RecipeNutritionSummaryOut,
    summary="Shaxsiy retsept ozuqaviy qiymatini jonli hisoblash",
    responses=error_responses(401, 404, 422),
)
def preview_recipe_nutrition(
    payload: RecipeNutritionPreviewIn,
    _user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> RecipeNutritionSummaryOut:
    """Compute live per-100g and per-serving nutrition from ingredient weights."""
    summary, _ = _compute_recipe_nutrition(db, payload.servings_count, payload.ingredients)
    return summary


@dishes_router.post(
    "/api/v1/recipes",
    response_model=CustomRecipeOut,
    status_code=201,
    summary="Foydalanuvchining shaxsiy retseptini yaratish",
    responses=error_responses(401, 404, 422),
)
def create_custom_recipe(
    payload: CustomRecipeCreateIn,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> CustomRecipeOut:
    """Create a personal recipe with automatic per-100g and per-serving nutrition."""
    summary, resolved = _compute_recipe_nutrition(
        db, payload.servings_count, payload.ingredients
    )
    recipe = CustomRecipe(
        user_id=user.id,
        name_uz=payload.name_uz.strip(),
        name_normalized=normalize_uzbek_latin(payload.name_uz),
        portion_unit=payload.portion_unit,
        servings_count=payload.servings_count,
        total_weight_g=summary.total_weight_g,
        kcal_per_100g=summary.kcal_per_100g,
        protein_g_per_100g=summary.protein_g_per_100g,
        fat_g_per_100g=summary.fat_g_per_100g,
        carbs_g_per_100g=summary.carbs_g_per_100g,
        fiber_g_per_100g=summary.fiber_g_per_100g,
        per_serving_weight_g=summary.per_serving_weight_g,
        per_serving_kcal=summary.per_serving_kcal,
        per_serving_protein_g=summary.per_serving_protein_g,
        per_serving_fat_g=summary.per_serving_fat_g,
        per_serving_carbs_g=summary.per_serving_carbs_g,
        per_serving_fiber_g=summary.per_serving_fiber_g,
        recipe_steps_uz=payload.recipe_steps_uz,
    )
    db.add(recipe)
    db.flush()

    for ing, weight_g in resolved:
        db.add(
            CustomRecipeIngredient(
                recipe_id=recipe.id,
                ingredient_id=ing.id,
                ingredient_name_uz=ing.name_uz,
                weight_g=weight_g,
            )
        )

    db.commit()
    loaded = db.scalar(
        select(CustomRecipe)
        .options(selectinload(CustomRecipe.ingredients))
        .where(CustomRecipe.id == recipe.id)
    )
    assert loaded is not None
    return CustomRecipeOut(
        **{
            k: getattr(loaded, k)
            for k in (
                "id",
                "user_id",
                "name_uz",
                "portion_unit",
                "servings_count",
                "total_weight_g",
                "kcal_per_100g",
                "protein_g_per_100g",
                "fat_g_per_100g",
                "carbs_g_per_100g",
                "fiber_g_per_100g",
                "per_serving_weight_g",
                "per_serving_kcal",
                "per_serving_protein_g",
                "per_serving_fat_g",
                "per_serving_carbs_g",
                "per_serving_fiber_g",
                "recipe_steps_uz",
                "created_at",
            )
        },
        ingredients=[
            CustomRecipeIngredientOut.model_validate(item) for item in loaded.ingredients
        ],
    )


@dishes_router.get(
    "/api/v1/recipes",
    response_model=list[CustomRecipeOut],
    summary="Foydalanuvchining shaxsiy retseptlari",
    responses=error_responses(401),
)
def list_custom_recipes(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> list[CustomRecipeOut]:
    """List non-archived custom recipes owned by the authenticated user."""
    rows = db.scalars(
        select(CustomRecipe)
        .options(selectinload(CustomRecipe.ingredients))
        .where(CustomRecipe.user_id == user.id, CustomRecipe.is_archived.is_(False))
        .order_by(CustomRecipe.id.desc())
    ).all()
    return [CustomRecipeOut.model_validate(r) for r in rows]


@dishes_router.delete(
    "/api/v1/recipes/{recipe_id}",
    status_code=204,
    summary="Shaxsiy retseptni arxivlash",
    responses=error_responses(401, 404),
)
def archive_custom_recipe(
    recipe_id: int,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> Response:
    """Soft-archive a custom recipe so historical food logs remain intact."""
    recipe = db.scalar(
        select(CustomRecipe).where(
            CustomRecipe.id == recipe_id,
            CustomRecipe.user_id == user.id,
            CustomRecipe.is_archived.is_(False),
        )
    )
    if recipe is None:
        raise AppError(ErrorCode.NOT_FOUND, "Shaxsiy retsept topilmadi", status_code=404)
    recipe.is_archived = True
    db.commit()
    return Response(status_code=204)


@dishes_router.post(
    "/api/v1/admin/dishes",
    response_model=DishDetailOut,
    status_code=201,
    tags=["Admin"],
    summary="Asosiy bazaga yangi o'zbek taomi qo'shish (Admin)",
    responses=error_responses(401, 403, 409, 422),
)
def admin_create_dish(
    payload: DishCreateIn,
    admin: User = Depends(require_db_roles(UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> DishDetailOut:
    """Create a canonical dish with variants and ingredients (Admin only)."""
    slug = payload.slug.strip().lower()
    if db.scalar(select(Dish).where(Dish.slug == slug)) is not None:
        raise AppError(ErrorCode.CONFLICT, "Bu slug bilan taom allaqachon mavjud", status_code=409)
    dish = _create_dish_record(db, payload, created_by_user_id=admin.id)
    db.commit()
    loaded = db.scalar(
        select(Dish)
        .options(selectinload(Dish.variants), selectinload(Dish.ingredients))
        .where(Dish.id == dish.id)
    )
    assert loaded is not None
    return _to_dish_detail(loaded)


@dishes_router.patch(
    "/api/v1/admin/dishes/{dish_id}",
    response_model=DishDetailOut,
    tags=["Admin"],
    summary="Taomni tahrirlash, tasdiqlash yoki arxivlash (Admin)",
    responses=error_responses(401, 403, 404),
)
def admin_update_dish(
    dish_id: int,
    payload: DishUpdateIn,
    _admin: User = Depends(require_db_roles(UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> DishDetailOut:
    """Update dish metadata, dietitian verification, or archive status (Admin only)."""
    dish = db.scalar(
        select(Dish)
        .options(selectinload(Dish.variants), selectinload(Dish.ingredients))
        .where(Dish.id == dish_id)
    )
    if dish is None:
        raise AppError(ErrorCode.NOT_FOUND, "Taom topilmadi", status_code=404)

    if payload.name_uz is not None:
        dish.name_uz = payload.name_uz.strip()
        dish.name_normalized = normalize_uzbek_latin(dish.name_uz)
    if payload.synonyms is not None:
        dish.synonyms = list(dict.fromkeys(payload.synonyms))
    if payload.name_uz is not None or payload.synonyms is not None:
        dish.search_text_normalized = normalize_uzbek_latin(
            " ".join([dish.name_uz, *dish.synonyms, dish.category])
        )
    if payload.verified_by_dietitian is not None:
        dish.verified_by_dietitian = payload.verified_by_dietitian
    if payload.estimated_cost_uzs is not None:
        dish.estimated_cost_uzs = payload.estimated_cost_uzs
    if payload.is_archived is not None:
        dish.is_archived = payload.is_archived

    db.commit()
    db.refresh(dish)
    return _to_dish_detail(dish)


@dishes_router.post(
    "/api/v1/admin/dishes/import",
    response_model=DishBulkImportOut,
    status_code=201,
    tags=["Admin"],
    summary="Taomlarni ommaviy JSON import qilish (Admin)",
    responses=error_responses(401, 403, 422),
)
def admin_import_dishes(
    payload: DishBulkImportIn,
    admin: User = Depends(require_db_roles(UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> DishBulkImportOut:
    """Bulk-import canonical Uzbek dishes skipping duplicate slugs (Admin only)."""
    existing_slugs = set(db.scalars(select(Dish.slug)).all())
    created = 0
    skipped: list[str] = []
    for item in payload.dishes:
        slug = item.slug.strip().lower()
        if slug in existing_slugs:
            skipped.append(slug)
            continue
        _create_dish_record(db, item, created_by_user_id=admin.id)
        existing_slugs.add(slug)
        created += 1
    db.commit()
    return DishBulkImportOut(created_count=created, skipped_existing_slugs=skipped)


@dishes_router.get(
    "/api/v1/admin/dishes/export",
    tags=["Admin"],
    summary="Asosiy taomlar bazasini JSON yoki CSV formatda eksport qilish (Admin)",
    responses=error_responses(401, 403),
)
def admin_export_dishes(
    export_format: str = Query(default="json", pattern="^(json|csv)$"),
    _admin: User = Depends(require_db_roles(UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> Response:
    """Export canonical Uzbek dishes as JSON or CSV (Admin only)."""
    dishes = db.scalars(select(Dish).where(Dish.is_archived.is_(False)).order_by(Dish.id.asc())).all()
    if export_format == "csv":
        buf = io.StringIO()
        writer = csv.writer(buf)
        writer.writerow(
            [
                "id",
                "slug",
                "name_uz",
                "category",
                "kcal_per_100g",
                "protein_g_per_100g",
                "fat_g_per_100g",
                "carbs_g_per_100g",
                "default_portion_unit",
                "default_portion_g",
                "estimated_cost_uzs",
                "verified_by_dietitian",
            ]
        )
        for d in dishes:
            writer.writerow(
                [
                    d.id,
                    d.slug,
                    d.name_uz,
                    d.category,
                    d.kcal_per_100g,
                    d.protein_g_per_100g,
                    d.fat_g_per_100g,
                    d.carbs_g_per_100g,
                    d.default_portion_unit,
                    d.default_portion_g,
                    d.estimated_cost_uzs,
                    d.verified_by_dietitian,
                ]
            )
        return Response(
            content=buf.getvalue(),
            media_type="text/csv; charset=utf-8",
            headers={"Content-Disposition": "attachment; filename=uzbek_dishes.csv"},
        )

    import json

    payload = [_to_dish_summary(d).model_dump() for d in dishes]
    return Response(
        content=json.dumps(payload, ensure_ascii=False, indent=2),
        media_type="application/json; charset=utf-8",
    )
