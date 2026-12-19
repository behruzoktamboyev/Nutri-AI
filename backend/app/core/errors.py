from enum import Enum
from typing import Any

from fastapi import FastAPI, Request
from fastapi.encoders import jsonable_encoder
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from pydantic import BaseModel, Field
from starlette.exceptions import HTTPException as StarletteHTTPException


class ErrorCode(str, Enum):
    """Machine-readable error codes returned across all API error responses."""

    UNAUTHORIZED = "UNAUTHORIZED"
    FORBIDDEN_ROLE = "FORBIDDEN_ROLE"
    FORBIDDEN_CLIENT = "FORBIDDEN_CLIENT"
    PREMIUM_REQUIRED = "PREMIUM_REQUIRED"
    INVITE_REQUIRED = "INVITE_REQUIRED"
    ONBOARDING_INCOMPLETE = "ONBOARDING_INCOMPLETE"
    VALIDATION_ERROR = "VALIDATION_ERROR"
    NOT_FOUND = "NOT_FOUND"
    CONFLICT = "CONFLICT"
    RATE_LIMITED = "RATE_LIMITED"
    INTERNAL_ERROR = "INTERNAL_ERROR"


class ErrorResponse(BaseModel):
    """Standardized API error payload."""

    error_code: ErrorCode
    message: str
    details: Any | None = Field(default=None)


class AppError(Exception):
    """Domain/HTTP error carrying a predictable machine-readable error_code."""

    def __init__(
        self,
        error_code: ErrorCode,
        message: str,
        status_code: int = 400,
        details: Any | None = None,
    ) -> None:
        super().__init__(message)
        self.error_code = error_code
        self.message = message
        self.status_code = status_code
        self.details = details


def error_responses(*status_codes: int) -> dict[int | str, dict[str, Any]]:
    """OpenAPI response map documenting ErrorResponse for common HTTP errors."""
    descriptions = {
        400: "So'rov parametrlarida xatolik",
        401: "Autentifikatsiya talab qilinadi",
        403: "Ruxsat yo'q yoki Premium obuna talab qilinadi",
        404: "Resurs topilmadi",
        409: "Ma'lumotlar ziddiyati",
        422: "Tekshiruv xatosi",
        429: "So'rovlar soni chegaradan oshdi",
    }
    return {
        code: {"model": ErrorResponse, "description": descriptions.get(code, "Xatolik")}
        for code in status_codes
    }


def register_exception_handlers(app: FastAPI) -> None:
    """Attach uniform JSON error handlers to the FastAPI application."""

    @app.exception_handler(AppError)
    async def handle_app_error(_request: Request, exc: AppError) -> JSONResponse:
        payload = ErrorResponse(
            error_code=exc.error_code,
            message=exc.message,
            details=exc.details,
        )
        return JSONResponse(status_code=exc.status_code, content=payload.model_dump())

    @app.exception_handler(RequestValidationError)
    async def handle_validation_error(
        _request: Request, exc: RequestValidationError
    ) -> JSONResponse:
        safe_errors = jsonable_encoder(
            exc.errors(),
            custom_encoder={Exception: lambda e: str(e)},
        )
        payload = ErrorResponse(
            error_code=ErrorCode.VALIDATION_ERROR,
            message="Kiritilgan ma'lumotlar noto'g'ri",
            details=safe_errors,
        )
        return JSONResponse(status_code=422, content=payload.model_dump())

    @app.exception_handler(StarletteHTTPException)
    async def handle_http_exception(
        _request: Request, exc: StarletteHTTPException
    ) -> JSONResponse:
        code_map = {
            401: ErrorCode.UNAUTHORIZED,
            403: ErrorCode.FORBIDDEN_ROLE,
            404: ErrorCode.NOT_FOUND,
            409: ErrorCode.CONFLICT,
            422: ErrorCode.VALIDATION_ERROR,
        }
        error_code = code_map.get(exc.status_code, ErrorCode.VALIDATION_ERROR)
        payload = ErrorResponse(
            error_code=error_code,
            message=str(exc.detail),
            details=None,
        )
        return JSONResponse(status_code=exc.status_code, content=payload.model_dump())
