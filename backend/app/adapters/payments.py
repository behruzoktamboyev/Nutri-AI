from dataclasses import dataclass
from enum import Enum
from typing import Protocol
from uuid import uuid4

from app.core.config import Settings, get_settings
from app.core.money import ensure_int_uzs


class PaymentMethod(str, Enum):
    """Supported payment methods in Uzbekistan."""

    MOCK_CARD = "mock_card"
    PAYME = "payme"
    CLICK = "click"
    CASH_ON_DELIVERY = "cash_on_delivery"


class PaymentStatus(str, Enum):
    """Payment transaction lifecycle states."""

    PENDING = "pending"
    PAID = "paid"
    FAILED = "failed"
    CANCELLED = "cancelled"


@dataclass(frozen=True, slots=True)
class PaymentIntentResult:
    """Result of initiating or confirming a payment in integer UZS."""

    provider: str
    external_reference: str
    amount_uzs: int
    method: PaymentMethod
    status: PaymentStatus
    checkout_url: str | None = None


class PaymentProvider(Protocol):
    """Protocol for payment gateways (Payme, Click, Cash on Delivery, Mock)."""

    provider_name: str

    def create_payment(
        self,
        order_reference: str,
        amount_uzs: int,
        method: PaymentMethod,
    ) -> PaymentIntentResult:
        """Create a payment transaction for an integer UZS amount."""
        ...


class MockPaymentProvider:
    """Local mock payment driver supporting integer UZS card/Payme/Click and COD."""

    provider_name = "mock"

    def create_payment(
        self,
        order_reference: str,
        amount_uzs: int,
        method: PaymentMethod,
    ) -> PaymentIntentResult:
        validated_amount = ensure_int_uzs(amount_uzs, "amount_uzs")
        ref = f"mock-{order_reference}-{uuid4().hex[:8]}"
        status = (
            PaymentStatus.PENDING
            if method == PaymentMethod.CASH_ON_DELIVERY
            else PaymentStatus.PAID
        )
        return PaymentIntentResult(
            provider=self.provider_name,
            external_reference=ref,
            amount_uzs=validated_amount,
            method=method,
            status=status,
            checkout_url=None,
        )


def get_payment_provider(settings: Settings | None = None) -> PaymentProvider:
    """Resolve the active payment provider, falling back to MockPaymentProvider."""
    cfg = settings or get_settings()
    if cfg.payment_provider == "mock" or not cfg.payment_api_key:
        return MockPaymentProvider()
    return MockPaymentProvider()
