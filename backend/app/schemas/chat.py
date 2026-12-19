from typing import Literal

from pydantic import BaseModel, Field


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
