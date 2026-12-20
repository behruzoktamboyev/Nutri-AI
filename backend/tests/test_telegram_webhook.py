from typing import Any

from fastapi.testclient import TestClient

from app.api.routes import telegram as telegram_route
from app.core.config import Settings
from app.main import create_app


class _FakeAsyncClient:
    """Captures outbound Telegram Bot sendMessage calls without network access."""

    sent_calls: list[dict[str, Any]] = []

    def __init__(self, *args: Any, **kwargs: Any) -> None:
        self.timeout = kwargs.get("timeout")

    async def __aenter__(self) -> "_FakeAsyncClient":
        return self

    async def __aexit__(self, exc_type: Any, exc: Any, tb: Any) -> None:
        return None

    async def post(self, url: str, *, json: dict[str, Any] | None = None) -> None:
        self.sent_calls.append({"url": url, "json": json or {}, "timeout": self.timeout})


def _make_telegram_client(
    *,
    app_client_key: str = "",
    cors_origins: str = "*",
    telegram_bot_token: str = "123456:TEST_TOKEN",
    web_app_url: str = "https://nutri-ai.vercel.app",
) -> TestClient:
    settings = Settings(
        app_env="test",
        app_client_key=app_client_key,
        cors_origins=cors_origins,
        telegram_bot_token=telegram_bot_token,
        web_app_url=web_app_url,
    )
    return TestClient(create_app(settings))


def test_telegram_webhook_start_tables_food_and_unknown(monkeypatch) -> None:
    _FakeAsyncClient.sent_calls = []
    monkeypatch.setattr(telegram_route.httpx, "AsyncClient", _FakeAsyncClient)

    with _make_telegram_client(app_client_key="prod-secret") as client:
        # 1. /start succeeds even when APP_CLIENT_KEY is enforced without header
        r_start = client.post(
            "/api/v1/telegram/webhook",
            json={"update_id": 1, "message": {"chat": {"id": 9001}, "text": "/start"}},
        )
        assert r_start.status_code == 200
        assert r_start.json() == {"ok": True}

        # 2. /tables returns seeded Pevzner tables
        r_tables = client.post(
            "/api/v1/telegram/webhook",
            json={"update_id": 2, "message": {"chat": {"id": 9001}, "text": "/tables"}},
        )
        assert r_tables.status_code == 200

        # 3. Food lookup ("osh" / palov) + apostrophe ("yong'oq") + /check somsa
        r_osh = client.post(
            "/api/v1/telegram/webhook",
            json={"update_id": 3, "message": {"chat": {"id": 9001}, "text": "osh"}},
        )
        assert r_osh.status_code == 200

        r_nut = client.post(
            "/api/v1/telegram/webhook",
            json={"update_id": 4, "message": {"chat": {"id": 9001}, "text": "/check yong'oq"}},
        )
        assert r_nut.status_code == 200

        # 4. Unknown food
        r_unknown = client.post(
            "/api/v1/telegram/webhook",
            json={"update_id": 5, "message": {"chat": {"id": 9001}, "text": "kriptonit pizza 999"}},
        )
        assert r_unknown.status_code == 200

        # 5. Non-text update returns 200 immediately without calling sendMessage
        r_sticker = client.post(
            "/api/v1/telegram/webhook",
            json={"update_id": 6, "message": {"chat": {"id": 9001}, "sticker": {"file_id": "abc"}}},
        )
        assert r_sticker.status_code == 200
        assert r_sticker.json() == {"ok": True}

    calls = _FakeAsyncClient.sent_calls
    assert len(calls) == 5
    for call in calls:
        assert call["url"] == "https://api.telegram.org/bot123456:TEST_TOKEN/sendMessage"
        assert call["timeout"] == 10.0
        assert call["json"]["chat_id"] == 9001
        kb = call["json"]["reply_markup"]["inline_keyboard"]
        assert kb[0][0]["text"] == "Nutri AI ilovasini ochish"
        assert kb[0][0]["web_app"]["url"] == "https://nutri-ai.vercel.app"

    start_text = calls[0]["json"]["text"]
    assert "Nutri AI" in start_text
    assert "palov" in start_text

    tables_text = calls[1]["json"]["text"]
    for table_num in ("1", "5", "8", "9"):
        assert f"Stol №{table_num}" in tables_text

    osh_text = calls[2]["json"]["text"]
    assert "palov" in osh_text.lower()
    assert "kcal" in osh_text
    assert "Stol №1" in osh_text
    assert "Stol №9" in osh_text
    assert "dudlangan" not in osh_text.lower()

    nut_text = calls[3]["json"]["text"]
    assert "Yong'oq" in nut_text or "yong" in nut_text.lower()
    assert "kcal" in nut_text

    unknown_text = calls[4]["json"]["text"]
    assert "Bu taom bazada topilmadi" in unknown_text


def test_cors_wildcard_and_explicit_origins() -> None:
    wildcard_cfg = Settings(cors_origins="*")
    assert wildcard_cfg.cors_origin_list() == ["*"]

    explicit_cfg = Settings(cors_origins=" https://nutri-ai.vercel.app/ , https://web.telegram.org/ ")
    assert explicit_cfg.cors_origin_list() == [
        "https://nutri-ai.vercel.app",
        "https://web.telegram.org",
    ]

    with TestClient(create_app(Settings(app_env="test", cors_origins="*"))) as wild_client:
        res = wild_client.options(
            "/health",
            headers={
                "Origin": "https://nutri-ai.vercel.app",
                "Access-Control-Request-Method": "GET",
            },
        )
        assert res.status_code == 200
        assert res.headers.get("access-control-allow-origin") == "*"
        assert res.headers.get("access-control-allow-credentials") != "true"

    with TestClient(
        create_app(
            Settings(
                app_env="test",
                cors_origins="https://nutri-ai.vercel.app/ , https://t.me/",
            )
        )
    ) as strict_client:
        res = strict_client.options(
            "/api/v1/auth/login",
            headers={
                "Origin": "https://nutri-ai.vercel.app",
                "Access-Control-Request-Method": "POST",
                "Access-Control-Request-Headers": "Authorization, Content-Type",
            },
        )
        assert res.status_code == 200
        assert res.headers.get("access-control-allow-origin") == "https://nutri-ai.vercel.app"
        assert res.headers.get("access-control-allow-credentials") == "true"
