from datetime import datetime

from sqlalchemy import JSON, Boolean, DateTime, Float, ForeignKey, Integer, String
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base, TimestampMixin


class AIPhotoAnalysis(TimestampMixin, Base):
    """AI food photo analysis storing raw AI prediction and final user-corrected fields."""

    __tablename__ = "ai_photo_analyses"

    id: Mapped[int] = mapped_column(Integer, primary_key=True, autoincrement=True)
    user_id: Mapped[int] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True
    )
    image_path: Mapped[str] = mapped_column(String(500), nullable=False)
    original_filename: Mapped[str] = mapped_column(String(255), nullable=False)
    mime_type: Mapped[str] = mapped_column(String(64), nullable=False)
    file_size_bytes: Mapped[int] = mapped_column(Integer, nullable=False)
    provider: Mapped[str] = mapped_column(String(32), nullable=False, default="mock")
    fallback_used: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    status: Mapped[str] = mapped_column(String(24), nullable=False, default="draft", index=True)

    # Raw AI prediction snapshot
    raw_prediction_json: Mapped[dict] = mapped_column(JSON, nullable=False)
    ai_dish_id: Mapped[int | None] = mapped_column(
        ForeignKey("dishes.id", ondelete="SET NULL"), nullable=True
    )
    ai_dish_name_uz: Mapped[str] = mapped_column(String(160), nullable=False)
    ai_weight_g: Mapped[int] = mapped_column(Integer, nullable=False)
    ai_kcal: Mapped[int] = mapped_column(Integer, nullable=False)
    ai_protein_g: Mapped[float] = mapped_column(Float, nullable=False)
    ai_fat_g: Mapped[float] = mapped_column(Float, nullable=False)
    ai_carbs_g: Mapped[float] = mapped_column(Float, nullable=False)
    confidence: Mapped[float] = mapped_column(Float, nullable=False)

    # Final user-confirmed / edited values
    final_dish_id: Mapped[int | None] = mapped_column(
        ForeignKey("dishes.id", ondelete="SET NULL"), nullable=True
    )
    final_dish_name_uz: Mapped[str | None] = mapped_column(String(160), nullable=True)
    final_weight_g: Mapped[int | None] = mapped_column(Integer, nullable=True)
    selected_addons: Mapped[list[str]] = mapped_column(JSON, nullable=False, default=list)
    final_kcal: Mapped[int | None] = mapped_column(Integer, nullable=True)
    final_protein_g: Mapped[float | None] = mapped_column(Float, nullable=True)
    final_fat_g: Mapped[float | None] = mapped_column(Float, nullable=True)
    final_carbs_g: Mapped[float | None] = mapped_column(Float, nullable=True)
    was_corrected: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    saved_food_log_id: Mapped[int | None] = mapped_column(
        ForeignKey("food_logs.id", ondelete="SET NULL"), nullable=True
    )
    confirmed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
