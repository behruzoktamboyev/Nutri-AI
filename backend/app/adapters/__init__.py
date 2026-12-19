"""External service adapter interfaces and local mock drivers."""

from app.adapters.chat import (
    ChatContext,
    ChatProvider,
    DeepSeekNutritionChatProvider,
    MockNutritionChatProvider,
    get_chat_provider,
)
from app.adapters.llm import (
    DeepSeekLLMPlannerProvider,
    LLMPlannerProvider,
    MockLLMPlannerProvider,
    get_llm_planner,
)
from app.adapters.otp import MockOTPProvider, OTPProvider, get_otp_provider
from app.adapters.payments import MockPaymentProvider, PaymentProvider, get_payment_provider
from app.adapters.vlm import (
    DeepSeekVLMPhotoProvider,
    MockVLMPhotoProvider,
    VLMPhotoProvider,
    get_vlm_provider,
)

__all__ = [
    "ChatProvider",
    "ChatContext",
    "MockNutritionChatProvider",
    "DeepSeekNutritionChatProvider",
    "get_chat_provider",
    "OTPProvider",
    "MockOTPProvider",
    "get_otp_provider",
    "LLMPlannerProvider",
    "MockLLMPlannerProvider",
    "DeepSeekLLMPlannerProvider",
    "get_llm_planner",
    "VLMPhotoProvider",
    "MockVLMPhotoProvider",
    "DeepSeekVLMPhotoProvider",
    "get_vlm_provider",
    "PaymentProvider",
    "MockPaymentProvider",
    "get_payment_provider",
]
