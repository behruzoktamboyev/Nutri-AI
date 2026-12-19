import base64
from dataclasses import dataclass
from enum import Enum
import hashlib
import hmac
import json
import secrets
import time
from typing import Callable

from fastapi import Depends, Security
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer

from app.core.config import Settings, get_settings
from app.core.errors import AppError, ErrorCode


class UserRole(str, Enum):
    """Platform roles enforced server-side."""

    B2C = "b2c"
    KITCHEN = "kitchen"
    DIETITIAN = "dietitian"
    B2B = "b2b"
    ADMIN = "admin"


class SubscriptionTier(str, Enum):
    """B2C subscription tiers."""

    FREE = "free"
    PREMIUM = "premium"


@dataclass(frozen=True, slots=True)
class AuthenticatedActor:
    """Decoded server-side actor identity used for RBAC and entitlement checks."""

    user_id: int
    role: UserRole
    subscription_tier: SubscriptionTier = SubscriptionTier.FREE
    is_active: bool = True
    jti: str | None = None


def hash_secret_value(raw_value: str) -> str:
    """Hash a password or OTP code with PBKDF2-HMAC-SHA256 and a random salt."""
    salt = secrets.token_hex(16)
    digest = hashlib.pbkdf2_hmac(
        "sha256",
        raw_value.encode("utf-8"),
        salt.encode("ascii"),
        120_000,
    )
    return f"pbkdf2_sha256${salt}${digest.hex()}"


def verify_secret_value(raw_value: str, stored_hash: str) -> bool:
    """Verify a password or OTP code against a PBKDF2-HMAC-SHA256 hash."""
    parts = stored_hash.split("$")
    if len(parts) != 3 or parts[0] != "pbkdf2_sha256":
        return False
    _, salt, expected_hex = parts
    digest = hashlib.pbkdf2_hmac(
        "sha256",
        raw_value.encode("utf-8"),
        salt.encode("ascii"),
        120_000,
    )
    return hmac.compare_digest(digest.hex(), expected_hex)


def _b64url_encode(data: bytes) -> str:
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode("ascii")


def _b64url_decode(data: str) -> bytes:
    padding = "=" * (-len(data) % 4)
    return base64.urlsafe_b64decode(data + padding)


def create_access_token(
    actor: AuthenticatedActor,
    settings: Settings | None = None,
    ttl_minutes: int | None = None,
) -> str:
    """Create a signed HMAC-SHA256 bearer token for the given actor."""
    cfg = settings or get_settings()
    ttl = ttl_minutes if ttl_minutes is not None else cfg.access_token_ttl_minutes
    now = int(time.time())
    header = _b64url_encode(json.dumps({"alg": "HS256", "typ": "JWT"}).encode("utf-8"))
    payload_dict: dict[str, object] = {
        "sub": str(actor.user_id),
        "role": actor.role.value,
        "tier": actor.subscription_tier.value,
        "iat": now,
        "exp": now + ttl * 60,
    }
    if actor.jti:
        payload_dict["jti"] = actor.jti
    payload = _b64url_encode(json.dumps(payload_dict).encode("utf-8"))
    signing_input = f"{header}.{payload}".encode("ascii")
    sig = hmac.new(cfg.auth_secret.encode("utf-8"), signing_input, hashlib.sha256).digest()
    return f"{header}.{payload}.{_b64url_encode(sig)}"


def decode_access_token(token: str, settings: Settings | None = None) -> AuthenticatedActor:
    """Verify and decode a signed bearer token into an AuthenticatedActor."""
    cfg = settings or get_settings()
    parts = token.split(".")
    if len(parts) != 3:
        raise AppError(ErrorCode.UNAUTHORIZED, "Yaroqsiz kirish tokeni", status_code=401)

    header_b64, payload_b64, sig_b64 = parts
    signing_input = f"{header_b64}.{payload_b64}".encode("ascii")
    expected_sig = hmac.new(
        cfg.auth_secret.encode("utf-8"), signing_input, hashlib.sha256
    ).digest()

    try:
        provided_sig = _b64url_decode(sig_b64)
    except Exception as exc:
        raise AppError(ErrorCode.UNAUTHORIZED, "Yaroqsiz kirish tokeni", status_code=401) from exc

    if not hmac.compare_digest(expected_sig, provided_sig):
        raise AppError(ErrorCode.UNAUTHORIZED, "Token imzosi noto'g'ri", status_code=401)

    try:
        payload = json.loads(_b64url_decode(payload_b64).decode("utf-8"))
        exp = int(payload["exp"])
        if exp < int(time.time()):
            raise AppError(ErrorCode.UNAUTHORIZED, "Sessiya muddati tugagan", status_code=401)
        return AuthenticatedActor(
            user_id=int(payload["sub"]),
            role=UserRole(payload["role"]),
            subscription_tier=SubscriptionTier(payload.get("tier", SubscriptionTier.FREE.value)),
            jti=payload.get("jti"),
        )
    except AppError:
        raise
    except Exception as exc:
        raise AppError(ErrorCode.UNAUTHORIZED, "Token ma'lumotlari yaroqsiz", status_code=401) from exc


bearer_scheme = HTTPBearer(
    auto_error=False,
    bearerFormat="JWT",
    description="Bearer kirish tokeni (`Authorization: Bearer <token>`)",
)


def get_current_actor(
    credentials: HTTPAuthorizationCredentials | None = Security(bearer_scheme),
    settings: Settings = Depends(get_settings),
) -> AuthenticatedActor:
    """FastAPI dependency extracting and validating the current Bearer actor."""
    if (
        credentials is None
        or credentials.scheme.lower() != "bearer"
        or not credentials.credentials.strip()
    ):
        raise AppError(ErrorCode.UNAUTHORIZED, "Avtorizatsiya talab qilinadi", status_code=401)
    token = credentials.credentials.strip()
    return decode_access_token(token, settings=settings)


def require_roles(*allowed_roles: UserRole) -> Callable[[AuthenticatedActor], AuthenticatedActor]:
    """Dependency enforcing server-side role-based access control."""

    def _checker(actor: AuthenticatedActor = Depends(get_current_actor)) -> AuthenticatedActor:
        if actor.role not in allowed_roles:
            raise AppError(
                ErrorCode.FORBIDDEN_ROLE,
                "Bu amal uchun sizning rolingizga ruxsat berilmagan",
                status_code=403,
                details={"required_roles": [r.value for r in allowed_roles]},
            )
        return actor

    return _checker


def require_premium(
    actor: AuthenticatedActor = Depends(get_current_actor),
) -> AuthenticatedActor:
    """Dependency enforcing server-side Premium subscription entitlement."""
    if actor.role == UserRole.ADMIN:
        return actor
    if actor.subscription_tier != SubscriptionTier.PREMIUM:
        raise AppError(
            ErrorCode.PREMIUM_REQUIRED,
            "Ushbu funksiya faqat Premium obuna foydalanuvchilari uchun",
            status_code=403,
        )
    return actor
