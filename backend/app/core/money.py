from dataclasses import dataclass


def ensure_int_uzs(value: int, field_name: str = "amount_uzs") -> int:
    """Validate that a monetary value is a non-negative integer in UZS (never float/bool)."""
    if isinstance(value, bool) or not isinstance(value, int):
        raise ValueError(f"{field_name} butun son (integer UZS) bo'lishi shart")
    if value < 0:
        raise ValueError(f"{field_name} manfiy bo'lishi mumkin emas")
    return value


def format_uzs(amount_uzs: int) -> str:
    """Format integer UZS as Uzbek space-grouped currency text, e.g. '39 000 so'm'."""
    validated = ensure_int_uzs(amount_uzs, "amount_uzs")
    return f"{validated:,}".replace(",", " ") + " so'm"


@dataclass(frozen=True, slots=True)
class OrderFinancialSnapshot:
    """Immutable integer-UZS financial snapshot computed at order checkout."""

    subtotal_uzs: int
    delivery_fee_uzs: int
    commission_rate_bps: int
    commission_uzs: int
    kitchen_payout_uzs: int
    total_uzs: int


def calculate_order_financials(
    subtotal_uzs: int,
    delivery_fee_uzs: int,
    commission_rate_bps: int,
) -> OrderFinancialSnapshot:
    """Calculate immutable integer UZS commission and payout fields for an order.

    Commission is applied to subtotal_uzs using basis points (100 bps = 1%),
    with half-up integer rounding: (subtotal_uzs * commission_rate_bps + 5000) // 10000.
    """
    subtotal = ensure_int_uzs(subtotal_uzs, "subtotal_uzs")
    delivery_fee = ensure_int_uzs(delivery_fee_uzs, "delivery_fee_uzs")
    if isinstance(commission_rate_bps, bool) or not isinstance(commission_rate_bps, int):
        raise ValueError("commission_rate_bps butun son bo'lishi shart")
    if commission_rate_bps < 0 or commission_rate_bps > 10000:
        raise ValueError("commission_rate_bps 0 dan 10000 gacha bo'lishi kerak")

    commission_uzs = (subtotal * commission_rate_bps + 5000) // 10000
    kitchen_payout_uzs = subtotal - commission_uzs
    total_uzs = subtotal + delivery_fee

    return OrderFinancialSnapshot(
        subtotal_uzs=subtotal,
        delivery_fee_uzs=delivery_fee,
        commission_rate_bps=commission_rate_bps,
        commission_uzs=commission_uzs,
        kitchen_payout_uzs=kitchen_payout_uzs,
        total_uzs=total_uzs,
    )
