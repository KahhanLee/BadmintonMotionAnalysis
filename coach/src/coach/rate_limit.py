"""Limit how often each user may ask, because every answer costs a model call."""

import time
from threading import Lock

_WINDOW_SECONDS = 60


class RateLimiter:
    """Counts each user's calls in the last minute. Kept in memory, so it
    works for one server process only."""

    def __init__(self, per_minute: int) -> None:
        self._per_minute = per_minute
        self._calls: list[tuple[float, str]] = []  # (time, user), oldest first
        self._lock = Lock()

    def allow(self, user_id: str, now: float | None = None) -> bool:
        now = time.monotonic() if now is None else now
        with self._lock:
            self._calls = [c for c in self._calls if now - c[0] < _WINDOW_SECONDS]
            used = sum(user == user_id for _, user in self._calls)
            if used >= self._per_minute:
                return False
            self._calls.append((now, user_id))
            return True
