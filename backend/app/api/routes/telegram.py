from typing import Any

from fastapi import APIRouter, Depends, Request
import httpx
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.config import Settings, get_settings
from app.db.models.diet import DietTable
from app.db.session import get_db
from app.services.diet_engine import evaluate_food_for_tables

telegram_router = APIRouter(prefix="/api/v1/telegram", tags=["telegram"])

_MAIN_TABLE_IDS = (1, 5, 8, 9)


def _webapp_reply_markup(settings: Settings) -> dict[str, Any] | None:
    url = settings.web_app_url.strip()
    if not url.startswith("https://"):
        return None
    return {
        "inline_keyboard": [
            [
                {
                    "text": "Nutri AI ilovasini ochish",
                    "web_app": {"url": url},
                }
            ]
        ]
    }


def _extract_command(text: str) -> tuple[str, str]:
    stripped = text.strip()
    if not stripped.startswith("/"):
        return "", stripped
    parts = stripped.split(maxsplit=1)
    cmd = parts[0].split("@", 1)[0].lower()
    arg = parts[1].strip() if len(parts) > 1 else ""
    return cmd, arg


def _intro_text() -> str:
    return (
        "Nutri AI — o'zbek taomlari, Pevzner shifobaxsh parhez stollari va "
        "tezkor ovqat tekshiruvi.\n\n"
        "Taom nomini yozing (masalan: palov, somsa, omlet, yong'oq) — kaloriya, "
        "makrolar va parhez stoli xulosasini ko'rsataman.\n"
        "Asosiy parhez stollari ro'yxati uchun: /tables"
    )


def _tables_text(db: Session) -> str:
    tables = db.scalars(
        select(DietTable)
        .where(DietTable.id.in_(_MAIN_TABLE_IDS))
        .order_by(DietTable.id.asc())
    ).all()
    if not tables:
        return "Parhez stollari hozircha topilmadi."
    lines = ["Asosiy Pevzner parhez stollari:"]
    for table in tables:
        summary = (table.summary_uz or table.title_uz).strip()
        if len(summary) > 110:
            summary = f"{summary[:107].rstrip()}..."
        lines.append(f"Stol №{table.id} — {table.title_uz}: {summary}")
    return "\n".join(lines)


def _food_lookup_text(db: Session, query: str) -> str:
    result = evaluate_food_for_tables(db, query, table_ids=(1, 9))
    if not result.get("found"):
        return (
            "Bu taom bazada topilmadi.\n"
            "Boshqa nom bilan urinib ko'ring (masalan: palov, somsa, omlet, yong'oq)."
        )

    lines = [
        f"{result['name_uz']} ({result['portion_g']} g):",
        f"{result['kcal']} kcal | Oqsil {result['protein_g']} g, "
        f"Yog' {result['fat_g']} g, Uglevod {result['carbs_g']} g",
        "",
        "Parhez stollari bo'yicha:",
    ]
    for item in result.get("verdicts", []):
        line = f"• {item['short_label']}: {item['verdict_uz']}"
        if item.get("reason_uz"):
            line += f" — {item['reason_uz']}"
        lines.append(line)
    return "\n".join(lines)


async def _send_telegram_message(
    *,
    token: str,
    chat_id: int | str,
    text: str,
    reply_markup: dict[str, Any] | None,
) -> None:
    if not token:
        return
    payload: dict[str, Any] = {
        "chat_id": chat_id,
        "text": text,
    }
    if reply_markup is not None:
        payload["reply_markup"] = reply_markup

    url = f"https://api.telegram.org/bot{token}/sendMessage"
    try:
        async with httpx.AsyncClient(timeout=10.0) as client:
            await client.post(url, json=payload)
    except httpx.HTTPError:
        # Never raise from webhook delivery so Telegram does not loop retries.
        return


@telegram_router.post(
    "/webhook",
    summary="Telegram Bot webhook (24/7 food check and Mini App launcher)",
)
async def telegram_webhook(
    request: Request,
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> dict[str, bool]:
    """Handle Telegram updates safely and acknowledge every update with HTTP 200."""
    try:
        update = await request.json()
    except Exception:
        return {"ok": True}

    if not isinstance(update, dict):
        return {"ok": True}

    message = update.get("message") or update.get("edited_message")
    if not isinstance(message, dict):
        return {"ok": True}

    chat = message.get("chat")
    chat_id = chat.get("id") if isinstance(chat, dict) else None
    raw_text = message.get("text")
    if chat_id is None or not isinstance(raw_text, str) or not raw_text.strip():
        return {"ok": True}

    cmd, arg = _extract_command(raw_text)
    if cmd in ("/start", "/help"):
        reply_text = _intro_text()
    elif cmd == "/tables":
        reply_text = _tables_text(db)
    elif cmd == "/check":
        if not arg:
            reply_text = (
                "Tekshirmoqchi bo'lgan taom nomini yozing. Masalan: /check palov"
            )
        else:
            reply_text = _food_lookup_text(db, arg)
    elif cmd:
        reply_text = _intro_text()
    else:
        reply_text = _food_lookup_text(db, arg)

    await _send_telegram_message(
        token=settings.telegram_bot_token.strip(),
        chat_id=chat_id,
        text=reply_text,
        reply_markup=_webapp_reply_markup(settings),
    )
    return {"ok": True}
