from dataclasses import dataclass
import re
from typing import Protocol

import httpx

from app.core.config import Settings, get_settings
from app.core.uzbek import normalize_uzbek_latin


@dataclass(frozen=True, slots=True)
class ChatContext:
    """Comprehensive nutrition & therapeutic diet context passed to the AI assistant."""

    full_name: str | None = None
    goal: str | None = None
    target_kcal: int | None = None
    protein_g: int | None = None
    fat_g: int | None = None
    carbs_g: int | None = None
    water_ml: int | None = None
    allergies: tuple[str, ...] = ()
    disliked_foods: tuple[str, ...] = ()
    conditions: tuple[str, ...] = ()
    diet_table_id: int | None = None
    diet_table_title_uz: str | None = None
    diet_table_summary_uz: str | None = None
    allowed_foods: tuple[str, ...] = ()
    limited_foods: tuple[str, ...] = ()
    forbidden_foods: tuple[str, ...] = ()
    allowed_food_ids: tuple[str, ...] = ()
    forbidden_food_ids: tuple[str, ...] = ()
    allowed_methods: tuple[str, ...] = ()
    banned_methods: tuple[str, ...] = ()
    meals_per_day: int | None = None
    meal_windows_summary: str | None = None
    memories: tuple[str, ...] = ()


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


_NEGATION_MARKERS = (
    "taqiqlan",
    "mumkin emas",
    "istemol qilmang",
    "istemol qilish mumkin emas",
    "yemang",
    "qoching",
    "cheklang",
    "chiqarib tashlang",
    "chiqarildi",
    "olib tashlandi",
    "man etil",
    "mos kelmaydi",
    "tavsiya etilmaydi",
    "zararli",
    "voz keching",
)
_EXERCISE_TERMS = (
    "yugurish",
    "sport zal",
    "trenirovka",
    "jismoniy mashq",
    "fitness",
    "kardio",
    "turnik",
)
_CHAT_ALLERGY_EXPANSIONS = {
    "yongoq": ("yongoq", "yeryongoq", "findiq", "bodom"),
    "nuts": ("yongoq", "yeryongoq", "findiq", "bodom"),
    "sut": ("sut", "qatiq", "tvorog", "suzma", "sariyog", "kefir"),
    "laktoza": ("sut", "qatiq", "tvorog", "suzma", "sariyog", "kefir"),
    "tuxum": ("tuxum", "omlet"),
    "baliq": ("baliq", "sudak", "laqqa"),
    "gluten": ("bugdoy", "obi non", "patir", "manti", "somsa", "lagmon"),
}


def _sentence_has_term(norm_sentence: str, term: str) -> bool:
    if not term or not norm_sentence:
        return False
    tokens = term.split()
    if len(tokens) == 1:
        tok = tokens[0]
        if tok in norm_sentence.split():
            return True
        return len(tok) >= 5 and any(w.startswith(tok) for w in norm_sentence.split())
    return bool(re.search(rf"(?<!\w){re.escape(term)}(?!\w)", norm_sentence))


def sanitize_chat_reply(raw_reply: str, context: ChatContext) -> tuple[str, bool]:
    """Server-side guard preventing the assistant from recommending forbidden allergens, dislikes, or table-banned foods."""
    text = raw_reply.strip()
    if not text:
        return _safe_fallback_text(context, "Javob bo'sh bo'ldi"), True

    forbidden_terms: set[str] = set()
    for group in (context.allergies, context.disliked_foods, context.forbidden_foods):
        for raw in group:
            norm = normalize_uzbek_latin(raw)
            if norm:
                forbidden_terms.add(norm)
                for expanded in _CHAT_ALLERGY_EXPANSIONS.get(norm, ()):
                    forbidden_terms.add(expanded)

    lines = text.splitlines()
    safe_lines: list[str] = []
    violated_terms: list[str] = []
    removed_exercise = False

    for raw_line in lines:
        stripped_line = raw_line.strip()
        if not stripped_line:
            if safe_lines and safe_lines[-1] != "":
                safe_lines.append("")
            continue
        sentences = [s.strip() for s in re.split(r"(?<=[.!?])\s+", stripped_line) if s.strip()]
        safe_line_sentences: list[str] = []
        for sentence in sentences:
            # Reject Cyrillic/Russian lines
            if re.search(r"[\u0400-\u04FF]", sentence):
                removed_exercise = True
                continue
            norm_s = normalize_uzbek_latin(sentence)
            if any(_sentence_has_term(norm_s, ex) for ex in _EXERCISE_TERMS):
                removed_exercise = True
                continue
            is_warning = any(marker in norm_s for marker in _NEGATION_MARKERS)
            hit = next((t for t in sorted(forbidden_terms, key=len, reverse=True) if _sentence_has_term(norm_s, t)), None)
            if hit and not is_warning:
                violated_terms.append(hit)
                continue
            safe_line_sentences.append(sentence)
        if safe_line_sentences:
            safe_lines.append(" ".join(safe_line_sentences))

    combined = "\n".join(safe_lines).strip()
    if violated_terms:
        safe_foods = ", ".join(context.allowed_foods[:4]) or "bug'da pishirilgan tovuq, grechka, sabzavot sho'rva"
        warning = (
            f"Diqqat: sizning cheklovlaringiz ({', '.join(sorted(set(violated_terms)))}) "
            f"sababli ayrim taomlar tavsiyadan chiqarildi. "
            + (
                f"Parhez stoli №{context.diet_table_id} bo'yicha ruxsat etilgan xavfsiz taomlar: {safe_foods}."
                if context.diet_table_id
                else f"Xavfsiz muqobillar: {safe_foods}."
            )
        )
        return (f"{combined}\n\n{warning}".strip() if combined else warning), True

    if removed_exercise and not combined:
        return _safe_fallback_text(context), True

    return combined or _safe_fallback_text(context), False


def _safe_fallback_text(context: ChatContext, prefix: str = "") -> str:
    table_part = (
        f"Parhez stoli №{context.diet_table_id} ({context.diet_table_title_uz}) bo'yicha "
        if context.diet_table_id
        else ""
    )
    allowed_part = ", ".join(context.allowed_foods[:4])
    body = (
        f"{table_part}kunlik maqsadingiz {context.target_kcal or 2000} kcal "
        f"va {context.protein_g or 110} g oqsil."
        + (f" Ruxsat etilgan taomlar: {allowed_part}." if allowed_part else "")
    )
    return f"{prefix}: {body}".strip() if prefix else body


class MockNutritionChatProvider:
    """Local Uzbek nutrition assistant fallback respecting assigned Pevzner diet table & constraints."""

    provider_name = "mock"

    def reply(
        self,
        message: str,
        history: list[dict[str, str]],
        context: ChatContext,
    ) -> tuple[str, bool]:
        del history
        lower = normalize_uzbek_latin(message)
        goal_text = {
            "lose": "vazn kamaytirish",
            "maintain": "vaznni saqlash",
            "gain": "vazn oshirish",
        }.get(context.goal or "", "sog'lom ovqatlanish")
        target = context.target_kcal or 2000
        protein = context.protein_g or 120
        water = context.water_ml or 2000
        table_intro = (
            f"Sizga Parhez stoli №{context.diet_table_id} ({context.diet_table_title_uz}) tayinlangan. "
            if context.diet_table_id
            else ""
        )
        safe_examples = (
            ", ".join(context.allowed_foods[:4])
            if context.allowed_foods
            else "bug'da pishirilgan tovuq yoki baliq, grechka, sabzavot pyuresi"
        )
        avoid_examples = ", ".join(context.forbidden_foods[:3])

        if any(word in lower for word in ("kaloriya", "kkal", "kcal", "bugun")):
            return (
                f"{table_intro}Sizning kunlik maqsadingiz {target} kcal va {protein} g oqsil. "
                f"Bugun {safe_examples} kabi ruxsat etilgan taomlardan tanlang.",
                False,
            )
        if any(word in lower for word in ("vazn", "ozish", "semiz", "tashla")):
            avoid_note = f" {avoid_examples} ni taqiqlangan ro'yxatda qoldiring." if avoid_examples else ""
            return (
                f"{table_intro}Maqsadingiz — {goal_text}. Kunlik {target} kcal atrofida saqlang, "
                f"{safe_examples} kabi taomlarga ustunlik bering.{avoid_note}",
                False,
            )
        if any(word in lower for word in ("kechki", "nonushta", "tushlik", "ovqat", "taom", "mumkin")):
            return (
                f"{table_intro}Tavsiya etiladigan xavfsiz taomlar: {safe_examples}. "
                + (
                    f"Taqiqlanganlar ({avoid_examples}) dan saqlaning. "
                    if avoid_examples
                    else ""
                )
                + f"Kunlik me'yorni {target} kcal ichida ushlang.",
                False,
            )
        if any(word in lower for word in ("allergiya", "allergen", "yoqtir")):
            allergens = ", ".join(context.allergies) if context.allergies else "yo'q"
            dislikes = ", ".join(context.disliked_foods) if context.disliked_foods else "yo'q"
            return (
                f"Profilingizdagi allergenlar: {allergens}; yoqtirmaydiganlar: {dislikes}. "
                f"Ushbu mahsulotlar Parhez stoli №{context.diet_table_id or 15} ro'yxatidan avtomatik chiqarilgan.",
                False,
            )
        if any(word in lower for word in ("suv", "ichimlik")):
            return (
                f"Kunlik suv maqsadingiz taxminan {water} ml. "
                "Gazlangan shirin ichimliklar o'rniga toza suv yoki iliq choy iching.",
                False,
            )
        memory_note = (
            f" Shaxsiy eslatmalaringiz inobatga olindi: {'; '.join(context.memories[:2])}."
            if context.memories
            else ""
        )
        return (
            f"{table_intro}{goal_text.capitalize()} bo'yicha kunlik maqsadingiz {target} kcal, "
            f"{protein} g oqsil va {water} ml suv. "
            f"Xavfsiz taomlardan: {safe_examples}.{memory_note}",
            False,
        )


class DeepSeekNutritionChatProvider:
    """DeepSeek OpenAI-compatible chat provider with full diet table context & local fallback."""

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
            f"Conditions: {', '.join(context.conditions) if context.conditions else 'none'}",
            (
                f"Assigned Pevzner Diet Table: #{context.diet_table_id} ({context.diet_table_title_uz})"
                if context.diet_table_id
                else "Assigned Pevzner Diet Table: none"
            ),
            f"Allowed cooking methods: {', '.join(context.allowed_methods) if context.allowed_methods else 'standard'}",
            f"Banned cooking methods: {', '.join(context.banned_methods) if context.banned_methods else 'none'}",
            f"Allowed foods (DB IDs/names): {', '.join(context.allowed_food_ids[:12]) or ', '.join(context.allowed_foods[:12]) or 'standard'}",
            f"Limited foods: {', '.join(context.limited_foods[:8]) if context.limited_foods else 'none'}",
            f"Forbidden foods/IDs (NEVER recommend): {', '.join(context.forbidden_food_ids[:12]) or ', '.join(context.forbidden_foods[:12]) or 'none'}",
            f"Allergies (STRICTLY FORBIDDEN): {', '.join(context.allergies) if context.allergies else 'none'}",
            f"Disliked foods (NEVER recommend): {', '.join(context.disliked_foods) if context.disliked_foods else 'none'}",
            f"Meals per day: {context.meals_per_day or 4}; Windows: {context.meal_windows_summary or 'default'}",
            *(
                [f"User saved memories (respect unless conflicting with allergy/table rules): {' ; '.join(context.memories[:20])}"]
                if context.memories
                else []
            ),
        ]
        messages: list[dict[str, str]] = [
            {
                "role": "system",
                "content": (
                    "You are Nutri AI, a clinical-aware Uzbek Latin nutrition assistant. "
                    "Only discuss food, diet, Pevzner therapeutic diet tables, calories, macros, hydration, meal windows, and healthy eating. "
                    "Do NOT give exercise or workout advice. Never use Russian/Cyrillic. "
                    "Keep answers practical and concise, using metric units and integer so'm if pricing appears. "
                    "STRICT SAFETY RULE: NEVER suggest or recommend any food matching the user's allergies, disliked foods, or forbidden table items. "
                    "Prioritize foods from the user's assigned diet table allowed list. "
                    "User context: " + " | ".join(context_lines)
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
            "temperature": 0.3,
            "reasoning_effort": "none",
        }
        try:
            with httpx.Client(timeout=25.0) as client:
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
