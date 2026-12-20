from collections.abc import AsyncIterator, Awaitable, Callable
from contextlib import asynccontextmanager
import hmac
from pathlib import Path

from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse, Response
from fastapi.staticfiles import StaticFiles

from app.api.routes.admin import admin_router
from app.api.routes.auth import auth_router
from app.api.routes.b2b import b2b_router
from app.api.routes.chat import chat_router
from app.api.routes.diet import diet_router, onboarding_router
from app.api.routes.dietitian import dietitian_router
from app.api.routes.dishes import dishes_router
from app.api.routes.kitchen import kitchen_router
from app.api.routes.logs import logs_router
from app.api.routes.marketplace import marketplace_router
from app.api.routes.orders import orders_router
from app.api.routes.photos import photos_router
from app.api.routes.plans import plans_router
from app.api.routes.profile import profile_router
from app.api.routes.subscriptions import subscriptions_router
from app.api.routes.system import system_router
from app.api.routes.telegram import telegram_router
from app.core.config import Settings, get_settings
from app.core.errors import ErrorCode, ErrorResponse, register_exception_handlers
from app.db.base import Base
from app.db.migrations import run_db_migrations
from app.db.models import seed_platform_defaults
from app.db.seed_data import seed_uzbek_catalog_and_demo_users
from app.db.seed_diet import seed_demo_onboarding, seed_diet_tables
from app.db.seed_marketplace import seed_marketplace_and_subscriptions
from app.db.seed_portals import seed_portals_and_analytics_baseline
from app.db.session import SessionLocal, engine


def init_database(settings: Settings) -> None:
    """Run Alembic schema migrations and seed idempotent baseline data."""
    run_db_migrations(engine)
    with SessionLocal() as db:
        seed_platform_defaults(db, settings)
        seed_uzbek_catalog_and_demo_users(db, settings)
        seed_marketplace_and_subscriptions(db, settings)
        seed_portals_and_analytics_baseline(db, settings)
        seed_diet_tables(db)
        seed_demo_onboarding(db)


@asynccontextmanager
async def lifespan(_app: FastAPI) -> AsyncIterator[None]:
    """Initialize database schema and baseline seed data on startup."""
    init_database(get_settings())
    yield


def create_app(settings: Settings | None = None) -> FastAPI:
    """Create and configure the FastAPI application instance."""
    cfg = settings or get_settings()
    is_prod = cfg.app_env == "production"
    app = FastAPI(
        title=cfg.app_name,
        version=cfg.app_version,
        description=(
            "Nutri AI backend API — shaxsiy ovqatlanish, o'zbek taomlari bazasi "
            "va Urganch shahri uchun standartlashtirilgan porsiyali yetkazib berish."
        ),
        docs_url=None if is_prod else "/docs",
        redoc_url=None if is_prod else "/redoc",
        openapi_url=None if is_prod else "/openapi.json",
        lifespan=lifespan,
    )
    if settings is not None:
        app.dependency_overrides[get_settings] = lambda: cfg

    expected_client_key = cfg.app_client_key.strip()
    if expected_client_key:

        @app.middleware("http")
        async def verify_app_client_key(
            request: Request,
            call_next: Callable[[Request], Awaitable[Response]],
        ) -> Response:
            path = request.url.path
            webhook_path = f"{cfg.api_v1_prefix.rstrip('/')}/telegram/webhook"
            if (
                path != "/health"
                and path != webhook_path
                and not path.startswith("/static/")
            ):
                provided = request.headers.get("X-App-Client-Key", "")
                if not hmac.compare_digest(provided, expected_client_key):
                    payload = ErrorResponse(
                        error_code=ErrorCode.FORBIDDEN_CLIENT,
                        message="Yaroqsiz yoki mavjud bo'lmagan ilova kaliti (X-App-Client-Key)",
                        details=None,
                    )
                    return JSONResponse(status_code=403, content=payload.model_dump())
            return await call_next(request)

    origins = cfg.cors_origin_list()
    if origins:
        is_wildcard = origins == ["*"]
        app.add_middleware(
            CORSMiddleware,
            allow_origins=["*"] if is_wildcard else origins,
            allow_credentials=False if is_wildcard else True,
            allow_methods=["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
            allow_headers=(
                ["*"]
                if is_wildcard
                else ["Authorization", "Content-Type", "X-App-Client-Key", "Accept"]
            ),
        )

    register_exception_handlers(app)
    static_dir = Path(__file__).resolve().parents[1] / "static"
    static_dir.mkdir(parents=True, exist_ok=True)
    app.mount("/static", StaticFiles(directory=str(static_dir)), name="static")
    app.include_router(system_router)
    app.include_router(auth_router)
    app.include_router(chat_router)
    app.include_router(onboarding_router)
    app.include_router(diet_router)
    app.include_router(profile_router)
    app.include_router(dishes_router)
    app.include_router(plans_router)
    app.include_router(logs_router)
    app.include_router(photos_router)
    app.include_router(marketplace_router)
    app.include_router(orders_router)
    app.include_router(subscriptions_router)
    app.include_router(kitchen_router)
    app.include_router(dietitian_router)
    app.include_router(b2b_router)
    app.include_router(admin_router)
    app.include_router(telegram_router)
    return app


app = create_app()
