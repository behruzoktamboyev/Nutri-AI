from collections import defaultdict, deque
import math
from threading import Lock
import time

from app.core.errors import AppError, ErrorCode


class SlidingWindowRateLimiter:
    """Thread-safe in-memory sliding-window rate limiter for abuse protection."""

    def __init__(self) -> None:
        self._buckets: dict[str, deque[float]] = defaultdict(deque)
        self._lock = Lock()

    def check(self, key: str, *, limit: int, window_seconds: int = 60) -> None:
        """Raise 429 RATE_LIMITED when key exceeds limit within window_seconds."""
        if limit <= 0:
            return
        now = time.monotonic()
        cutoff = now - window_seconds
        with self._lock:
            bucket = self._buckets[key]
            while bucket and bucket[0] <= cutoff:
                bucket.popleft()
            if len(bucket) >= limit:
                retry_after = max(1, math.ceil(bucket[0] + window_seconds - now))
                raise AppError(
                    ErrorCode.RATE_LIMITED,
                    "So'rovlar soni chegaradan oshdi. Birozdan keyin qayta urinib ko'ring.",
                    status_code=429,
                    details={"retry_after_seconds": retry_after, "limit": limit},
                )
            bucket.append(now)

    def reset(self, prefix: str | None = None) -> None:
        """Reset recorded buckets (used in tests)."""
        with self._lock:
            if prefix is None:
                self._buckets.clear()
            else:
                for k in [k for k in self._buckets if k.startswith(prefix)]:
                    del self._buckets[k]


rate_limiter = SlidingWindowRateLimiter()
