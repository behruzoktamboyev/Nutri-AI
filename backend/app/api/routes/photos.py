from dataclasses import asdict
from datetime import date
from typing import Literal

from fastapi import APIRouter, Depends, File, Form, UploadFile
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.adapters import get_vlm_provider
from app.adapters.vlm import PhotoCatalogDish
from app.api.deps import require_db_premium
from app.core.config import Settings, get_settings
from app.core.errors import AppError, ErrorCode, error_responses
from app.db.base import utc_now
from app.db.models.auth import User
from app.db.models.dish import Dish
from app.db.models.log import FoodLog
from app.db.models.photo import AIPhotoAnalysis
from app.db.session import get_db
from app.schemas.log import FoodLogOut
from app.schemas.photo import (
    PhotoAddonOut,
    PhotoAnalysisOut,
    PhotoCandidateOut,
    PhotoConfirmIn,
    PhotoConfirmOut,
)
from app.services.photo_service import PHOTO_ADDONS, validate_and_store_photo

photos_router = APIRouter(prefix="/api/v1/photo-analyses", tags=["AI Photo Analysis"])


def _serialize_analysis(record: AIPhotoAnalysis) -> PhotoAnalysisOut:
    raw = record.raw_prediction_json or {}
    primary_raw = raw.get("primary") or {
        "matched_dish_id": record.ai_dish_id,
        "matched_dish_name_uz": record.ai_dish_name_uz,
        "estimated_weight_g": record.ai_weight_g,
        "estimated_kcal": record.ai_kcal,
        "protein_g": record.ai_protein_g,
        "fat_g": record.ai_fat_g,
        "carbs_g": record.ai_carbs_g,
        "confidence": record.confidence,
    }
    alts_raw = raw.get("alternatives") or []
    status_val: Literal["draft", "confirmed", "discarded"] = (
        record.status if record.status in ("draft", "confirmed", "discarded") else "draft"  # type: ignore[assignment]
    )

    return PhotoAnalysisOut(
        id=record.id,
        user_id=record.user_id,
        status=status_val,
        provider=record.provider,
        fallback_used=record.fallback_used,
        original_filename=record.original_filename,
        mime_type=record.mime_type,
        file_size_bytes=record.file_size_bytes,
        primary_candidate=PhotoCandidateOut(**primary_raw),
        alternatives=[PhotoCandidateOut(**alt) for alt in alts_raw],
        available_addons=[
            PhotoAddonOut(
                code=a.code,
                label_uz=a.label_uz,
                weight_g=a.weight_g,
                kcal=a.kcal,
                protein_g=a.protein_g,
                fat_g=a.fat_g,
                carbs_g=a.carbs_g,
            )
            for a in PHOTO_ADDONS.values()
        ],
        final_dish_id=record.final_dish_id,
        final_dish_name_uz=record.final_dish_name_uz,
        final_weight_g=record.final_weight_g,
        selected_addons=record.selected_addons,
        final_kcal=record.final_kcal,
        final_protein_g=record.final_protein_g,
        final_fat_g=record.final_fat_g,
        final_carbs_g=record.final_carbs_g,
        was_corrected=record.was_corrected,
        saved_food_log_id=record.saved_food_log_id,
        created_at=record.created_at,
        confirmed_at=record.confirmed_at,
    )


@photos_router.post(
    "/analyze",
    response_model=PhotoAnalysisOut,
    status_code=201,
    summary="Taom suratini AI tahlil qilish (Premium, tasdiqlashdan oldin qoralama)",
    responses=error_responses(401, 403, 422),
)
async def analyze_meal_photo(
    file: UploadFile = File(...),
    hint_uz: str | None = Form(default=None),
    user: User = Depends(require_db_premium),
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> PhotoAnalysisOut:
    """Upload a meal photo, run DB-first VLM analysis, and save a reviewable draft."""
    image_bytes = await file.read()
    stored_path, normalized_mime = validate_and_store_photo(
        image_bytes, file.content_type, settings
    )

    dishes = db.scalars(
        select(Dish).where(Dish.is_archived.is_(False)).order_by(Dish.id.asc())
    ).all()
    catalog = tuple(
        PhotoCatalogDish(
            dish_id=d.id,
            name_uz=d.name_uz,
            kcal_per_100g=d.kcal_per_100g,
            protein_g_per_100g=d.protein_g_per_100g,
            fat_g_per_100g=d.fat_g_per_100g,
            carbs_g_per_100g=d.carbs_g_per_100g,
            default_portion_g=d.default_portion_g,
        )
        for d in dishes
    )

    vlm = get_vlm_provider(settings)
    result = vlm.analyze_photo(
        image_bytes,
        file.filename or "meal.jpg",
        hint_uz=hint_uz,
        mime_type=normalized_mime,
        catalog_dishes=catalog,
    )

    raw_json = {
        "provider": result.provider,
        "fallback_used": result.fallback_used,
        "primary": asdict(result.primary_candidate),
        "alternatives": [asdict(alt) for alt in result.alternatives],
    }

    analysis = AIPhotoAnalysis(
        user_id=user.id,
        image_path=stored_path,
        original_filename=file.filename or "meal.jpg",
        mime_type=normalized_mime,
        file_size_bytes=len(image_bytes),
        provider=result.provider,
        fallback_used=result.fallback_used,
        status="draft",
        raw_prediction_json=raw_json,
        ai_dish_id=result.primary_candidate.matched_dish_id,
        ai_dish_name_uz=result.primary_candidate.matched_dish_name_uz,
        ai_weight_g=result.primary_candidate.estimated_weight_g,
        ai_kcal=result.primary_candidate.estimated_kcal,
        ai_protein_g=result.primary_candidate.protein_g,
        ai_fat_g=result.primary_candidate.fat_g,
        ai_carbs_g=result.primary_candidate.carbs_g,
        confidence=result.primary_candidate.confidence,
    )
    db.add(analysis)
    db.commit()
    db.refresh(analysis)
    return _serialize_analysis(analysis)


@photos_router.post(
    "/{analysis_id}/confirm",
    response_model=PhotoConfirmOut,
    summary="Foto tahlilini tasdiqlash/tuzatish va kundalikka saqlash (Premium)",
    responses=error_responses(401, 403, 404, 409, 422),
)
def confirm_photo_analysis(
    analysis_id: int,
    payload: PhotoConfirmIn,
    user: User = Depends(require_db_premium),
    db: Session = Depends(get_db),
) -> PhotoConfirmOut:
    """Apply user dish/weight/addon corrections and save the finalized entry to food_logs."""
    analysis = db.scalar(
        select(AIPhotoAnalysis).where(
            AIPhotoAnalysis.id == analysis_id,
            AIPhotoAnalysis.user_id == user.id,
        )
    )
    if analysis is None:
        raise AppError(ErrorCode.NOT_FOUND, "Foto tahlili topilmadi", status_code=404)
    if analysis.status == "confirmed":
        raise AppError(
            ErrorCode.CONFLICT,
            "Ushbu foto tahlili allaqachon tasdiqlangan",
            status_code=409,
        )

    final_dish: Dish | None = None
    if payload.dish_id is not None:
        final_dish = db.get(Dish, payload.dish_id)
        if final_dish is None or final_dish.is_archived:
            raise AppError(ErrorCode.NOT_FOUND, "Tanlangan taom topilmadi", status_code=404)

    if final_dish is not None:
        factor = payload.weight_g / 100.0
        base_kcal = final_dish.kcal_per_100g * factor
        base_p = final_dish.protein_g_per_100g * factor
        base_f = final_dish.fat_g_per_100g * factor
        base_c = final_dish.carbs_g_per_100g * factor
        base_fib = final_dish.fiber_g_per_100g * factor
        final_name = final_dish.name_uz
        final_dish_id: int | None = final_dish.id
    else:
        ratio = payload.weight_g / max(1, analysis.ai_weight_g)
        base_kcal = analysis.ai_kcal * ratio
        base_p = analysis.ai_protein_g * ratio
        base_f = analysis.ai_fat_g * ratio
        base_c = analysis.ai_carbs_g * ratio
        base_fib = 0.0
        final_name = payload.dish_name_uz or analysis.ai_dish_name_uz
        final_dish_id = analysis.ai_dish_id if payload.dish_name_uz is None else None

    unique_addons = list(dict.fromkeys(payload.addons))
    addon_weight_g = 0
    for code in unique_addons:
        addon = PHOTO_ADDONS[code]
        addon_weight_g += addon.weight_g
        base_kcal += addon.kcal
        base_p += addon.protein_g
        base_f += addon.fat_g
        base_c += addon.carbs_g

    total_weight_g = payload.weight_g + addon_weight_g
    final_kcal = round(base_kcal)
    final_p = round(base_p, 1)
    final_f = round(base_f, 1)
    final_c = round(base_c, 1)

    was_corrected = (
        final_dish_id != analysis.ai_dish_id
        or final_name != analysis.ai_dish_name_uz
        or payload.weight_g != analysis.ai_weight_g
        or len(unique_addons) > 0
    )

    log_date = payload.logged_date or date.today()
    food_log = FoodLog(
        user_id=user.id,
        logged_date=log_date,
        meal_slot=payload.meal_slot,
        source_type="photo_ai",
        dish_id=final_dish_id,
        photo_analysis_id=analysis.id,
        title_uz=final_name,
        weight_g=float(total_weight_g),
        portion_multiplier=1.0,
        kcal=final_kcal,
        protein_g=final_p,
        fat_g=final_f,
        carbs_g=final_c,
        fiber_g=round(base_fib, 1),
        notes=(
            f"AI foto tahlili (qo'shimchalar: {', '.join(unique_addons)})"
            if unique_addons
            else "AI foto tahlili"
        ),
    )
    db.add(food_log)
    db.flush()

    analysis.final_dish_id = final_dish_id
    analysis.final_dish_name_uz = final_name
    analysis.final_weight_g = total_weight_g
    analysis.selected_addons = unique_addons
    analysis.final_kcal = final_kcal
    analysis.final_protein_g = final_p
    analysis.final_fat_g = final_f
    analysis.final_carbs_g = final_c
    analysis.was_corrected = was_corrected
    analysis.saved_food_log_id = food_log.id
    analysis.status = "confirmed"
    analysis.confirmed_at = utc_now()

    db.commit()
    db.refresh(analysis)
    db.refresh(food_log)
    return PhotoConfirmOut(
        analysis=_serialize_analysis(analysis),
        food_log=FoodLogOut.model_validate(food_log),
    )


@photos_router.get(
    "",
    response_model=list[PhotoAnalysisOut],
    summary="Foto tahlillari tarixi va qoralamalar (Premium)",
    responses=error_responses(401, 403),
)
def list_photo_analyses(
    user: User = Depends(require_db_premium),
    db: Session = Depends(get_db),
) -> list[PhotoAnalysisOut]:
    """List user's photo analysis drafts and confirmed analyses (Premium only)."""
    rows = db.scalars(
        select(AIPhotoAnalysis)
        .where(AIPhotoAnalysis.user_id == user.id)
        .order_by(AIPhotoAnalysis.id.desc())
        .limit(30)
    ).all()
    return [_serialize_analysis(r) for r in rows]


@photos_router.get(
    "/{analysis_id}",
    response_model=PhotoAnalysisOut,
    summary="Foto tahlili tafsiloti (Premium)",
    responses=error_responses(401, 403, 404),
)
def get_photo_analysis(
    analysis_id: int,
    user: User = Depends(require_db_premium),
    db: Session = Depends(get_db),
) -> PhotoAnalysisOut:
    """Fetch a single photo analysis draft or confirmed record (Premium only)."""
    record = db.scalar(
        select(AIPhotoAnalysis).where(
            AIPhotoAnalysis.id == analysis_id,
            AIPhotoAnalysis.user_id == user.id,
        )
    )
    if record is None:
        raise AppError(ErrorCode.NOT_FOUND, "Foto tahlili topilmadi", status_code=404)
    return _serialize_analysis(record)
