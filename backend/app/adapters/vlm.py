from dataclasses import dataclass
from typing import Protocol

from app.core.config import Settings, get_settings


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


@dataclass(frozen=True, slots=True)
class VLMPhotoAnalysisResult:
    """Structured photo analysis output requiring user confirmation before save."""

    provider: str
    primary_candidate: PhotoCandidateEstimate
    alternatives: tuple[PhotoCandidateEstimate, ...]


class VLMPhotoProvider(Protocol):
    """Protocol for vision-language food photo analyzers."""

    provider_name: str

    def analyze_photo(
        self,
        image_bytes: bytes,
        filename: str,
        hint_uz: str | None = None,
    ) -> VLMPhotoAnalysisResult:
        """Analyze a food photo and return Uzbek dish candidates with metric weights."""
        ...


class MockVLMPhotoProvider:
    """Deterministic local VLM driver returning Uzbek dish estimates without API keys."""

    provider_name = "mock"

    def analyze_photo(
        self,
        image_bytes: bytes,
        filename: str,
        hint_uz: str | None = None,
    ) -> VLMPhotoAnalysisResult:
        lowered = f"{filename} {hint_uz or ''}".lower()
        if "manti" in lowered:
            primary = PhotoCandidateEstimate(
                matched_dish_name_uz="Go'shtli manti",
                estimated_weight_g=300,
                estimated_kcal=660,
                protein_g=27.0,
                fat_g=24.0,
                carbs_g=78.0,
                confidence=0.86,
            )
            alt = PhotoCandidateEstimate(
                matched_dish_name_uz="Qovoqli manti",
                estimated_weight_g=280,
                estimated_kcal=490,
                protein_g=14.0,
                fat_g=14.0,
                carbs_g=76.0,
                confidence=0.61,
            )
        elif "shorva" in lowered or "sho'rva" in lowered:
            primary = PhotoCandidateEstimate(
                matched_dish_name_uz="Qo'y go'shtli sho'rva",
                estimated_weight_g=400,
                estimated_kcal=380,
                protein_g=24.0,
                fat_g=18.0,
                carbs_g=28.0,
                confidence=0.84,
            )
            alt = PhotoCandidateEstimate(
                matched_dish_name_uz="Mastava",
                estimated_weight_g=380,
                estimated_kcal=410,
                protein_g=20.0,
                fat_g=15.0,
                carbs_g=46.0,
                confidence=0.58,
            )
        else:
            primary = PhotoCandidateEstimate(
                matched_dish_name_uz="Tovuq palov (yengil)",
                estimated_weight_g=320,
                estimated_kcal=544,
                protein_g=26.0,
                fat_g=16.0,
                carbs_g=72.0,
                confidence=0.82,
            )
            alt = PhotoCandidateEstimate(
                matched_dish_name_uz="Choyxona palov",
                estimated_weight_g=350,
                estimated_kcal=735,
                protein_g=24.5,
                fat_g=35.0,
                carbs_g=77.0,
                confidence=0.64,
            )

        return VLMPhotoAnalysisResult(
            provider=self.provider_name,
            primary_candidate=primary,
            alternatives=(alt,),
        )


def get_vlm_provider(settings: Settings | None = None) -> VLMPhotoProvider:
    """Resolve the active VLM photo analyzer, falling back to MockVLMPhotoProvider."""
    cfg = settings or get_settings()
    if cfg.vlm_provider == "mock" or not cfg.vlm_api_key:
        return MockVLMPhotoProvider()
    return MockVLMPhotoProvider()
