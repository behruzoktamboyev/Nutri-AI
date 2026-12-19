from datetime import timezone
from typing import Callable

from fastapi import Depends
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.errors import AppError, ErrorCode
from app.core.security import (
    AuthenticatedActor,
    SubscriptionTier,
    UserRole,
    get_current_actor,
)
from app.db.base import utc_now
from app.db.models.auth import User, UserSession
from app.db.session import get_db


def get_current_user(
    actor: AuthenticatedActor = Depends(get_current_actor),
    db: Session = Depends(get_db),
) -> User:
    """Resolve the active DB User and verify their session has not been revoked."""
    if actor.jti:
        session_row = db.scalar(
            select(UserSession).where(UserSession.token_jti == actor.jti)
        )
        if session_row is None or session_row.revoked_at is not None:
            raise AppError(ErrorCode.UNAUTHORIZED, "Sessiya bekor qilingan", status_code=401)
        exp = session_row.expires_at
        if exp.tzinfo is None:
            exp = exp.replace(tzinfo=timezone.utc)
        if exp < utc_now():
            raise AppError(ErrorCode.UNAUTHORIZED, "Sessiya muddati tugagan", status_code=401)

    user = db.get(User, actor.user_id)
    if user is None or not user.is_active:
        raise AppError(ErrorCode.UNAUTHORIZED, "Foydalanuvchi faol emas", status_code=401)
    return user


def require_db_roles(*allowed_roles: UserRole) -> Callable[[User], User]:
    """Server-side RBAC dependency verified against live DB user role."""

    def _checker(user: User = Depends(get_current_user)) -> User:
        if UserRole(user.role) not in allowed_roles:
            raise AppError(
                ErrorCode.FORBIDDEN_ROLE,
                "Bu amal uchun sizning rolingizga ruxsat berilmagan",
                status_code=403,
                details={"required_roles": [r.value for r in allowed_roles]},
            )
        return user

    return _checker


def require_db_premium(user: User = Depends(get_current_user)) -> User:
    """Server-side Premium entitlement dependency verified against live DB user tier."""
    if UserRole(user.role) == UserRole.ADMIN:
        return user
    if SubscriptionTier(user.subscription_tier) != SubscriptionTier.PREMIUM:
        raise AppError(
            ErrorCode.PREMIUM_REQUIRED,
            "Ushbu funksiya faqat Premium obuna foydalanuvchilari uchun",
            status_code=403,
        )
    return user
