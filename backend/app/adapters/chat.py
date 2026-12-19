from dataclasses import dataclass
from typing import Protocol

import httpx

from app.core.config import Settings, get_settings


@dataclass(frozen=True, slots=True)
class ChatContext:
    """Compact nutrition profile context passed to the AI assistant."""

    full_name: str | None = None
    goal: str | None = None
    target_kcal: int | None = None
    protein_g: int | None = None
    fat_g: int | None = None
    carbs_g: int | None = None
    water_ml: int | None = None
    allergies: tuple[str, ...] = ()
    disliked_foods: tuple[str, ...] = ()


class ChatProvider(Protocol):
    """Protocol for AI nutrition chat providers."""

    provider_name: str

    def reply(
        self,
        message: str,
        history: list[dict[str, str]],
        context: ChatContext,
    ) -> tuple[str, bool]:
        """Return (reply_text, fallback_used)."""
        ...


class MockNutritionChatProvider:
    """Local Uzbek nutrition assistant fallback when no LLM key is configured."""

    provider_name = "mock"

    def reply(
        self,
        message: str,
        history: list[dict[str, str]],
        context: ChatContext,
    ) -> tuple[str, bool]:
        lower = message.lower()
        goal_text = {
            "lose": "vazn kamaytirish",
            "maintain": "vaznni saqlash",
            "gain": "vazn oshirish",
        }.get(context.goal or "", "sog'lom ovqatlanish")
        target = context.target_kcal or 2000
        protein = context.protein_g or 120
        water = context.water_ml or 2000

        if any(word in lower for word in ("kaloriya", "kkal", "kcal", "bugun")):
            return (
                f"Sizning kunlik maqsadingiz {target} kcal va {protein} g oqsil. "
                "Bugun ovqatlarni teng taqsimlab, har birida oqsil va sabzavot qo'shishga harakat qiling.",
                False,
            )
        if any(word in lower for word in ("vazn", "ozish", "semiz", "tashla")):
            return (
                f"Maqsadingiz — {goal_text}. Kunlik {target} kcal atrofida saqlang, "
                "shirin ichimliklar va qovurilgan taomlarni kamaytiring, sabzavot va oqsilni ko'paytiring.",
                False,
            )
        if any(word in lower for word in ("kechki", "nonushta", "tushlik", "ovqat", "taom")):
            return (
                "Kechki ovqatga bug'da pishirilgan tovuq yoki baliq, sabzavotli salat va "
                "ozroq grechka yoki sabzavot pyuresi mos keladi. Portsiyani {target} kcal ichida ushlang.".replace(
                    "{target}", str(target)
                ),
                False,
            )
        if any(word in lower for word in ("allergiya", "allergen")):
            allergens = ", ".join(context.allergies) if context.allergies else "yo'q"
            return (
                f"Profilingizdagi allergenlar: {allergens}. Taom tanlashda tarkibini tekshirib, "
                "kerak bo'lsa ro'yxatdan chiqarib tashlang.",
                False,
            )
        if any(word in lower for word in ("suv", "ichimlik")):
            return (
                f"Kunlik suv maqsadingiz taxminan {water} ml. Ertalab bir stakan suv bilan boshlang "
                "va ovqatdan oldin iching.",
                False,
            )
        return (
            f"Men sizga {goal_text} bo'yicha maslahat beraman. Kunlik {target} kcal, "
            f"{protein} g oqsil va {water} ml suvni maqsad qilib oling. "
            "Savolingizni aniqroq yozsangiz, taom yoki parhez bo'yicha batafsil aytib beraman.",
            False,
        )


class DeepSeekNutritionChatProvider:
    """DeepSeek OpenAI-compatible chat provider with local Uzbek fallback."""

    provider_name = "deepseek"

    def __init__(self, settings: Settings) -> None:
        self._settings = settings
        self._fallback = MockNutritionChatProvider()

    def reply(
        self,
        message: str,
        history: list[dict[str, str]],
        context: ChatContext,
    ) -> tuple[str, bool]:
        context_lines = [
            f"Goal: {context.goal or 'maintain'}",
            f"Daily target: {context.target_kcal or 2000} kcal",
            f"Protein/Fat/Carbs: {context.protein_g or 120}/{context.fat_g or 70}/{context.carbs_g or 250} g",
            f"Water target: {context.water_ml or 2000} ml",
            f"Allergies: {', '.join(context.allergies) if context.allergies else 'none'}",
            f"Disliked foods: {', '.join(context.disliked_foods) if context.disliked_foods else 'none'}",
        ]
        messages: list[dict[str, str]] = [
            {
                "role": "system",
                "content": (
                    "You are Nutri AI, a friendly Uzbek Latin nutrition assistant. "
                    "Only discuss food, diet, calories, macros, hydration, meal planning and healthy eating habits. "
                    "Do NOT give exercise or workout advice. Never use Russian. "
                    "Keep answers practical and concise, using metric units and integer so'm if pricing appears. "
                    "Respect allergies and disliked foods strictly. "
                    "User profile: " + "; ".join(context_lines)
                ),
            }
        ]
        for turn in history[-10:]:
            messages.append({"role": turn["role"], "content": turn["content"]})
        messages.append({"role": "user", "content": message})

        url = f"{self._settings.deepseek_base_url.rstrip('/')}/chat/completions"
        headers = {
            "Authorization": f"Bearer {self._settings.deepseek_api_key}",
            "Content-Type": "application/json",
        }
        body = {
            "model": self._settings.deepseek_model,
            "messages": messages,
            "temperature": 0.4,
            "reasoning_effort": "none",
        }
        try:
            with httpx.Client(timeout=35.0) as client:
                response = client.post(url, headers=headers, json=body)
                response.raise_for_status()
                content = response.json()["choices"][0]["message"]["content"]
                text = str(content).strip()
                if text:
                    return text, False
        except Exception:
            pass
        return self._fallback.reply(message, history, context)


def get_chat_provider(settings: Settings | None = None) -> ChatProvider:
    """Use DeepSeek when configured, otherwise deterministic Uzbek mock replies."""
    cfg = settings or get_settings()
    if cfg.deepseek_api_key and cfg.deepseek_api_key.strip():
        return DeepSeekNutritionChatProvider(cfg)
    return MockNutritionChatProvider()
