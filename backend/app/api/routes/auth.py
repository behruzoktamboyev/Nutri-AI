from datetime import timedelta, timezone
import secrets
from uuid import uuid4

from fastapi import APIRouter, Depends, Header, Request
from sqlalchemy import or_, select
from sqlalchemy.orm import Session

from app.adapters import get_otp_provider
from app.api.deps import get_current_user, require_db_roles
from app.core.config import Settings, get_settings
from app.core.errors import AppError, ErrorCode, error_responses
from app.core.rate_limit import rate_limiter
from app.core.security import (
    AuthenticatedActor,
    SubscriptionTier,
    UserRole,
    create_access_token,
    get_current_actor,
    hash_secret_value,
    verify_secret_value,
)
from app.db.base import utc_now
from app.db.models.auth import InviteCode, OTPChallenge, User, UserSession, WaitlistEntry
from app.db.models.platform import PlatformSetting
from app.db.session import get_db
from app.schemas.auth import (
    AuthTokenResponse,
    DemoAccountOut,
    InviteCodeCreateIn,
    InviteCodeOut,
    LoginIn,
    LogoutResponse,
    OTPRequestIn,
    OTPRequestOut,
    OTPVerifyIn,
    PilotModeUpdateIn,
    PilotStatusOut,
    RegisterIn,
    UserOut,
    WaitlistIn,
    WaitlistOut,
)

auth_router = APIRouter(tags=["Auth"])


def _issue_session_response(
    db: Session,
    user: User,
    settings: Settings,
    *,
    is_new_user: bool = False,
    user_agent: str | None = None,
) -> AuthTokenResponse:
    jti = uuid4().hex
    expires_at = utc_now() + timedelta(minutes=settings.access_token_ttl_minutes)
    db.add(
        UserSession(
            user_id=user.id,
            token_jti=jti,
            expires_at=expires_at,
            user_agent=user_agent,
        )
    )
    db.commit()
    db.refresh(user)

    actor = AuthenticatedActor(
        user_id=user.id,
        role=UserRole(user.role),
        subscription_tier=SubscriptionTier(user.subscription_tier),
        jti=jti,
    )
    token = create_access_token(actor, settings=settings)
    return AuthTokenResponse(
        access_token=token,
        expires_at=expires_at,
        is_new_user=is_new_user,
        user=UserOut.model_validate(user),
    )


def _consume_invite_if_required(
    db: Session,
    invite_code_raw: str | None,
) -> str | None:
    """Enforce Urganch closed-pilot invite gate for new user registration."""
    setting = db.get(PlatformSetting, 1)
    pilot_only = setting.pilot_invite_only if setting else False
    normalized_code = invite_code_raw.strip().upper() if invite_code_raw else None

    if not pilot_only and not normalized_code:
        return None

    if not normalized_code:
        raise AppError(
            ErrorCode.INVITE_REQUIRED,
            "Yopiq beta rejimi yoqilgan: ro'yxatdan o'tish uchun taklif kodi (invite code) talab qilinadi",
            status_code=403,
        )

    invite = db.scalar(select(InviteCode).where(InviteCode.code == normalized_code))
    now = utc_now()
    is_expired = False
    if invite and invite.expires_at is not None:
        exp = invite.expires_at
        if exp.tzinfo is None:
            exp = exp.replace(tzinfo=timezone.utc)
        is_expired = exp < now

    if (
        invite is None
        or not invite.is_active
        or is_expired
        or invite.uses_count >= invite.max_uses
    ):
        raise AppError(
            ErrorCode.INVITE_REQUIRED,
            "Taklif kodi noto'g'ri, muddati tugagan yoki limiti tugagan",
            status_code=403,
        )

    invite.uses_count += 1
    return invite.code


@auth_router.get(
    "/api/v1/auth/pilot-status",
    response_model=PilotStatusOut,
    summary="Urganch pilot rejimi holati",
)
def get_pilot_status(
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> PilotStatusOut:
    """Return whether closed-beta invite-code gating is currently active."""
    setting = db.get(PlatformSetting, 1)
    return PilotStatusOut(
        pilot_invite_only=setting.pilot_invite_only if setting else settings.pilot_invite_only,
        default_city=setting.default_city if setting else settings.default_city,
    )


@auth_router.get(
    "/api/v1/auth/demo-accounts",
    response_model=list[DemoAccountOut],
    summary="B2C demo hisoblar ro'yxati (login ekrani uchun)",
    responses=error_responses(403, 429),
)
def list_demo_accounts(
    request: Request,
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> list[DemoAccountOut]:
    """Return seeded B2C demo accounts only (never admin/staff roles)."""
    client_ip = request.client.host if request.client else "unknown"
    rate_limiter.check(
        f"demo_accounts:{client_ip}",
        limit=settings.demo_accounts_rate_limit_per_minute,
        window_seconds=60,
    )
    if not settings.expose_demo_accounts:
        raise AppError(
            ErrorCode.FORBIDDEN_ROLE,
            "Demo hisoblar ro'yxati ushbu muhitda o'chirilgan",
            status_code=403,
        )
    rows = db.scalars(
        select(User)
        .where(
            User.email.like("%@nutriai.uz"),
            User.role == UserRole.B2C.value,
            User.is_active.is_(True),
        )
        .order_by(User.id.asc())
    ).all()
    return [
        DemoAccountOut(
            email=row.email,
            phone_e164=row.phone_e164,
            full_name=row.full_name,
            role=UserRole(row.role),
            subscription_tier=SubscriptionTier(row.subscription_tier),
            password=settings.demo_password,
        )
        for row in rows
    ]


@auth_router.post(
    "/api/v1/auth/waitlist",
    response_model=WaitlistOut,
    status_code=201,
    summary="Yopiq beta kutish ro'yxatiga qo'shilish",
    responses=error_responses(422),
)
def join_waitlist(
    payload: WaitlistIn,
    db: Session = Depends(get_db),
) -> WaitlistOut:
    """Register interest on the Urganch closed-beta waitlist."""
    entry = WaitlistEntry(
        phone_e164=payload.phone_e164,
        email=payload.email,
        full_name=payload.full_name,
        city=payload.city,
    )
    db.add(entry)
    db.commit()
    db.refresh(entry)
    return WaitlistOut.model_validate(entry)


@auth_router.post(
    "/api/v1/auth/otp/request",
    response_model=OTPRequestOut,
    summary="Telefon yoki emailga bir martalik OTP kod yuborish",
    responses=error_responses(422),
)
def request_otp(
    payload: OTPRequestIn,
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> OTPRequestOut:
    """Generate and dispatch a 6-digit OTP code via the configured OTP adapter."""
    identifier = payload.phone_e164 or payload.email or ""
    channel = "phone" if payload.phone_e164 else "email"
    code = f"{secrets.randbelow(900000) + 100000}"

    challenge = OTPChallenge(
        identifier=identifier,
        channel=channel,
        code_hash=hash_secret_value(code),
        expires_at=utc_now() + timedelta(minutes=10),
    )
    db.add(challenge)
    db.commit()

    provider = get_otp_provider(settings)
    dispatch = provider.send_otp(identifier, code)
    dev_code = dispatch.dev_code if settings.app_env != "production" else None

    return OTPRequestOut(
        provider=dispatch.provider,
        identifier=identifier,
        channel=channel,
        expires_in_seconds=600,
        dev_code=dev_code,
    )


@auth_router.post(
    "/api/v1/auth/otp/verify",
    response_model=AuthTokenResponse,
    summary="OTP kodni tasdiqlash va tizimga kirish",
    responses=error_responses(401, 403, 422),
)
def verify_otp(
    payload: OTPVerifyIn,
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
    user_agent: str | None = Header(default=None),
) -> AuthTokenResponse:
    """Verify OTP code, enforce pilot invite gate for new accounts, and issue JWT session."""
    identifier = payload.phone_e164 or payload.email or ""
    challenge = db.scalar(
        select(OTPChallenge)
        .where(
            OTPChallenge.identifier == identifier,
            OTPChallenge.consumed_at.is_(None),
        )
        .order_by(OTPChallenge.id.desc())
    )
    if challenge is None:
        raise AppError(ErrorCode.UNAUTHORIZED, "Faol OTP kod topilmadi", status_code=401)

    exp = challenge.expires_at
    if exp.tzinfo is None:
        exp = exp.replace(tzinfo=timezone.utc)
    if exp < utc_now():
        raise AppError(ErrorCode.UNAUTHORIZED, "OTP kod muddati tugagan", status_code=401)
    if challenge.attempts >= 5:
        raise AppError(ErrorCode.UNAUTHORIZED, "Urinishlar soni oshib ketdi", status_code=401)

    if not verify_secret_value(payload.code, challenge.code_hash):
        challenge.attempts += 1
        db.commit()
        raise AppError(ErrorCode.UNAUTHORIZED, "OTP kod noto'g'ri", status_code=401)

    # Check user / pilot invite before consuming challenge so user can retry with invite code
    user = (
        db.scalar(select(User).where(User.phone_e164 == payload.phone_e164))
        if payload.phone_e164
        else db.scalar(select(User).where(User.email == payload.email))
    )

    is_new = False
    if user is None:
        used_code = _consume_invite_if_required(db, payload.invite_code)
        user = User(
            phone_e164=payload.phone_e164,
            email=payload.email,
            full_name=payload.full_name,
            role=UserRole.B2C.value,
            subscription_tier=SubscriptionTier.FREE.value,
            invite_code_used=used_code,
        )
        db.add(user)
        db.flush()
        is_new = True
    elif not user.is_active:
        raise AppError(ErrorCode.UNAUTHORIZED, "Foydalanuvchi bloklangan", status_code=401)

    challenge.consumed_at = utc_now()
    return _issue_session_response(
        db, user, settings, is_new_user=is_new, user_agent=user_agent
    )


@auth_router.post(
    "/api/v1/auth/register",
    response_model=AuthTokenResponse,
    status_code=201,
    summary="Parol bilan ro'yxatdan o'tish",
    responses=error_responses(403, 409, 422),
)
def register_user(
    payload: RegisterIn,
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
    user_agent: str | None = Header(default=None),
) -> AuthTokenResponse:
    """Register a new B2C account with phone/email and password."""
    conditions = []
    if payload.phone_e164:
        conditions.append(User.phone_e164 == payload.phone_e164)
    if payload.email:
        conditions.append(User.email == payload.email)

    existing = db.scalar(select(User).where(or_(*conditions)))
    if existing is not None:
        raise AppError(
            ErrorCode.CONFLICT,
            "Ushbu telefon raqami yoki email allaqachon ro'yxatdan o'tgan",
            status_code=409,
        )

    used_code = _consume_invite_if_required(db, payload.invite_code)
    user = User(
        phone_e164=payload.phone_e164,
        email=payload.email,
        full_name=payload.full_name,
        password_hash=hash_secret_value(payload.password),
        role=UserRole.B2C.value,
        subscription_tier=SubscriptionTier.FREE.value,
        invite_code_used=used_code,
    )
    db.add(user)
    db.flush()
    return _issue_session_response(db, user, settings, is_new_user=True, user_agent=user_agent)


@auth_router.post(
    "/api/v1/auth/login",
    response_model=AuthTokenResponse,
    summary="Telefon/email va parol bilan kirish",
    responses=error_responses(401, 422),
)
def login_user(
    payload: LoginIn,
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
    user_agent: str | None = Header(default=None),
) -> AuthTokenResponse:
    """Authenticate an existing account with password and issue a JWT session."""
    user = (
        db.scalar(select(User).where(User.phone_e164 == payload.phone_e164))
        if payload.phone_e164
        else db.scalar(select(User).where(User.email == payload.email))
    )
    if user is None or not user.password_hash or not verify_secret_value(payload.password, user.password_hash):
        raise AppError(ErrorCode.UNAUTHORIZED, "Telefon/email yoki parol noto'g'ri", status_code=401)
    if not user.is_active:
        raise AppError(ErrorCode.UNAUTHORIZED, "Foydalanuvchi faol emas", status_code=401)

    return _issue_session_response(db, user, settings, is_new_user=False, user_agent=user_agent)


@auth_router.post(
    "/api/v1/auth/logout",
    response_model=LogoutResponse,
    summary="Joriy sessiyani yakunlash",
    responses=error_responses(401),
)
def logout_user(
    actor: AuthenticatedActor = Depends(get_current_actor),
    db: Session = Depends(get_db),
) -> LogoutResponse:
    """Revoke the active bearer session token."""
    if actor.jti:
        session_row = db.scalar(
            select(UserSession).where(UserSession.token_jti == actor.jti)
        )
        if session_row and session_row.revoked_at is None:
            session_row.revoked_at = utc_now()
            db.commit()
    return LogoutResponse(revoked=True, message="Tizimdan muvaffaqiyatli chiqdingiz")


@auth_router.get(
    "/api/v1/auth/me",
    response_model=UserOut,
    summary="Joriy foydalanuvchi ma'lumotlari",
    responses=error_responses(401),
)
def get_me(user: User = Depends(get_current_user)) -> UserOut:
    """Return the authenticated user's profile summary, role, and tier."""
    return UserOut.model_validate(user)


@auth_router.patch(
    "/api/v1/admin/pilot-mode",
    response_model=PilotStatusOut,
    tags=["Admin"],
    summary="Urganch yopiq pilot rejimini yoqish/o'chirish (Admin)",
    responses=error_responses(401, 403),
)
def update_pilot_mode(
    payload: PilotModeUpdateIn,
    _admin: User = Depends(require_db_roles(UserRole.ADMIN)),
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> PilotStatusOut:
    """Toggle Urganch closed-beta invite-only gate (Admin only)."""
    setting = db.get(PlatformSetting, 1)
    if setting is None:
        setting = PlatformSetting(
            id=1,
            default_city=settings.default_city,
            premium_price_uzs=settings.default_premium_price_uzs,
            default_commission_bps=settings.default_commission_bps,
            pilot_invite_only=payload.pilot_invite_only,
        )
        db.add(setting)
    else:
        setting.pilot_invite_only = payload.pilot_invite_only
    db.commit()
    db.refresh(setting)
    return PilotStatusOut(
        pilot_invite_only=setting.pilot_invite_only,
        default_city=setting.default_city,
    )


@auth_router.post(
    "/api/v1/admin/invite-codes",
    response_model=InviteCodeOut,
    status_code=201,
    tags=["Admin"],
    summary="Yangi pilot taklif kodi yaratish (Admin)",
    responses=error_responses(401, 403, 409),
)
def create_invite_code(
    payload: InviteCodeCreateIn,
    _admin: User = Depends(require_db_roles(UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> InviteCodeOut:
    """Create a pilot invite code for Urganch closed beta (Admin only)."""
    normalized_code = payload.code.strip().upper()
    if db.scalar(select(InviteCode).where(InviteCode.code == normalized_code)) is not None:
        raise AppError(ErrorCode.CONFLICT, "Bunday taklif kodi mavjud", status_code=409)
    invite = InviteCode(
        code=normalized_code,
        max_uses=payload.max_uses,
        note=payload.note,
    )
    db.add(invite)
    db.commit()
    db.refresh(invite)
    return InviteCodeOut.model_validate(invite)


@auth_router.get(
    "/api/v1/admin/invite-codes",
    response_model=list[InviteCodeOut],
    tags=["Admin"],
    summary="Taklif kodlari ro'yxati (Admin)",
    responses=error_responses(401, 403),
)
def list_invite_codes(
    _admin: User = Depends(require_db_roles(UserRole.ADMIN)),
    db: Session = Depends(get_db),
) -> list[InviteCodeOut]:
    """List all pilot invite codes (Admin only)."""
    rows = db.scalars(select(InviteCode).order_by(InviteCode.id.desc())).all()
    return [InviteCodeOut.model_validate(r) for r in rows]
