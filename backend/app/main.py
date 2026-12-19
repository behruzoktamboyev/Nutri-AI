from collections.abc import AsyncIterator
from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.api.routes.system import system_router
from app.core.config import Settings, get_settings
from app.core.errors import register_exception_handlers
from app.db.base import Base
from app.db.models import seed_platform_defaults
from app.db.session import SessionLocal, engine


def init_database(settings: Settings) -> None:
    """Create database tables and seed default Urganch zones & platform settings."""
    Base.metadata.create_all(bind=engine)
    with SessionLocal() as db:
        seed_platform_defaults(db, settings)


@asynccontextmanager
async def lifespan(_app: FastAPI) -> AsyncIterator[None]:
    """Initialize database schema and baseline defaults on startup."""
    init_database(get_settings())
    yield


def create_app(settings: Settings | None = None) -> FastAPI:
    """Create and configure the FastAPI application instance."""
    cfg = settings or get_settings()
    app = FastAPI(
        title=cfg.app_name,
        version=cfg.app_version,
        description=(
            "Nutri AI backend API — shaxsiy ovqatlanish, o'zbek taomlari bazasi "
            "va Urganch shahri uchun standartlashtirilgan porsiyali yetkazib berish."
        ),
        lifespan=lifespan,
    )

    origins = cfg.cors_origin_list()
    app.add_middleware(
        CORSMiddleware,
        allow_origins=origins,
        allow_credentials=origins != ["*"],
        allow_methods=["*"],
        allow_headers=["*"],
    )

    register_exception_handlers(app)
    app.include_router(system_router)
    return app


app = create_app()
