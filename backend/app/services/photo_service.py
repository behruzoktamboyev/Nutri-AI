from dataclasses import dataclass
from pathlib import Path
from uuid import uuid4

from app.core.config import Settings
from app.core.errors import AppError, ErrorCode

ALLOWED_PHOTO_MIME_TYPES: dict[str, str] = {
    "image/jpeg": ".jpg",
    "image/jpg": ".jpg",
    "image/png": ".png",
    "image/webp": ".webp",
}


@dataclass(frozen=True, slots=True)
class PhotoAddonDef:
    """Common Uzbek meal add-on toggled during photo review."""

    code: str
    label_uz: str
    weight_g: int
    kcal: int
    protein_g: float
    fat_g: float
    carbs_g: float


PHOTO_ADDONS: dict[str, PhotoAddonDef] = {
    "extra_yog": PhotoAddonDef(
        code="extra_yog",
        label_uz="Qo'shimcha yog' (1 osh qoshiq)",
        weight_g=15,
        kcal=130,
        protein_g=0.0,
        fat_g=14.5,
        carbs_g=0.0,
    ),
    "non": PhotoAddonDef(
        code="non",
        label_uz="Obi non (1 bo'lak)",
        weight_g=80,
        kcal=206,
        protein_g=6.2,
        fat_g=1.1,
        carbs_g=42.8,
    ),
    "salat": PhotoAddonDef(
        code="salat",
        label_uz="Achichuk salati (1 porsiya)",
        weight_g=150,
        kcal=36,
        protein_g=1.5,
        fat_g=0.3,
        carbs_g=7.2,
    ),
    "qatiq": PhotoAddonDef(
        code="qatiq",
        label_uz="Qatiq (100 ml)",
        weight_g=100,
        kcal=55,
        protein_g=3.1,
        fat_g=2.5,
        carbs_g=4.8,
    ),
}


def validate_and_store_photo(
    image_bytes: bytes,
    content_type: str | None,
    settings: Settings,
) -> tuple[str, str]:
    """Validate MIME type and byte size, then safely store under uploads/photos/."""
    mime = (content_type or "").split(";")[0].strip().lower()
    if mime not in ALLOWED_PHOTO_MIME_TYPES:
        raise AppError(
            ErrorCode.VALIDATION_ERROR,
            "Faqat JPEG, PNG yoki WEBP rasm formatlari qabul qilinadi",
            status_code=422,
        )
    if len(image_bytes) == 0:
        raise AppError(
            ErrorCode.VALIDATION_ERROR,
            "Yuklangan rasm fayli bo'sh",
            status_code=422,
        )
    if len(image_bytes) > settings.max_photo_upload_bytes:
        raise AppError(
            ErrorCode.VALIDATION_ERROR,
            "Rasm hajmi belgilangan maksimal limitdan oshib ketdi",
            status_code=422,
        )

    ext = ALLOWED_PHOTO_MIME_TYPES[mime]
    photos_dir = Path(settings.upload_dir) / "photos"
    photos_dir.mkdir(parents=True, exist_ok=True)
    safe_name = f"{uuid4().hex}{ext}"
    target = photos_dir / safe_name
    target.write_bytes(image_bytes)
    normalized_mime = "image/jpeg" if mime == "image/jpg" else mime
    return str(target), normalized_mime
