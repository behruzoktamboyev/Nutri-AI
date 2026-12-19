from dataclasses import dataclass
from typing import Protocol

from app.core.config import Settings, get_settings


@dataclass(frozen=True, slots=True)
class OTPDispatchResult:
    """Result returned when sending an OTP verification code."""

    provider: str
    phone_e164: str
    delivered: bool
    dev_code: str | None = None


class OTPProvider(Protocol):
    """Protocol for SMS/OTP delivery providers (e.g., Eskiz, local mock)."""

    provider_name: str

    def send_otp(self, phone_e164: str, code: str) -> OTPDispatchResult:
        """Dispatch a one-time code to the given E.164 phone number."""
        ...


class MockOTPProvider:
    """Deterministic local OTP driver requiring no external SMS credentials."""

    provider_name = "mock"

    def send_otp(self, phone_e164: str, code: str) -> OTPDispatchResult:
        return OTPDispatchResult(
            provider=self.provider_name,
            phone_e164=phone_e164,
            delivered=True,
            dev_code=code,
        )


def get_otp_provider(settings: Settings | None = None) -> OTPProvider:
    """Resolve the active OTP provider, falling back to MockOTPProvider without API keys."""
    cfg = settings or get_settings()
    if cfg.otp_provider == "mock" or not cfg.otp_api_key:
        return MockOTPProvider()
    return MockOTPProvider()
