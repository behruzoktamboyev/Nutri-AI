from datetime import datetime

from pydantic import BaseModel, ConfigDict, Field, model_validator

from app.core.security import SubscriptionTier, UserRole
from app.core.uzbek import normalize_uzbek_phone


class OTPRequestIn(BaseModel):
    """Request an OTP code via phone (+998...) or email."""

    phone_e164: str | None = Field(default=None, examples=["+998901234567"])
    email: str | None = Field(default=None, examples=["user@nutriai.uz"])

    @model_validator(mode="after")
    def _validate_target(self) -> "OTPRequestIn":
        if not self.phone_e164 and not self.email:
            raise ValueError("phone_e164 yoki email kiritilishi shart")
        if self.phone_e164:
            self.phone_e164 = normalize_uzbek_phone(self.phone_e164)
        if self.email:
            self.email = self.email.strip().lower()
        return self


class OTPRequestOut(BaseModel):
    """OTP dispatch confirmation (dev_code returned only for mock/non-prod testing)."""

    provider: str
    identifier: str
    channel: str
    expires_in_seconds: int
    dev_code: str | None = None


class OTPVerifyIn(BaseModel):
    """Verify OTP code and optionally apply a pilot invite code for new registration."""

    phone_e164: str | None = Field(default=None, examples=["+998901234567"])
    email: str | None = Field(default=None, examples=["user@nutriai.uz"])
    code: str = Field(min_length=4, max_length=10, examples=["123456"])
    full_name: str | None = Field(default=None, max_length=120)
    invite_code: str | None = Field(default=None, max_length=64)

    @model_validator(mode="after")
    def _validate_target(self) -> "OTPVerifyIn":
        if not self.phone_e164 and not self.email:
            raise ValueError("phone_e164 yoki email kiritilishi shart")
        if self.phone_e164:
            self.phone_e164 = normalize_uzbek_phone(self.phone_e164)
        if self.email:
            self.email = self.email.strip().lower()
        return self


class RegisterIn(BaseModel):
    """Password-based registration via phone or email."""

    phone_e164: str | None = Field(default=None, examples=["+998901112233"])
    email: str | None = Field(default=None, examples=["newuser@nutriai.uz"])
    password: str = Field(min_length=6, max_length=128)
    full_name: str | None = Field(default=None, max_length=120)
    invite_code: str | None = Field(default=None, max_length=64)

    @model_validator(mode="after")
    def _validate_target(self) -> "RegisterIn":
        if not self.phone_e164 and not self.email:
            raise ValueError("phone_e164 yoki email kiritilishi shart")
        if self.phone_e164:
            self.phone_e164 = normalize_uzbek_phone(self.phone_e164)
        if self.email:
            self.email = self.email.strip().lower()
        return self


class LoginIn(BaseModel):
    """Password-based login via phone or email."""

    phone_e164: str | None = Field(default=None, examples=["+998900000002"])
    email: str | None = Field(default=None, examples=["free@nutriai.uz"])
    password: str = Field(min_length=1, max_length=128)

    @model_validator(mode="after")
    def _validate_target(self) -> "LoginIn":
        if not self.phone_e164 and not self.email:
            raise ValueError("phone_e164 yoki email kiritilishi shart")
        if self.phone_e164:
            self.phone_e164 = normalize_uzbek_phone(self.phone_e164)
        if self.email:
            self.email = self.email.strip().lower()
        return self


class UserOut(BaseModel):
    """Public authenticated user summary."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    phone_e164: str | None
    email: str | None
    full_name: str | None
    role: UserRole
    subscription_tier: SubscriptionTier
    is_active: bool
    invite_code_used: str | None
    created_at: datetime


class AuthTokenResponse(BaseModel):
    """Issued bearer session response."""

    access_token: str
    token_type: str = "bearer"
    expires_at: datetime
    is_new_user: bool = False
    user: UserOut


class LogoutResponse(BaseModel):
    """Session revocation confirmation."""

    revoked: bool = True
    message: str


class PilotStatusOut(BaseModel):
    """Urganch closed-beta gate status."""

    pilot_invite_only: bool
    default_city: str


class WaitlistIn(BaseModel):
    """Join closed-beta waitlist when invite-only mode is enabled."""

    phone_e164: str | None = None
    email: str | None = None
    full_name: str | None = Field(default=None, max_length=120)
    city: str = Field(default="Urganch", max_length=80)

    @model_validator(mode="after")
    def _validate_contact(self) -> "WaitlistIn":
        if not self.phone_e164 and not self.email:
            raise ValueError("phone_e164 yoki email kiritilishi shart")
        if self.phone_e164:
            self.phone_e164 = normalize_uzbek_phone(self.phone_e164)
        if self.email:
            self.email = self.email.strip().lower()
        return self


class WaitlistOut(BaseModel):
    """Waitlist confirmation."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    phone_e164: str | None
    email: str | None
    full_name: str | None
    city: str
    status: str
    created_at: datetime


class PilotModeUpdateIn(BaseModel):
    """Admin toggle for Urganch invite-only beta gate."""

    pilot_invite_only: bool


class InviteCodeCreateIn(BaseModel):
    """Create a pilot invite code."""

    code: str = Field(min_length=4, max_length=64)
    max_uses: int = Field(default=10, ge=1, le=10000)
    note: str | None = Field(default=None, max_length=255)


class InviteCodeOut(BaseModel):
    """Pilot invite code record."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    code: str
    max_uses: int
    uses_count: int
    is_active: bool
    note: str | None
    created_at: datetime
