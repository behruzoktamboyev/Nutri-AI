import calendar
from datetime import date, timedelta
from typing import Literal

from fastapi import APIRouter, Depends, Query, Response
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.api.deps import get_current_user
from app.core.errors import AppError, ErrorCode, error_responses
from app.db.models.auth import User
from app.db.models.dish import CustomRecipe, Dish
from app.db.models.log import FoodLog
from app.db.models.plan import MealPlan, MealPlanDay, MealPlanItem
from app.db.models.profile import UserProfile, WaterLog
from app.db.session import get_db
from app.schemas.log import (
    AdherenceStatsOut,
    CalendarDayEntryOut,
    DailyDiaryDashboardOut,
    DiaryCalendarOut,
    FoodLogOut,
    FoodLogUpdateIn,
    FromPlanLogIn,
    ManualFoodLogIn,
    MealSlotSummaryOut,
    RecentsFavoritesOut,
)

logs_router = APIRouter(prefix="/api/v1/logs", tags=["Food Diary"])

SLOT_LABELS_UZ: dict[str, str] = {
    "nonushta": "Nonushta",
    "tushlik": "Tushlik",
    "kechki_ovqat": "Kechki ovqat",
    "tamaddi": "Tamaddi",
}


def _effective_targets(db: Session, user_id: int) -> tuple[int, int, int, int, int]:
    profile = db.scalar(select(UserProfile).where(UserProfile.user_id == user_id))
    if profile is None:
        return 2000, 110, 60, 240, 2000
    return (
        profile.manual_target_kcal or profile.calculated_target_kcal,
        profile.manual_protein_g or profile.calculated_protein_g,
        profile.manual_fat_g or profile.calculated_fat_g,
        profile.manual_carbs_g or profile.calculated_carbs_g,
        profile.manual_water_ml or profile.calculated_water_ml,
    )


@logs_router.get(
    "/daily",
    response_model=DailyDiaryDashboardOut,
    summary="Kunlik kaloriya, makro va suv boshqaruv paneli",
    responses=error_responses(401),
)
def get_daily_diary(
    target_date: date | None = Query(default=None, alias="date"),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> DailyDiaryDashboardOut:
    """Return consumed vs remaining kcal/macros/water and entries grouped by meal slot."""
    day = target_date or date.today()
    t_kcal, t_p, t_f, t_c, t_water = _effective_targets(db, user.id)

    entries = db.scalars(
        select(FoodLog)
        .where(FoodLog.user_id == user.id, FoodLog.logged_date == day)
        .order_by(FoodLog.logged_at.asc(), FoodLog.id.asc())
    ).all()
    water_rows = db.scalars(
        select(WaterLog).where(WaterLog.user_id == user.id, WaterLog.logged_date == day)
    ).all()
    consumed_water = sum(w.amount_ml for w in water_rows)

    consumed_kcal = sum(e.kcal for e in entries)
    consumed_p = round(sum(e.protein_g for e in entries), 1)
    consumed_f = round(sum(e.fat_g for e in entries), 1)
    consumed_c = round(sum(e.carbs_g for e in entries), 1)

    grouped: dict[str, list[FoodLog]] = {slot: [] for slot in SLOT_LABELS_UZ}
    for entry in entries:
        grouped.setdefault(entry.meal_slot, []).append(entry)

    slots_out = [
        MealSlotSummaryOut(
            meal_slot=slot,
            label_uz=label,
            total_kcal=sum(e.kcal for e in grouped[slot]),
            total_protein_g=round(sum(e.protein_g for e in grouped[slot]), 1),
            total_fat_g=round(sum(e.fat_g for e in grouped[slot]), 1),
            total_carbs_g=round(sum(e.carbs_g for e in grouped[slot]), 1),
            entries=[FoodLogOut.model_validate(e) for e in grouped[slot]],
        )
        for slot, label in SLOT_LABELS_UZ.items()
    ]

    return DailyDiaryDashboardOut(
        logged_date=day,
        target_kcal=t_kcal,
        target_protein_g=t_p,
        target_fat_g=t_f,
        target_carbs_g=t_c,
        target_water_ml=t_water,
        consumed_kcal=consumed_kcal,
        consumed_protein_g=consumed_p,
        consumed_fat_g=consumed_f,
        consumed_carbs_g=consumed_c,
        consumed_water_ml=consumed_water,
        remaining_kcal=t_kcal - consumed_kcal,
        remaining_protein_g=round(t_p - consumed_p, 1),
        remaining_fat_g=round(t_f - consumed_f, 1),
        remaining_carbs_g=round(t_c - consumed_c, 1),
        remaining_water_ml=max(0, t_water - consumed_water),
        slots=slots_out,
    )


@logs_router.post(
    "/from-plan/{item_id}",
    response_model=FoodLogOut,
    status_code=201,
    summary="Bir bosishda 'Rejadagidek yedim' deb belgilash",
    responses=error_responses(401, 404, 409),
)
def log_from_plan_item(
    item_id: int,
    payload: FromPlanLogIn | None = None,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> FoodLogOut:
    """Log a planned MealPlanItem directly into the user's daily food diary."""
    item = db.scalar(
        select(MealPlanItem)
        .join(MealPlanDay, MealPlanItem.meal_plan_day_id == MealPlanDay.id)
        .join(MealPlan, MealPlanDay.meal_plan_id == MealPlan.id)
        .where(MealPlanItem.id == item_id, MealPlan.user_id == user.id)
    )
    if item is None:
        raise AppError(ErrorCode.NOT_FOUND, "Rejadagi taom topilmadi", status_code=404)
    if item.is_logged:
        raise AppError(
            ErrorCode.CONFLICT,
            "Bu rejadagi taom allaqachon kundalikka yozilgan",
            status_code=409,
        )

    dish = db.get(Dish, item.dish_id)
    mult = payload.portion_multiplier if payload else 1.0
    log_date = (payload.logged_date if payload and payload.logged_date else None) or item.meal_plan_day.plan_date

    entry = FoodLog(
        user_id=user.id,
        logged_date=log_date,
        meal_slot=item.meal_slot,
        source_type="planned",
        dish_id=item.dish_id,
        meal_plan_item_id=item.id,
        title_uz=dish.name_uz if dish else "Rejadagi taom",
        weight_g=round(item.weight_g * mult, 1),
        portion_multiplier=mult,
        kcal=round(item.kcal * mult),
        protein_g=round(item.protein_g * mult, 1),
        fat_g=round(item.fat_g * mult, 1),
        carbs_g=round(item.carbs_g * mult, 1),
        fiber_g=round((dish.fiber_g_per_100g * item.weight_g * mult / 100.0) if dish else 0.0, 1),
        notes="Rejadan bir bosishda qayd etildi",
    )
    item.is_logged = True
    db.add(entry)
    db.commit()
    db.refresh(entry)
    return FoodLogOut.model_validate(entry)


@logs_router.post(
    "/manual",
    response_model=FoodLogOut,
    status_code=201,
    summary="Taomni qo'lda tezkor kiritish (baza, porsiya 0.5x/1x/1.5x, retsept yoki makro)",
    responses=error_responses(401, 404, 422),
)
def log_manual_food(
    payload: ManualFoodLogIn,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> FoodLogOut:
    """Log food manually from a catalog dish, custom recipe, or direct custom macros."""
    log_date = payload.logged_date or date.today()

    if payload.dish_id is not None:
        dish = db.get(Dish, payload.dish_id)
        if dish is None or dish.is_archived:
            raise AppError(ErrorCode.NOT_FOUND, "Taom topilmadi", status_code=404)
        mult = payload.portion_multiplier or (
            round(payload.weight_g / max(1, dish.default_portion_g), 2)
            if payload.weight_g is not None
            else 1.0
        )
        weight_g = payload.weight_g if payload.weight_g is not None else round(dish.default_portion_g * mult, 1)
        factor = weight_g / 100.0
        entry = FoodLog(
            user_id=user.id,
            logged_date=log_date,
            meal_slot=payload.meal_slot,
            source_type="manual_dish",
            dish_id=dish.id,
            title_uz=dish.name_uz,
            weight_g=weight_g,
            portion_multiplier=mult,
            kcal=round(dish.kcal_per_100g * factor),
            protein_g=round(dish.protein_g_per_100g * factor, 1),
            fat_g=round(dish.fat_g_per_100g * factor, 1),
            carbs_g=round(dish.carbs_g_per_100g * factor, 1),
            fiber_g=round(dish.fiber_g_per_100g * factor, 1),
            notes=payload.notes,
        )
    elif payload.custom_recipe_id is not None:
        recipe = db.scalar(
            select(CustomRecipe).where(
                CustomRecipe.id == payload.custom_recipe_id,
                CustomRecipe.user_id == user.id,
                CustomRecipe.is_archived.is_(False),
            )
        )
        if recipe is None:
            raise AppError(ErrorCode.NOT_FOUND, "Shaxsiy retsept topilmadi", status_code=404)
        mult = payload.portion_multiplier or (
            round(payload.weight_g / max(1.0, recipe.per_serving_weight_g), 2)
            if payload.weight_g is not None
            else 1.0
        )
        weight_g = (
            payload.weight_g
            if payload.weight_g is not None
            else round(recipe.per_serving_weight_g * mult, 1)
        )
        factor = weight_g / 100.0
        entry = FoodLog(
            user_id=user.id,
            logged_date=log_date,
            meal_slot=payload.meal_slot,
            source_type="manual_dish",
            custom_recipe_id=recipe.id,
            title_uz=recipe.name_uz,
            weight_g=weight_g,
            portion_multiplier=mult,
            kcal=round(recipe.kcal_per_100g * factor),
            protein_g=round(recipe.protein_g_per_100g * factor, 1),
            fat_g=round(recipe.fat_g_per_100g * factor, 1),
            carbs_g=round(recipe.carbs_g_per_100g * factor, 1),
            fiber_g=round(recipe.fiber_g_per_100g * factor, 1),
            notes=payload.notes,
        )
    else:
        entry = FoodLog(
            user_id=user.id,
            logged_date=log_date,
            meal_slot=payload.meal_slot,
            source_type="custom_macros",
            title_uz=payload.title_uz or "Tezkor yozuv",
            weight_g=payload.weight_g or 100.0,
            portion_multiplier=payload.portion_multiplier or 1.0,
            kcal=payload.kcal or 0,
            protein_g=payload.protein_g or 0.0,
            fat_g=payload.fat_g or 0.0,
            carbs_g=payload.carbs_g or 0.0,
            fiber_g=payload.fiber_g,
            notes=payload.notes,
        )

    db.add(entry)
    db.commit()
    db.refresh(entry)
    return FoodLogOut.model_validate(entry)


@logs_router.patch(
    "/{log_id}",
    response_model=FoodLogOut,
    summary="Kundalikdagi yozuvni tahrirlash",
    responses=error_responses(401, 404, 422),
)
def update_food_log(
    log_id: int,
    payload: FoodLogUpdateIn,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> FoodLogOut:
    """Edit weight or macro values of an existing diary entry."""
    entry = db.scalar(select(FoodLog).where(FoodLog.id == log_id, FoodLog.user_id == user.id))
    if entry is None:
        raise AppError(ErrorCode.NOT_FOUND, "Kundalik yozuvi topilmadi", status_code=404)

    if payload.weight_g is not None and payload.kcal is None and entry.weight_g > 0:
        ratio = payload.weight_g / entry.weight_g
        entry.weight_g = payload.weight_g
        entry.kcal = round(entry.kcal * ratio)
        entry.protein_g = round(entry.protein_g * ratio, 1)
        entry.fat_g = round(entry.fat_g * ratio, 1)
        entry.carbs_g = round(entry.carbs_g * ratio, 1)
    elif payload.weight_g is not None:
        entry.weight_g = payload.weight_g

    if payload.kcal is not None:
        entry.kcal = payload.kcal
    if payload.protein_g is not None:
        entry.protein_g = payload.protein_g
    if payload.fat_g is not None:
        entry.fat_g = payload.fat_g
    if payload.carbs_g is not None:
        entry.carbs_g = payload.carbs_g
    if payload.meal_slot is not None:
        entry.meal_slot = payload.meal_slot
    if payload.notes is not None:
        entry.notes = payload.notes

    db.commit()
    db.refresh(entry)
    return FoodLogOut.model_validate(entry)


@logs_router.delete(
    "/{log_id}",
    status_code=204,
    summary="Kundalikdagi yozuvni o'chirish",
    responses=error_responses(401, 404),
)
def delete_food_log(
    log_id: int,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> Response:
    """Delete a diary entry and unmark linked MealPlanItem.is_logged if applicable."""
    entry = db.scalar(select(FoodLog).where(FoodLog.id == log_id, FoodLog.user_id == user.id))
    if entry is None:
        raise AppError(ErrorCode.NOT_FOUND, "Kundalik yozuvi topilmadi", status_code=404)

    if entry.meal_plan_item_id is not None:
        plan_item = db.get(MealPlanItem, entry.meal_plan_item_id)
        if plan_item is not None:
            plan_item.is_logged = False

    db.delete(entry)
    db.commit()
    return Response(status_code=204)


@logs_router.post(
    "/{log_id}/favorite",
    response_model=FoodLogOut,
    summary="Kundalik yozuvini sevimlilar ro'yxatiga qo'shish/olib tashlash",
    responses=error_responses(401, 404),
)
def toggle_favorite_log(
    log_id: int,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> FoodLogOut:
    """Toggle is_favorite flag on a diary entry for quick reuse."""
    entry = db.scalar(select(FoodLog).where(FoodLog.id == log_id, FoodLog.user_id == user.id))
    if entry is None:
        raise AppError(ErrorCode.NOT_FOUND, "Kundalik yozuvi topilmadi", status_code=404)
    entry.is_favorite = not entry.is_favorite
    db.commit()
    db.refresh(entry)
    return FoodLogOut.model_validate(entry)


@logs_router.get(
    "/recents-favorites",
    response_model=RecentsFavoritesOut,
    summary="Oxirgi va sevimli taomlar ro'yxati",
    responses=error_responses(401),
)
def get_recents_and_favorites(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> RecentsFavoritesOut:
    """Return user's favorite and most recent logged meals."""
    favs = db.scalars(
        select(FoodLog)
        .where(FoodLog.user_id == user.id, FoodLog.is_favorite.is_(True))
        .order_by(FoodLog.id.desc())
        .limit(15)
    ).all()
    recents = db.scalars(
        select(FoodLog)
        .where(FoodLog.user_id == user.id)
        .order_by(FoodLog.id.desc())
        .limit(15)
    ).all()
    return RecentsFavoritesOut(
        favorites=[FoodLogOut.model_validate(f) for f in favs],
        recents=[FoodLogOut.model_validate(r) for r in recents],
    )


@logs_router.get(
    "/calendar",
    response_model=DiaryCalendarOut,
    summary="Oylik kalendar ko'rinishi va kunlik kaloriya bajarilishi",
    responses=error_responses(401, 422),
)
def get_diary_calendar(
    month: str | None = Query(default=None, pattern=r"^\d{4}-\d{2}$"),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> DiaryCalendarOut:
    """Return per-day kcal/macro totals and adherence status for a YYYY-MM month."""
    today = date.today()
    if month:
        year_str, month_str = month.split("-")
        year, month_num = int(year_str), int(month_str)
    else:
        year, month_num = today.year, today.month
        month = f"{year:04d}-{month_num:02d}"

    _, num_days = calendar.monthrange(year, month_num)
    start = date(year, month_num, 1)
    end = date(year, month_num, num_days)
    target_kcal, *_ = _effective_targets(db, user.id)

    rows = db.scalars(
        select(FoodLog).where(
            FoodLog.user_id == user.id,
            FoodLog.logged_date >= start,
            FoodLog.logged_date <= end,
        )
    ).all()

    by_day: dict[date, list[FoodLog]] = {}
    for row in rows:
        by_day.setdefault(row.logged_date, []).append(row)

    days_out: list[CalendarDayEntryOut] = []
    for day_num in range(1, num_days + 1):
        d = date(year, month_num, day_num)
        day_rows = by_day.get(d, [])
        kcal = sum(r.kcal for r in day_rows)
        p = round(sum(r.protein_g for r in day_rows), 1)
        f = round(sum(r.fat_g for r in day_rows), 1)
        c = round(sum(r.carbs_g for r in day_rows), 1)
        adherence = round((kcal / max(1, target_kcal)) * 100.0, 1) if day_rows else 0.0

        if not day_rows:
            status: Literal["empty", "under", "on_target", "over"] = "empty"
        elif kcal < target_kcal * 0.9:
            status = "under"
        elif kcal > target_kcal * 1.1:
            status = "over"
        else:
            status = "on_target"

        days_out.append(
            CalendarDayEntryOut(
                logged_date=d,
                consumed_kcal=kcal,
                target_kcal=target_kcal,
                protein_g=p,
                fat_g=f,
                carbs_g=c,
                adherence_pct=adherence,
                status=status,
            )
        )

    return DiaryCalendarOut(month=month, days=days_out)


@logs_router.get(
    "/adherence",
    response_model=AdherenceStatsOut,
    summary="Haftalik yoki oylik rejaga amal qilish tahlili",
    responses=error_responses(401),
)
def get_adherence_stats(
    period: Literal["week", "month"] = Query(default="week"),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> AdherenceStatsOut:
    """Compute weekly (7d) or monthly (30d) nutrition adherence and averages."""
    days_in_period = 7 if period == "week" else 30
    end_date = date.today()
    start_date = end_date - timedelta(days=days_in_period - 1)
    target_kcal, *_ = _effective_targets(db, user.id)

    rows = db.scalars(
        select(FoodLog).where(
            FoodLog.user_id == user.id,
            FoodLog.logged_date >= start_date,
            FoodLog.logged_date <= end_date,
        )
    ).all()

    by_day: dict[date, list[FoodLog]] = {}
    for r in rows:
        by_day.setdefault(r.logged_date, []).append(r)

    days_logged = len(by_day)
    days_on_target = 0
    total_kcal = 0
    total_p = 0.0
    total_f = 0.0
    total_c = 0.0

    for day_rows in by_day.values():
        dk = sum(r.kcal for r in day_rows)
        total_kcal += dk
        total_p += sum(r.protein_g for r in day_rows)
        total_f += sum(r.fat_g for r in day_rows)
        total_c += sum(r.carbs_g for r in day_rows)
        if target_kcal * 0.9 <= dk <= target_kcal * 1.1:
            days_on_target += 1

    divisor = max(1, days_logged)
    adherence_rate = round((days_on_target / days_in_period) * 100.0, 1)

    return AdherenceStatsOut(
        period=period,
        start_date=start_date,
        end_date=end_date,
        days_in_period=days_in_period,
        days_logged=days_logged,
        days_on_target=days_on_target,
        adherence_rate_pct=adherence_rate,
        avg_kcal=round(total_kcal / divisor) if days_logged else 0,
        avg_protein_g=round(total_p / divisor, 1) if days_logged else 0.0,
        avg_fat_g=round(total_f / divisor, 1) if days_logged else 0.0,
        avg_carbs_g=round(total_c / divisor, 1) if days_logged else 0.0,
        target_kcal=target_kcal,
    )
