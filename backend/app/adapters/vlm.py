import base64
from dataclasses import dataclass
import json
from typing import Protocol

import httpx

from app.core.config import Settings, get_settings
from app.core.uzbek import normalize_uzbek_latin


@dataclass(frozen=True, slots=True)
class PhotoCatalogDish:
    """Minimal Uzbek dish catalog entry used for DB-first photo matching."""

    dish_id: int
    name_uz: str
    kcal_per_100g: float
    protein_g_per_100g: float
    fat_g_per_100g: float
    carbs_g_per_100g: float
    default_portion_g: int


@dataclass(frozen=True, slots=True)
class PhotoCandidateEstimate:
    """Single candidate dish prediction from meal photo analysis."""

    matched_dish_name_uz: str
    estimated_weight_g: int
    estimated_kcal: int
    protein_g: float
    fat_g: float
    carbs_g: float
    confidence: float
    matched_dish_id: int | None = None


@dataclass(frozen=True, slots=True)
class VLMPhotoAnalysisResult:
    """Structured photo analysis output requiring user confirmation before save."""

    provider: str
    primary_candidate: PhotoCandidateEstimate
    alternatives: tuple[PhotoCandidateEstimate, ...]
    fallback_used: bool = False


class VLMPhotoProvider(Protocol):
    """Protocol for vision-language food photo analyzers."""

    provider_name: str

    def analyze_photo(
        self,
        image_bytes: bytes,
        filename: str,
        hint_uz: str | None = None,
        *,
        mime_type: str = "image/jpeg",
        catalog_dishes: tuple[PhotoCatalogDish, ...] = (),
    ) -> VLMPhotoAnalysisResult:
        """Analyze a food photo and return Uzbek dish candidates with metric weights."""
        ...


def _build_estimate_from_catalog(
    dish: PhotoCatalogDish,
    weight_g: int,
    confidence: float,
) -> PhotoCandidateEstimate:
    factor = weight_g / 100.0
    return PhotoCandidateEstimate(
        matched_dish_id=dish.dish_id,
        matched_dish_name_uz=dish.name_uz,
        estimated_weight_g=weight_g,
        estimated_kcal=round(dish.kcal_per_100g * factor),
        protein_g=round(dish.protein_g_per_100g * factor, 1),
        fat_g=round(dish.fat_g_per_100g * factor, 1),
        carbs_g=round(dish.carbs_g_per_100g * factor, 1),
        confidence=confidence,
    )


def _find_catalog_dish(
    catalog: tuple[PhotoCatalogDish, ...],
    keyword: str,
) -> PhotoCatalogDish | None:
    norm_kw = normalize_uzbek_latin(keyword)
    if not norm_kw:
        return None
    for dish in catalog:
        if norm_kw in normalize_uzbek_latin(dish.name_uz):
            return dish
    return None


class MockVLMPhotoProvider:
    """Deterministic local VLM driver matching Uzbek DB dishes first without API keys."""

    provider_name = "mock"

    def analyze_photo(
        self,
        image_bytes: bytes,
        filename: str,
        hint_uz: str | None = None,
        *,
        mime_type: str = "image/jpeg",
        catalog_dishes: tuple[PhotoCatalogDish, ...] = (),
    ) -> VLMPhotoAnalysisResult:
        del image_bytes, mime_type
        lowered = normalize_uzbek_latin(f"{filename} {hint_uz or ''}")

        if "manti" in lowered:
            primary_kw, alt_kw = "goshtli manti", "qovoqli manti"
            default_primary = PhotoCandidateEstimate(
                matched_dish_name_uz="Go'shtli manti",
                estimated_weight_g=280,
                estimated_kcal=602,
                protein_g=25.8,
                fat_g=22.4,
                carbs_g=72.8,
                confidence=0.86,
            )
            default_alt = PhotoCandidateEstimate(
                matched_dish_name_uz="Qovoqli manti",
                estimated_weight_g=280,
                estimated_kcal=454,
                protein_g=12.9,
                fat_g=10.6,
                carbs_g=76.2,
                confidence=0.61,
            )
        elif "shorva" in lowered:
            primary_kw, alt_kw = "qoy goshtli shorva", "mastava"
            default_primary = PhotoCandidateEstimate(
                matched_dish_name_uz="Qo'y go'shtli sho'rva",
                estimated_weight_g=400,
                estimated_kcal=352,
                protein_g=24.8,
                fat_g=17.6,
                carbs_g=23.2,
                confidence=0.84,
            )
            default_alt = PhotoCandidateEstimate(
                matched_dish_name_uz="Mastava",
                estimated_weight_g=400,
                estimated_kcal=416,
                protein_g=20.8,
                fat_g=13.6,
                carbs_g=52.0,
                confidence=0.58,
            )
        elif "somsa" in lowered or "samsa" in lowered:
            primary_kw, alt_kw = "tandir somsa", "kok somsa"
            default_primary = PhotoCandidateEstimate(
                matched_dish_name_uz="Tandir somsa (mol go'shtli)",
                estimated_weight_g=140,
                estimated_kcal=395,
                protein_g=15.1,
                fat_g=20.3,
                carbs_g=38.1,
                confidence=0.85,
            )
            default_alt = PhotoCandidateEstimate(
                matched_dish_name_uz="Ko'k somsa (parhez)",
                estimated_weight_g=120,
                estimated_kcal=235,
                protein_g=7.0,
                fat_g=6.5,
                carbs_g=36.6,
                confidence=0.60,
            )
        else:
            primary_kw, alt_kw = "tovuq palov", "choyxona palov"
            default_primary = PhotoCandidateEstimate(
                matched_dish_name_uz="Tovuq palov (yengil)",
                estimated_weight_g=320,
                estimated_kcal=531,
                protein_g=30.1,
                fat_g=14.7,
                carbs_g=69.8,
                confidence=0.82,
            )
            default_alt = PhotoCandidateEstimate(
                matched_dish_name_uz="Choyxona palov",
                estimated_weight_g=350,
                estimated_kcal=728,
                protein_g=25.2,
                fat_g=34.3,
                carbs_g=78.4,
                confidence=0.64,
            )

        primary_match = _find_catalog_dish(catalog_dishes, primary_kw)
        alt_match = _find_catalog_dish(catalog_dishes, alt_kw)

        primary = (
            _build_estimate_from_catalog(primary_match, primary_match.default_portion_g, 0.85)
            if primary_match
            else default_primary
        )
        alt = (
            _build_estimate_from_catalog(alt_match, alt_match.default_portion_g, 0.62)
            if alt_match
            else default_alt
        )

        return VLMPhotoAnalysisResult(
            provider=self.provider_name,
            primary_candidate=primary,
            alternatives=(alt,),
            fallback_used=False,
        )


class DeepSeekVLMPhotoProvider:
    """DeepSeek OpenAI-compatible Vision analyzer sending inline base64 data URLs."""

    provider_name = "deepseek"

    def __init__(self, settings: Settings) -> None:
        self._settings = settings
        self._fallback = MockVLMPhotoProvider()

    def analyze_photo(
        self,
        image_bytes: bytes,
        filename: str,
        hint_uz: str | None = None,
        *,
        mime_type: str = "image/jpeg",
        catalog_dishes: tuple[PhotoCatalogDish, ...] = (),
    ) -> VLMPhotoAnalysisResult:
        b64_image = base64.b64encode(image_bytes).decode("ascii")
        data_url = f"data:{mime_type};base64,{b64_image}"
        catalog_by_id = {d.dish_id: d for d in catalog_dishes}
        catalog_list = [
            {
                "dish_id": d.dish_id,
                "name_uz": d.name_uz,
                "default_portion_g": d.default_portion_g,
                "kcal_per_100g": d.kcal_per_100g,
            }
            for d in catalog_dishes[:60]
        ]

        prompt = (
            "Identify the meal in this photo. Match against the Uzbek dishes DB catalog FIRST "
            "(set matched_dish_id to the catalog dish_id). If not in catalog, set matched_dish_id to null "
            "and estimate generic Uzbek macros. User hint: "
            f"{hint_uz or 'none'}. "
            'Return strict JSON: {"primary": {"matched_dish_id": int|null, "matched_dish_name_uz": str, '
            '"estimated_weight_g": int, "estimated_kcal": int, "protein_g": float, "fat_g": float, '
            '"carbs_g": float, "confidence": float}, "alternatives": [...]}. '
            f"Catalog: {json.dumps(catalog_list, ensure_ascii=False)}"
        )

        url = f"{self._settings.deepseek_base_url.rstrip('/')}/chat/completions"
        headers = {
            "Authorization": f"Bearer {self._settings.deepseek_api_key}",
            "Content-Type": "application/json",
        }
        body = {
            "model": self._settings.deepseek_model,
            "messages": [
                {
                    "role": "system",
                    "content": "You are Nutri AI Uzbekistan food vision analyzer. Output strict JSON only.",
                },
                {
                    "role": "user",
                    "content": [
                        {"type": "text", "text": prompt},
                        {"type": "image_url", "image_url": {"url": data_url}},
                    ],
                },
            ],
            "response_format": {"type": "json_object"},
            "reasoning_effort": "none",
            "temperature": 0.2,
        }

        try:
            with httpx.Client(timeout=30.0) as client:
                resp = client.post(url, headers=headers, json=body)
                resp.raise_for_status()
                content = resp.json()["choices"][0]["message"]["content"]
                parsed = json.loads(content)
                primary_raw = parsed["primary"]
                primary = self._parse_candidate(primary_raw, catalog_by_id)
                alts = tuple(
                    self._parse_candidate(item, catalog_by_id)
                    for item in parsed.get("alternatives", [])[:3]
                )
                return VLMPhotoAnalysisResult(
                    provider=self.provider_name,
                    primary_candidate=primary,
                    alternatives=alts,
                    fallback_used=False,
                )
        except Exception:
            fallback_res = self._fallback.analyze_photo(
                image_bytes,
                filename,
                hint_uz,
                mime_type=mime_type,
                catalog_dishes=catalog_dishes,
            )
            return VLMPhotoAnalysisResult(
                provider=self.provider_name,
                primary_candidate=fallback_res.primary_candidate,
                alternatives=fallback_res.alternatives,
                fallback_used=True,
            )

    @staticmethod
    def _parse_candidate(
        raw: dict[str, object],
        catalog_by_id: dict[int, PhotoCatalogDish],
    ) -> PhotoCandidateEstimate:
        raw_dish_id = raw.get("matched_dish_id")
        weight_g = max(30, min(1500, int(raw.get("estimated_weight_g", 250))))  # type: ignore[arg-type]
        confidence = max(0.0, min(1.0, float(raw.get("confidence", 0.75))))  # type: ignore[arg-type]
        if raw_dish_id is not None and int(raw_dish_id) in catalog_by_id:  # type: ignore[arg-type]
            dish = catalog_by_id[int(raw_dish_id)]  # type: ignore[arg-type]
            return _build_estimate_from_catalog(dish, weight_g, confidence)
        return PhotoCandidateEstimate(
            matched_dish_id=None,
            matched_dish_name_uz=str(raw.get("matched_dish_name_uz", "Noma'lum taom")),
            estimated_weight_g=weight_g,
            estimated_kcal=max(0, int(raw.get("estimated_kcal", 350))),  # type: ignore[arg-type]
            protein_g=max(0.0, float(raw.get("protein_g", 12.0))),  # type: ignore[arg-type]
            fat_g=max(0.0, float(raw.get("fat_g", 10.0))),  # type: ignore[arg-type]
            carbs_g=max(0.0, float(raw.get("carbs_g", 40.0))),  # type: ignore[arg-type]
            confidence=confidence,
        )


def get_vlm_provider(settings: Settings | None = None) -> VLMPhotoProvider:
    """Use DeepSeek VLM automatically when DEEPSEEK_API_KEY is set, else MockVLMPhotoProvider."""
    cfg = settings or get_settings()
    if cfg.deepseek_api_key and cfg.deepseek_api_key.strip():
        return DeepSeekVLMPhotoProvider(cfg)
    return MockVLMPhotoProvider()
