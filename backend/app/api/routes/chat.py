from fastapi import APIRouter, Depends, Response
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.adapters import ChatContext, get_chat_provider
from app.adapters.chat import sanitize_chat_reply
from app.api.deps import get_current_user
from app.core.config import Settings, get_settings
from app.core.errors import AppError, ErrorCode, error_responses
from app.core.rate_limit import rate_limiter
from app.db.models.auth import User
from app.db.models.chat import UserAiMemory
from app.db.models.diet import (
    DietTable,
    UserAllergy,
    UserDislikedFood,
    UserMedicalCondition,
)
from app.db.models.profile import UserProfile
from app.db.session import get_db
from app.schemas.chat import (
    AiMemoryIn,
    AiMemoryOut,
    AiMemoryPayloadOut,
    ChatMessageIn,
    ChatReplyOut,
    ChatStatusOut,
)
from app.services.diet_engine import (
    _extract_inputs,
    get_active_assignment,
    get_or_create_onboarding,
    resolve_slot_rules,
)

chat_router = APIRouter(prefix="/api/v1/chat", tags=["AI Chat"])


def build_chat_context(db: Session, user: User) -> ChatContext:
    """Assemble full biometric, onboarding, allergy/dislike, and assigned diet table context."""
    profile = db.scalar(select(UserProfile).where(UserProfile.user_id == user.id))
    onboarding = get_or_create_onboarding(db, user.id)
    assignment = get_active_assignment(db, user.id)
    inputs = _extract_inputs(db, user, onboarding)

    db_conditions = [
        row.condition_slug
        for row in db.scalars(
            select(UserMedicalCondition).where(UserMedicalCondition.user_id == user.id)
        ).all()
    ]
    conditions_set: list[str] = []
    for slug in [*(c["slug"] for c in inputs["conditions"]), *db_conditions]:
        if slug and slug != "none" and slug not in conditions_set:
            conditions_set.append(slug)

    db_allergies = [
        row.allergen_name_uz or row.allergen_slug
        for row in db.scalars(select(UserAllergy).where(UserAllergy.user_id == user.id)).all()
    ]
    allergies_set: list[str] = []
    for a in [
        *(item.get("name_uz") or item.get("slug") for item in inputs["allergies"]),
        *db_allergies,
        *(profile.allergies if profile and profile.allergies else ()),
    ]:
        val = str(a).strip()
        if val and val.lower() not in {x.lower() for x in allergies_set}:
            allergies_set.append(val)

    db_dislikes = [
        row.food_name_uz
        for row in db.scalars(
            select(UserDislikedFood).where(UserDislikedFood.user_id == user.id)
        ).all()
    ]
    dislikes_set: list[str] = []
    for d in [
        *inputs["dislikes"],
        *db_dislikes,
        *(profile.disliked_foods if profile and profile.disliked_foods else ()),
    ]:
        val = str(d).strip()
        if val and val.lower() not in {x.lower() for x in dislikes_set}:
            dislikes_set.append(val)

    table: DietTable | None = None
    allowed_foods: list[str] = []
    limited_foods: list[str] = []
    forbidden_foods: list[str] = []
    allowed_food_ids: list[str] = []
    forbidden_food_ids: list[str] = []
    meal_windows_summary: str | None = None
    computed_targets = {}

    if assignment is not None:
        table = db.get(DietTable, assignment.primary_table_id)
        computed_targets = assignment.computed_targets or {}
        resolved = resolve_slot_rules(db, assignment=assignment, inputs=inputs)
        for slot_data in resolved.values():
            for item in slot_data["can_eat"]:
                name = str(item["food_name_uz"])
                if name not in allowed_foods:
                    allowed_foods.append(name)
                    ref = f"dish:{item['dish_id']}" if item.get("dish_id") else (
                        f"ing:{item['ingredient_id']}" if item.get("ingredient_id") else "rule"
                    )
                    allowed_food_ids.append(f"{name}[{ref}]")
            for item in slot_data["limit"]:
                name = str(item["food_name_uz"])
                if name not in limited_foods:
                    limited_foods.append(name)
            for item in slot_data["avoid"]:
                name = str(item["food_name_uz"])
                if name not in forbidden_foods:
                    forbidden_foods.append(name)
                    ref = f"dish:{item['dish_id']}" if item.get("dish_id") else (
                        f"ing:{item['ingredient_id']}" if item.get("ingredient_id") else "rule"
                    )
                    forbidden_food_ids.append(f"{name}[{ref}]")

        wins = assignment.meal_schedule_windows or {}
        win_parts = []
        for k in ("breakfast", "lunch", "supper"):
            w = wins.get(k)
            if isinstance(w, dict) and w.get("start_time"):
                win_parts.append(f"{w.get('title_uz', k)} {w['start_time']}–{w.get('end_time', '')}")
        meal_windows_summary = ", ".join(win_parts) if win_parts else None

    target_kcal = (
        (profile.manual_target_kcal or profile.calculated_target_kcal)
        if profile
        else computed_targets.get("target_kcal")
    )
    protein_g = (
        (profile.manual_protein_g or profile.calculated_protein_g)
        if profile
        else computed_targets.get("protein_g")
    )
    fat_g = (
        (profile.manual_fat_g or profile.calculated_fat_g)
        if profile
        else computed_targets.get("fat_g")
    )
    carbs_g = (
        (profile.manual_carbs_g or profile.calculated_carbs_g)
        if profile
        else computed_targets.get("carbs_g")
    )
    water_ml = (
        (profile.manual_water_ml or profile.calculated_water_ml)
        if profile
        else computed_targets.get("water_ml")
    )

    memories_rows = db.scalars(
        select(UserAiMemory)
        .where(UserAiMemory.user_id == user.id)
        .order_by(UserAiMemory.created_at.desc(), UserAiMemory.id.desc())
        .limit(50)
    ).all()

    return ChatContext(
        full_name=user.full_name,
        goal=(profile.goal if profile else inputs["goal"]),
        target_kcal=int(target_kcal) if target_kcal is not None else None,
        protein_g=int(protein_g) if protein_g is not None else None,
        fat_g=int(fat_g) if fat_g is not None else None,
        carbs_g=int(carbs_g) if carbs_g is not None else None,
        water_ml=int(water_ml) if water_ml is not None else None,
        allergies=tuple(allergies_set),
        disliked_foods=tuple(dislikes_set),
        conditions=tuple(conditions_set),
        diet_table_id=table.id if table else None,
        diet_table_title_uz=table.title_uz if table else None,
        diet_table_summary_uz=table.summary_uz if table else None,
        allowed_foods=tuple(allowed_foods),
        limited_foods=tuple(limited_foods),
        forbidden_foods=tuple(forbidden_foods),
        allowed_food_ids=tuple(allowed_food_ids),
        forbidden_food_ids=tuple(forbidden_food_ids),
        allowed_methods=tuple(table.allowed_methods) if table and table.allowed_methods else (),
        banned_methods=tuple(table.banned_methods) if table and table.banned_methods else (),
        meals_per_day=(profile.meals_per_day if profile else inputs["meals_per_day"]),
        meal_windows_summary=meal_windows_summary,
        memories=tuple(row.content for row in memories_rows),
    )


def _compile_memory_summary(context: ChatContext) -> list[str]:
    goal_labels = {
        "lose": "Vazn yo'qotish",
        "maintain": "Vaznni saqlash",
        "gain": "Vazn / mushak oshirish",
    }
    goal_uz = goal_labels.get(context.goal or "", context.goal or "Belgilanmagan")
    lines = [f"Maqsad: {goal_uz}"]
    if context.target_kcal is not None:
        lines.append(
            f"Kunlik me'yor: {context.target_kcal} kcal "
            f"(O {context.protein_g or 0} g, Y {context.fat_g or 0} g, "
            f"U {context.carbs_g or 0} g, Suv {context.water_ml or 0} ml)"
        )
    if context.diet_table_id is not None:
        lines.append(
            f"Parhez stoli: №{context.diet_table_id} — {context.diet_table_title_uz or ''}".strip()
        )
    if context.allergies:
        lines.append(f"Allergiyalar: {', '.join(context.allergies)}")
    if context.disliked_foods:
        lines.append(f"Yoqtirmaydigan taomlar: {', '.join(context.disliked_foods)}")
    if context.conditions:
        lines.append(f"Tibbiy holatlar: {', '.join(context.conditions)}")
    if context.meal_windows_summary:
        lines.append(f"Ovqatlanish vaqtlari: {context.meal_windows_summary}")
    return lines


@chat_router.get(
    "/memory",
    response_model=AiMemoryPayloadOut,
    summary="AI xotira (umumiy profil xulosasi va shaxsiy eslatmalar)",
    responses=error_responses(401),
)
def get_ai_memory(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> AiMemoryPayloadOut:
    """Return read-only user context summary lines and editable saved AI memories."""
    context = build_chat_context(db, user)
    memories = db.scalars(
        select(UserAiMemory)
        .where(UserAiMemory.user_id == user.id)
        .order_by(UserAiMemory.created_at.desc(), UserAiMemory.id.desc())
    ).all()
    return AiMemoryPayloadOut(
        summary_lines=_compile_memory_summary(context),
        memories=[AiMemoryOut.model_validate(item) for item in memories],
    )


@chat_router.post(
    "/memory",
    response_model=AiMemoryOut,
    status_code=201,
    summary="AI xotirasiga yangi shaxsiy eslatma qo'shish",
    responses=error_responses(401, 422),
)
def create_ai_memory(
    payload: AiMemoryIn,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> AiMemoryOut:
    """Create a new AI memory note (max 50 per user)."""
    existing_count = len(
        db.scalars(select(UserAiMemory.id).where(UserAiMemory.user_id == user.id)).all()
    )
    if existing_count >= 50:
        raise AppError(
            ErrorCode.VALIDATION_ERROR,
            "AI xotirasida ko'pi bilan 50 ta eslatma saqlash mumkin",
            status_code=422,
        )
    row = UserAiMemory(user_id=user.id, content=payload.content)
    db.add(row)
    db.commit()
    db.refresh(row)
    return AiMemoryOut.model_validate(row)


@chat_router.patch(
    "/memory/{memory_id}",
    response_model=AiMemoryOut,
    summary="AI xotirasidagi eslatmani tahrirlash",
    responses=error_responses(401, 404, 422),
)
def update_ai_memory(
    memory_id: int,
    payload: AiMemoryIn,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> AiMemoryOut:
    """Update an owned AI memory note."""
    row = db.scalar(
        select(UserAiMemory).where(
            UserAiMemory.id == memory_id,
            UserAiMemory.user_id == user.id,
        )
    )
    if row is None:
        raise AppError(ErrorCode.NOT_FOUND, "AI xotira yozuvi topilmadi", status_code=404)
    row.content = payload.content
    db.commit()
    db.refresh(row)
    return AiMemoryOut.model_validate(row)


@chat_router.delete(
    "/memory/{memory_id}",
    status_code=204,
    summary="AI xotirasidagi eslatmani o'chirish",
    responses=error_responses(401, 404),
)
def delete_ai_memory(
    memory_id: int,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> Response:
    """Delete an owned AI memory note."""
    row = db.scalar(
        select(UserAiMemory).where(
            UserAiMemory.id == memory_id,
            UserAiMemory.user_id == user.id,
        )
    )
    if row is None:
        raise AppError(ErrorCode.NOT_FOUND, "AI xotira yozuvi topilmadi", status_code=404)
    db.delete(row)
    db.commit()
    return Response(status_code=204)


@chat_router.get(
    "/status",
    response_model=ChatStatusOut,
    summary="AI maslahatchi holati",
)
def get_chat_status(settings: Settings = Depends(get_settings)) -> ChatStatusOut:
    """Return which AI chat provider is configured."""
    provider = get_chat_provider(settings)
    return ChatStatusOut(
        provider=provider.provider_name,
        available=True,
    )


@chat_router.post(
    "/message",
    response_model=ChatReplyOut,
    summary="AI parhez maslahatchisiga savol yuborish",
    responses=error_responses(401, 422, 429),
)
def send_chat_message(
    payload: ChatMessageIn,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> ChatReplyOut:
    """Ask the nutrition AI assistant; enforces personal diet constraints & rate limiting."""
    rate_limiter.check(
        f"chat:{user.id}",
        limit=settings.chat_rate_limit_per_minute,
        window_seconds=60,
    )
    context = build_chat_context(db, user)
    history = [{"role": turn.role, "content": turn.content} for turn in payload.history]
    provider = get_chat_provider(settings)
    raw_reply, fallback_used = provider.reply(payload.message.strip(), history, context)
    filtered_reply, was_filtered = sanitize_chat_reply(raw_reply, context)
    return ChatReplyOut(
        reply=filtered_reply,
        provider=provider.provider_name,
        fallback_used=fallback_used or was_filtered,
    )
