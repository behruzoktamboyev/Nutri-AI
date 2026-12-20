from functools import lru_cache
from typing import Literal

from pydantic import Field
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """Application settings loaded from environment variables or .env."""

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    app_name: str = "Nutri AI API"
    app_version: str = "0.1.0"
    app_env: Literal["development", "test", "production"] = "development"
    api_v1_prefix: str = "/api/v1"
    public_base_url: str = "https://nutri-ai-6zar.onrender.com"

    database_url: str = "sqlite:///./nutri_ai.db"
    cors_origins: str = "*"

    auth_secret: str = "dev-change-me-in-production"
    access_token_ttl_minutes: int = 60 * 24 * 7
    app_client_key: str = ""
    demo_password: str = "NutriDemo123!"
    expose_demo_accounts: bool = True
    chat_rate_limit_per_minute: int = Field(default=20, ge=1, le=1000)
    demo_accounts_rate_limit_per_minute: int = Field(default=30, ge=1, le=1000)

    otp_provider: Literal["mock", "eskiz"] = "mock"
    llm_provider: Literal["mock", "deepseek"] = "mock"
    vlm_provider: Literal["mock", "deepseek"] = "mock"
    payment_provider: Literal["mock", "payme", "click"] = "mock"

    otp_api_key: str | None = None
    deepseek_api_key: str | None = None
    deepseek_base_url: str = "https://api.deepseek.com"
    deepseek_model: str = "deepseek-flash"
    payment_api_key: str | None = None

    upload_dir: str = "./uploads"
    max_photo_upload_bytes: int = 10 * 1024 * 1024

    default_city: str = "Urganch"
    default_premium_price_uzs: int = Field(default=39000, ge=0)
    default_commission_bps: int = Field(default=1300, ge=1200, le=1500)
    min_commission_bps: int = 1200
    max_commission_bps: int = 1500
    pilot_invite_only: bool = False

    telegram_bot_token: str = ""
    web_app_url: str = ""

    def cors_origin_list(self) -> list[str]:
        raw = self.cors_origins.strip()
        if not raw:
            return []
        if raw == "*":
            return ["*"]
        return [
            item.strip().rstrip("/")
            for item in raw.split(",")
            if item.strip().rstrip("/")
        ]


@lru_cache(maxsize=1)
def get_settings() -> Settings:
    """Return cached application settings."""
    return Settings()
