from dataclasses import dataclass
from datetime import date

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.db.models.log import FoodLog


@dataclass(frozen=True, slots=True)
class DeliveredOrderLogItem:
    """Standardized order item payload for automatic food diary logging on delivery."""

    title_uz: str
    weight_g: float
    kcal: int
    protein_g: float
    fat_g: float
    carbs_g: float
    fiber_g: float = 0.0
    dish_id: int | None = None


def auto_log_delivered_order(
    db: Session,
    *,
    user_id: int,
    order_id: int,
    logged_date: date,
    meal_slot: str,
    items: list[DeliveredOrderLogItem],
) -> list[FoodLog]:
    """Idempotently auto-log standardized delivered partner kitchen items into food_logs."""
    existing = db.scalars(
        select(FoodLog).where(FoodLog.order_id == order_id, FoodLog.user_id == user_id)
    ).all()
    if existing:
        return list(existing)

    created: list[FoodLog] = []
    for item in items:
        row = FoodLog(
            user_id=user_id,
            logged_date=logged_date,
            meal_slot=meal_slot,
            source_type="partner_order",
            dish_id=item.dish_id,
            order_id=order_id,
            title_uz=item.title_uz,
            weight_g=item.weight_g,
            portion_multiplier=1.0,
            kcal=item.kcal,
            protein_g=item.protein_g,
            fat_g=item.fat_g,
            carbs_g=item.carbs_g,
            fiber_g=item.fiber_g,
            notes="Buyurtma yetkazilgach avtomatik qayd etildi",
        )
        db.add(row)
        created.append(row)

    db.flush()
    return created
