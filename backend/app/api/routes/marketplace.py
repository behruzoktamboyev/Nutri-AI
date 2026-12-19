import math

from fastapi import APIRouter, Depends, Header, Query
from sqlalchemy import select
from sqlalchemy.orm import Session, selectinload

from app.api.deps import get_current_user, require_db_roles
from app.core.config import Settings, get_settings
from app.core.errors import AppError, ErrorCode, error_responses
from app.core.money import ensure_int_uzs, format_uzs
from app.core.security import UserRole, decode_access_token
from app.core.uzbek import normalize_uzbek_latin
from app.db.models.auth import User
from app.db.models.dish import Dish
from app.db.models.log import FoodLog
from app.db.models.marketplace import KitchenMenuItem, PartnerKitchen
from app.db.models.plan import MealPlan, MealPlanDay, MealPlanItem
from app.db.models.platform import DeliveryZone
from app.db.models.profile import UserProfile
from app.db.session import get_db
from app.schemas.marketplace import (
    KitchenDetailOut,
    KitchenMenuItemOut,
    KitchenSummaryOut,
    MealBoxCheckoutIn,
    MenuItemCreateIn,
    OrderOut,
    PlanMatchItemOut,
    PlanMatchLinkIn,
)
from app.services.meal_planner import rebuild_grocery_list
from app.services.order_service import create_order_with_snapshot, serialize_order

marketplace_router = APIRouter(prefix="/api/v1/marketplace", tags=["Marketplace"])


def _serialize_menu_item(
    item: KitchenMenuItem,
    kitchen_name_uz: str | None = None,
) -> KitchenMenuItemOut:
    return KitchenMenuItemOut(
        id=item.id,
        kitchen_id=item.kitchen_id,
        kitchen_name_uz=kitchen_name_uz,
        dish_id=item.dish_id,
        title_uz=item.title_uz,
        description_uz=item.description_uz,
        category=item.category,
        meal_slot=item.meal_slot,
        dietary_tags=item.dietary_tags,
        ingredients_uz=item.ingredients_uz,
        allergens=item.allergens,
        image_url=item.image_url,
        weight_g=item.weight_g,
        kcal=item.kcal,
        protein_g=item.protein_g,
        fat_g=item.fat_g,
        carbs_g=item.carbs_g,
        price_uzs=item.price_uzs,
        price_formatted=format_uzs(item.price_uzs),
        daily_stock_qty=item.daily_stock_qty,
        is_published=item.is_published,
    )


def _validate_portion_standard(payload: MenuItemCreateIn) -> None:
    """Enforce mandatory standardized portion & macro fields before publishing."""
    missing: list[str] = []
    if payload.weight_g is None or payload.weight_g <= 0:
        missing.append("weight_g (> 0)")
    if payload.kcal is None or payload.kcal <= 0:
        missing.append("kcal (> 0)")
    if payload.protein_g is None or payload.protein_g < 0:
        missing.append("protein_g")
    if payload.fat_g is None or payload.fat_g < 0:
        missing.append("fat_g")
    if payload.carbs_g is None or payload.carbs_g < 0:
        missing.append("carbs_g")
    if len(payload.ingredients_uz) == 0:
        missing.append("ingredients_uz")
    if payload.price_uzs is None or payload.price_uzs <= 0:
        missing.append("price_uzs (> 0)")
    if payload.daily_stock_qty is None or payload.daily_stock_qty < 0:
        missing.append("daily_stock_qty (>= 0)")

    if payload.is_published and missing:
        raise AppError(
            ErrorCode.VALIDATION_ERROR,
            "Porsiya standarti to'liq emas: majburiy vazn, makro, masalliqlar, narx va qoldiq maydonlarini to'ldiring",
            status_code=422,
            details={"missing_or_invalid": missing},
        )


def _optional_user_from_header(
    authorization: str | None,
    db: Session,
    settings: Settings,
) -> User | None:
    if not authorization or not authorization.startswith("Bearer "):
        return None
    token = authorization.removeprefix("Bearer ").strip()
    if not token:
        return None
    actor = decode_access_token(token, settings=settings)
    return db.get(User, actor.user_id)


@marketplace_router.get(
    "/kitchens",
    response_model=list[KitchenSummaryOut],
    summary="Urganchdagi tasdiqlangan hamkor oshxonalar ro'yxati",
)
def list_partner_kitchens(
    delivery_zone_id: int | None = Query(default=None),
    max_prep_minutes: int | None = Query(default=None, ge=5),
    min_rating: float | None = Query(default=None, ge=0, le=5),
    q: str | None = Query(default=None),
    db: Session = Depends(get_db),
) -> list[KitchenSummaryOut]:
    """List approved Urganch partner kitchens with optional zone, prep time, and rating filters."""
    kitchens = db.scalars(
        select(PartnerKitchen)
        .where(
            PartnerKitchen.approval_status == "approved",
            PartnerKitchen.is_active.is_(True),
        )
        .order_by(PartnerKitchen.rating.desc(), PartnerKitchen.id.asc())
    ).all()

    q_norm = normalize_uzbek_latin(q) if q else ""
    filtered: list[PartnerKitchen] = []
    for k in kitchens:
        if delivery_zone_id is not None and delivery_zone_id not in (k.served_zone_ids or []):
            continue
        if max_prep_minutes is not None and k.avg_prep_minutes > max_prep_minutes:
            continue
        if min_rating is not None and k.rating < min_rating:
            continue
        if q_norm and q_norm not in normalize_uzbek_latin(f"{k.name_uz} {k.description_uz}"):
            continue
        filtered.append(k)

    return [KitchenSummaryOut.model_validate(k) for k in filtered]


@marketplace_router.get(
    "/kitchens/{kitchen_id}",
    response_model=KitchenDetailOut,
    summary="Hamkor oshxona profili va standartlashtirilgan menyusi",
    responses=error_responses(404),
)
def get_partner_kitchen_detail(
    kitchen_id: int,
    db: Session = Depends(get_db),
) -> KitchenDetailOut:
    """Return a partner kitchen and its published standardized-portion menu items."""
    kitchen = db.scalar(
        select(PartnerKitchen)
        .options(selectinload(PartnerKitchen.menu_items))
        .where(
            PartnerKitchen.id == kitchen_id,
            PartnerKitchen.approval_status == "approved",
            PartnerKitchen.is_active.is_(True),
        )
    )
    if kitchen is None:
        raise AppError(ErrorCode.NOT_FOUND, "Hamkor oshxona topilmadi", status_code=404)

    items_out = [
        _serialize_menu_item(item, kitchen.name_uz)
        for item in kitchen.menu_items
        if item.is_published and not item.is_archived
    ]
    summary = KitchenSummaryOut.model_validate(kitchen)
    return KitchenDetailOut(**summary.model_dump(), menu_items=items_out)


@marketplace_router.get(
    "/menu-items",
    response_model=list[KitchenMenuItemOut],
    summary="Standartlashtirilgan porsiyali taomlarni qidirish va filtrlash",
    responses=error_responses(401),
)
def browse_menu_items(
    delivery_zone_id: int | None = Query(default=None),
    kitchen_id: int | None = Query(default=None),
    min_kcal: int | None = Query(default=None, ge=0),
    max_kcal: int | None = Query(default=None, ge=0),
    min_protein_g: float | None = Query(default=None, ge=0),
    dietary_tag: str | None = Query(default=None),
    exclude_allergen: list[str] | None = Query(default=None),
    max_price_uzs: int | None = Query(default=None, ge=0),
    max_prep_minutes: int | None = Query(default=None, ge=5),
    min_rating: float | None = Query(default=None, ge=0, le=5),
    meal_slot: str | None = Query(default=None),
    fits_remaining_macros: bool = Query(default=False),
    q: str | None = Query(default=None),
    authorization: str | None = Header(default=None),
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> list[KitchenMenuItemOut]:
    """Browse standardized menu items with macro, zone, price, allergen, and remaining-macro filters."""
    remaining_kcal_cap: int | None = None
    if fits_remaining_macros:
        user = _optional_user_from_header(authorization, db, settings)
        if user is None:
            raise AppError(
                ErrorCode.UNAUTHORIZED,
                "'Bugungi qolgan makrolarimga mos' filtri uchun tizimga kiring",
                status_code=401,
            )
        from datetime import date

        profile = db.scalar(select(UserProfile).where(UserProfile.user_id == user.id))
        target_kcal = (
            (profile.manual_target_kcal or profile.calculated_target_kcal) if profile else 2000
        )
        today_logs = db.scalars(
            select(FoodLog).where(
                FoodLog.user_id == user.id, FoodLog.logged_date == date.today()
            )
        ).all()
        consumed_kcal = sum(l.kcal for l in today_logs)
        remaining_kcal_cap = max(0, target_kcal - consumed_kcal)

    kitchens = db.scalars(
        select(PartnerKitchen).where(
            PartnerKitchen.approval_status == "approved",
            PartnerKitchen.is_active.is_(True),
        )
    ).all()
    kitchen_map = {k.id: k for k in kitchens}

    stmt = select(KitchenMenuItem).where(
        KitchenMenuItem.is_published.is_(True),
        KitchenMenuItem.is_archived.is_(False),
    )
    if kitchen_id is not None:
        stmt = stmt.where(KitchenMenuItem.kitchen_id == kitchen_id)
    if min_kcal is not None:
        stmt = stmt.where(KitchenMenuItem.kcal >= min_kcal)
    if max_kcal is not None:
        stmt = stmt.where(KitchenMenuItem.kcal <= max_kcal)
    if min_protein_g is not None:
        stmt = stmt.where(KitchenMenuItem.protein_g >= min_protein_g)
    if max_price_uzs is not None:
        stmt = stmt.where(KitchenMenuItem.price_uzs <= max_price_uzs)
    if meal_slot:
        stmt = stmt.where(KitchenMenuItem.meal_slot == meal_slot)

    items = db.scalars(stmt.order_by(KitchenMenuItem.id.asc())).all()
    excluded = {normalize_uzbek_latin(a) for a in (exclude_allergen or []) if a.strip()}
    q_norm = normalize_uzbek_latin(q) if q else ""
    tag_norm = normalize_uzbek_latin(dietary_tag) if dietary_tag else ""

    results: list[KitchenMenuItemOut] = []
    for item in items:
        kitchen = kitchen_map.get(item.kitchen_id)
        if kitchen is None:
            continue
        if delivery_zone_id is not None and delivery_zone_id not in (kitchen.served_zone_ids or []):
            continue
        if max_prep_minutes is not None and kitchen.avg_prep_minutes > max_prep_minutes:
            continue
        if min_rating is not None and kitchen.rating < min_rating:
            continue
        if tag_norm and tag_norm not in {normalize_uzbek_latin(t) for t in item.dietary_tags}:
            continue
        if excluded and excluded & {normalize_uzbek_latin(a) for a in item.allergens}:
            continue
        if q_norm and q_norm not in normalize_uzbek_latin(
            f"{item.title_uz} {' '.join(item.ingredients_uz)}"
        ):
            continue
        if remaining_kcal_cap is not None and item.kcal > remaining_kcal_cap:
            continue
        results.append(_serialize_menu_item(item, kitchen.name_uz))

    return results


@marketplace_router.post(
    "/kitchens/{kitchen_id}/menu-items",
    response_model=KitchenMenuItemOut,
    status_code=201,
    summary="Standartlashtirilgan menyu taomi yaratish (qattiq porsiya nazorati bilan)",
    responses=error_responses(401, 403, 404, 422),
)
def create_kitchen_menu_item(
    kitchen_id: int,
    payload: MenuItemCreateIn,
    actor: User = Depends(require_db_roles(UserRole.KITCHEN, UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> KitchenMenuItemOut:
    """Create a kitchen menu item; blocks publishing unless weight/macros/price/stock are complete."""
    kitchen = db.get(PartnerKitchen, kitchen_id)
    if kitchen is None:
        raise AppError(ErrorCode.NOT_FOUND, "Oshxona topilmadi", status_code=404)
    if UserRole(actor.role) == UserRole.KITCHEN and kitchen.owner_user_id != actor.id:
        raise AppError(
            ErrorCode.FORBIDDEN_ROLE,
            "Siz faqat o'zingizga tegishli oshxona menyusini boshqarishingiz mumkin",
            status_code=403,
        )

    _validate_portion_standard(payload)

    menu_item = KitchenMenuItem(
        kitchen_id=kitchen.id,
        dish_id=payload.dish_id,
        title_uz=payload.title_uz.strip(),
        description_uz=payload.description_uz,
        category=payload.category,
        meal_slot=payload.meal_slot,
        dietary_tags=payload.dietary_tags,
        ingredients_uz=payload.ingredients_uz,
        allergens=payload.allergens,
        image_url=payload.image_url,
        weight_g=payload.weight_g or 0,
        kcal=payload.kcal or 0,
        protein_g=payload.protein_g or 0.0,
        fat_g=payload.fat_g or 0.0,
        carbs_g=payload.carbs_g or 0.0,
        price_uzs=ensure_int_uzs(payload.price_uzs or 0, "price_uzs"),
        daily_stock_qty=payload.daily_stock_qty or 0,
        is_published=payload.is_published,
    )
    db.add(menu_item)
    db.commit()
    db.refresh(menu_item)
    return _serialize_menu_item(menu_item, kitchen.name_uz)


@marketplace_router.get(
    "/meal-plan-matches/{plan_item_id}",
    response_model=list[PlanMatchItemOut],
    summary="Rejadagi taomga ±10% kcal doirasida mos keladigan oshxona taomlari",
    responses=error_responses(401, 404),
)
def find_matching_kitchen_items_for_plan(
    plan_item_id: int,
    delivery_zone_id: int | None = Query(default=None),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> list[PlanMatchItemOut]:
    """Find published kitchen menu items within ±10% kcal of a planned meal item."""
    plan_item = db.scalar(
        select(MealPlanItem)
        .join(MealPlanDay, MealPlanItem.meal_plan_day_id == MealPlanDay.id)
        .join(MealPlan, MealPlanDay.meal_plan_id == MealPlan.id)
        .where(MealPlanItem.id == plan_item_id, MealPlan.user_id == user.id)
    )
    if plan_item is None:
        raise AppError(ErrorCode.NOT_FOUND, "Rejadagi taom topilmadi", status_code=404)

    low_kcal = math.ceil(plan_item.kcal * 0.9)
    high_kcal = math.floor(plan_item.kcal * 1.1)

    kitchens = {
        k.id: k
        for k in db.scalars(
            select(PartnerKitchen).where(
                PartnerKitchen.approval_status == "approved",
                PartnerKitchen.is_active.is_(True),
            )
        ).all()
    }
    candidates = db.scalars(
        select(KitchenMenuItem).where(
            KitchenMenuItem.is_published.is_(True),
            KitchenMenuItem.is_archived.is_(False),
            KitchenMenuItem.daily_stock_qty > 0,
            KitchenMenuItem.kcal >= low_kcal,
            KitchenMenuItem.kcal <= high_kcal,
        )
    ).all()

    matches: list[PlanMatchItemOut] = []
    for cand in candidates:
        kitchen = kitchens.get(cand.kitchen_id)
        if kitchen is None:
            continue
        if delivery_zone_id is not None and delivery_zone_id not in (kitchen.served_zone_ids or []):
            continue
        diff = cand.kcal - plan_item.kcal
        diff_pct = round((abs(diff) / max(1, plan_item.kcal)) * 100.0, 1)
        matches.append(
            PlanMatchItemOut(
                menu_item=_serialize_menu_item(cand, kitchen.name_uz),
                kcal_diff=diff,
                kcal_diff_pct=diff_pct,
            )
        )

    matches.sort(key=lambda m: abs(m.kcal_diff))
    return matches


@marketplace_router.post(
    "/meal-plan-matches/{plan_item_id}/link",
    summary="Rejadagi taomni ±10% kcal oshxona taomiga ulash",
    responses=error_responses(401, 404, 422),
)
def link_plan_item_to_kitchen_item(
    plan_item_id: int,
    payload: PlanMatchLinkIn,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict[str, object]:
    """Switch a planned meal item to partner_order and align its macros with a kitchen item."""
    plan_item = db.scalar(
        select(MealPlanItem)
        .join(MealPlanDay, MealPlanItem.meal_plan_day_id == MealPlanDay.id)
        .join(MealPlan, MealPlanDay.meal_plan_id == MealPlan.id)
        .where(MealPlanItem.id == plan_item_id, MealPlan.user_id == user.id)
    )
    if plan_item is None:
        raise AppError(ErrorCode.NOT_FOUND, "Rejadagi taom topilmadi", status_code=404)

    menu_item = db.get(KitchenMenuItem, payload.menu_item_id)
    if menu_item is None or not menu_item.is_published or menu_item.is_archived:
        raise AppError(ErrorCode.NOT_FOUND, "Oshxona taomi topilmadi", status_code=404)

    if abs(menu_item.kcal - plan_item.kcal) > max(30, plan_item.kcal * 0.1):
        raise AppError(
            ErrorCode.VALIDATION_ERROR,
            "Tanlangan oshxona taomi rejadagi kaloriyadan ±10% dan ko'p farq qiladi",
            status_code=422,
        )

    plan_item.fulfillment_mode = "partner_order"
    if menu_item.dish_id and db.get(Dish, menu_item.dish_id) is not None:
        plan_item.dish_id = menu_item.dish_id
    plan_item.weight_g = menu_item.weight_g
    plan_item.kcal = menu_item.kcal
    plan_item.protein_g = menu_item.protein_g
    plan_item.fat_g = menu_item.fat_g
    plan_item.carbs_g = menu_item.carbs_g

    day = plan_item.meal_plan_day
    day.total_kcal = sum(i.kcal for i in day.items)
    day.total_protein_g = round(sum(i.protein_g for i in day.items), 1)
    day.total_fat_g = round(sum(i.fat_g for i in day.items), 1)
    day.total_carbs_g = round(sum(i.carbs_g for i in day.items), 1)

    plan = db.scalar(
        select(MealPlan)
        .options(
            selectinload(MealPlan.days).selectinload(MealPlanDay.items),
            selectinload(MealPlan.grocery_items),
        )
        .where(MealPlan.id == day.meal_plan_id)
    )
    if plan is not None:
        rebuild_grocery_list(db, plan)

    db.commit()
    return {
        "linked": True,
        "plan_item_id": plan_item.id,
        "menu_item_id": menu_item.id,
        "fulfillment_mode": plan_item.fulfillment_mode,
        "kcal": plan_item.kcal,
    }


@marketplace_router.post(
    "/meal-boxes/checkout",
    response_model=OrderOut,
    status_code=201,
    summary="Ko'p kunlik/haftalik taom qutisi (meal-box bundle) buyurtmasini rasmiylashtirish",
    responses=error_responses(401, 404, 409, 422),
)
def checkout_meal_box_bundle(
    payload: MealBoxCheckoutIn,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> OrderOut:
    """Create a multi-day standardized meal-box bundle order with immutable snapshots."""
    kitchen = db.get(PartnerKitchen, payload.kitchen_id)
    if kitchen is None or not kitchen.is_active or kitchen.approval_status != "approved":
        raise AppError(ErrorCode.NOT_FOUND, "Hamkor oshxona topilmadi", status_code=404)

    zone = db.get(DeliveryZone, payload.delivery_zone_id)
    if zone is None or not zone.is_active:
        raise AppError(ErrorCode.NOT_FOUND, "Yetkazib berish zonasi topilmadi", status_code=404)

    menu_items = db.scalars(
        select(KitchenMenuItem).where(KitchenMenuItem.id.in_(payload.menu_item_ids))
    ).all()
    by_id = {m.id: m for m in menu_items}
    line_specs: list[tuple[KitchenMenuItem, int]] = []
    for mid in payload.menu_item_ids:
        mi = by_id.get(mid)
        if mi is None:
            raise AppError(ErrorCode.NOT_FOUND, f"Menyu taomi topilmadi (id={mid})", status_code=404)
        line_specs.append((mi, payload.bundle_days))

    order, _ = create_order_with_snapshot(
        db,
        user_id=user.id,
        kitchen=kitchen,
        zone=zone,
        delivery_address_uz=payload.delivery_address_uz,
        delivery_slot=payload.delivery_slot,
        meal_slot="tushlik",
        payment_method=payload.payment_method,
        notes=payload.notes or f"{payload.bundle_days} kunlik standart taom qutisi",
        line_specs=line_specs,
        settings=settings,
        is_bundle=True,
        bundle_days=payload.bundle_days,
    )
    db.commit()
    return serialize_order(db, order)
