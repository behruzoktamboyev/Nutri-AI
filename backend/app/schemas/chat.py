from datetime import datetime
from typing import Literal

from pydantic import BaseModel, ConfigDict, Field, field_validator


class ChatTurnIn(BaseModel):
    """One previous chat turn supplied by the client."""

    role: Literal["user", "assistant"]
    content: str = Field(min_length=1, max_length=4000)


class ChatMessageIn(BaseModel):
    """User message for the Nutri AI nutrition assistant."""

    message: str = Field(min_length=1, max_length=2000)
    history: list[ChatTurnIn] = Field(default_factory=list, max_length=20)


class ChatReplyOut(BaseModel):
    """Nutrition assistant reply returned by the configured AI provider."""

    reply: str
    provider: str
    fallback_used: bool = False


class ChatStatusOut(BaseModel):
    """Public status of the AI nutrition assistant."""

    provider: str
    available: bool


class AiMemoryIn(BaseModel):
    """Create or update a persistent user note for AI chat memory."""

    content: str = Field(min_length=1, max_length=500)

    @field_validator("content")
    @classmethod
    def strip_non_empty(cls, value: str) -> str:
        cleaned = value.strip()
        if not cleaned:
            raise ValueError("Eslatma matni bo'sh bo'lishi mumkin emas")
        return cleaned


class AiMemoryOut(BaseModel):
    """Single saved AI memory entry."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    content: str
    created_at: datetime
    updated_at: datetime


class AiMemoryPayloadOut(BaseModel):
    """Compiled read-only user summary + user-curated AI memory list."""

    summary_lines: list[str]
    memories: list[AiMemoryOut]
