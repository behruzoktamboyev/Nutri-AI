from fastapi import APIRouter, Depends
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.adapters import ChatContext, get_chat_provider
from app.api.deps import get_current_user
from app.core.config import Settings, get_settings
from app.core.errors import error_responses
from app.db.models.auth import User
from app.db.models.profile import UserProfile
from app.db.session import get_db
from app.schemas.chat import (
    ChatMessageIn,
    ChatReplyOut,
    ChatStatusOut,
)

chat_router = APIRouter(prefix="/api/v1/chat", tags=["AI Chat"])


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
    responses=error_responses(401, 422),
)
def send_chat_message(
    payload: ChatMessageIn,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> ChatReplyOut:
    """Ask the nutrition AI assistant; uses the user's profile for personal context."""
    profile = db.scalar(select(UserProfile).where(UserProfile.user_id == user.id))
    context = ChatContext(
        full_name=user.full_name,
        goal=profile.goal if profile else None,
        target_kcal=(
            (profile.manual_target_kcal or profile.calculated_target_kcal)
            if profile
            else None
        ),
        protein_g=(
            (profile.manual_protein_g or profile.calculated_protein_g)
            if profile
            else None
        ),
        fat_g=(
            (profile.manual_fat_g or profile.calculated_fat_g)
            if profile
            else None
        ),
        carbs_g=(
            (profile.manual_carbs_g or profile.calculated_carbs_g)
            if profile
            else None
        ),
        water_ml=(
            (profile.manual_water_ml or profile.calculated_water_ml)
            if profile
            else None
        ),
        allergies=tuple(profile.allergies) if profile and profile.allergies else (),
        disliked_foods=(
            tuple(profile.disliked_foods) if profile and profile.disliked_foods else ()
        ),
    )
    history = [{"role": turn.role, "content": turn.content} for turn in payload.history]
    provider = get_chat_provider(settings)
    reply, fallback_used = provider.reply(payload.message.strip(), history, context)
    return ChatReplyOut(
        reply=reply,
        provider=provider.provider_name,
        fallback_used=fallback_used,
    )
