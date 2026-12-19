from pydantic import BaseModel, ConfigDict, Field


class DeliveryZoneOut(BaseModel):
    """Configurable delivery zone representation."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    city: str
    name: str
    slug: str
    delivery_fee_uzs: int = Field(ge=0)
    estimated_minutes: int = Field(ge=1)
    is_active: bool


class ActiveProvidersOut(BaseModel):
    """Active external service adapter drivers."""

    otp: str
    llm: str
    vlm: str
    payment: str


class HealthResponse(BaseModel):
    """Service liveness response."""

    status: str = Field(examples=["ok"])
    service: str
    version: str


class MetaResponse(BaseModel):
    """Platform metadata, invariants, and active Urganch delivery zones."""

    app_name: str
    version: str
    language: str = "uz-Latn"
    currency: str = "UZS"
    metric_units: tuple[str, ...] = ("g", "kg", "ml", "cm", "kcal")
    default_city: str
    premium_price_uzs: int = Field(ge=0)
    premium_price_formatted: str
    default_commission_bps: int = Field(ge=1200, le=1500)
    min_commission_bps: int
    max_commission_bps: int
    pilot_invite_only: bool
    providers: ActiveProvidersOut
    delivery_zones: list[DeliveryZoneOut]
