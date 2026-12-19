from fastapi import APIRouter, Depends
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.adapters import (
    get_llm_planner,
    get_otp_provider,
    get_payment_provider,
    get_vlm_provider,
)
from app.core.config import Settings, get_settings
from app.core.errors import error_responses
from app.core.money import format_uzs
from app.db.models import DeliveryZone, PlatformSetting
from app.db.session import get_db
from app.schemas.common import ActiveProvidersOut, DeliveryZoneOut, HealthResponse, MetaResponse

system_router = APIRouter(tags=["System"])


@system_router.get(
    "/health",
    response_model=HealthResponse,
    summary="Servis holatini tekshirish",
    responses=error_responses(500),
)
def health_check(settings: Settings = Depends(get_settings)) -> HealthResponse:
    """Return service liveness metadata."""
    return HealthResponse(
        status="ok",
        service=settings.app_name,
        version=settings.app_version,
    )


@system_router.get(
    "/api/v1/meta",
    response_model=MetaResponse,
    summary="Platforma konfiguratsiyasi va Urganch yetkazib berish zonalari",
    responses=error_responses(500),
)
def get_platform_meta(
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> MetaResponse:
    """Return core platform invariants, active adapter drivers, and active delivery zones."""
    platform_setting = db.get(PlatformSetting, 1)
    premium_price_uzs = (
        platform_setting.premium_price_uzs
        if platform_setting
        else settings.default_premium_price_uzs
    )
    commission_bps = (
        platform_setting.default_commission_bps
        if platform_setting
        else settings.default_commission_bps
    )
    default_city = (
        platform_setting.default_city if platform_setting else settings.default_city
    )
    pilot_invite_only = (
        platform_setting.pilot_invite_only
        if platform_setting
        else settings.pilot_invite_only
    )

    zones = db.scalars(
        select(DeliveryZone)
        .where(DeliveryZone.is_active.is_(True))
        .order_by(DeliveryZone.id.asc())
    ).all()

    return MetaResponse(
        app_name=settings.app_name,
        version=settings.app_version,
        default_city=default_city,
        premium_price_uzs=premium_price_uzs,
        premium_price_formatted=format_uzs(premium_price_uzs),
        default_commission_bps=commission_bps,
        min_commission_bps=settings.min_commission_bps,
        max_commission_bps=settings.max_commission_bps,
        pilot_invite_only=pilot_invite_only,
        providers=ActiveProvidersOut(
            otp=get_otp_provider(settings).provider_name,
            llm=get_llm_planner(settings).provider_name,
            vlm=get_vlm_provider(settings).provider_name,
            payment=get_payment_provider(settings).provider_name,
        ),
        delivery_zones=[DeliveryZoneOut.model_validate(z) for z in zones],
    )
