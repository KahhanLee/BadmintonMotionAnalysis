"""HTTP API. Run: uv run uvicorn coach.api:app"""

import logging
import time
from functools import lru_cache
from typing import Annotated

import psycopg
from fastapi import Depends, FastAPI, HTTPException, Request, status
from fastapi.responses import JSONResponse
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer

from coach.auth import (
    AuthUnavailableError,
    InvalidTokenError,
    SupabaseVerifier,
    TokenVerifier,
)
from coach.config import INDEX_DIR, Settings
from coach.embeddings import BgeEmbedder
from coach.llm import CoachModelError, GeminiCoach
from coach.models import CoachAnswer, SessionMetrics
from coach.pg_store import PgStore
from coach.rate_limit import RateLimiter
from coach.retrieval import Retriever
from coach.service import CoachService
from coach.store import LocalStore

logger = logging.getLogger("coach")
app = FastAPI(title="ShuttleSense AI coach", version="0.1.0")
_bearer = HTTPBearer(auto_error=False)
_UNAVAILABLE = "Tips unavailable, try again"


@app.exception_handler(FileNotFoundError)  # no index yet: run coach.ingest
@app.exception_handler(psycopg.Error)
@app.exception_handler(AuthUnavailableError)
def service_unavailable(_: Request, error: Exception) -> JSONResponse:
    logger.error("Service unavailable", exc_info=error)
    return JSONResponse({"detail": _UNAVAILABLE}, status.HTTP_503_SERVICE_UNAVAILABLE)


@lru_cache
def get_settings() -> Settings:
    return Settings()


@lru_cache
def get_verifier() -> TokenVerifier:
    url = get_settings().supabase_url
    if not url:
        logger.error("COACH_SUPABASE_URL is not set")
        raise HTTPException(status.HTTP_503_SERVICE_UNAVAILABLE, _UNAVAILABLE)
    return SupabaseVerifier(url)


@lru_cache
def get_limiter() -> RateLimiter:
    return RateLimiter(get_settings().requests_per_minute)


@lru_cache
def get_service() -> CoachService:
    settings = get_settings()
    api_key = settings.gemini_api_key.get_secret_value()
    if not api_key:
        logger.error("COACH_GEMINI_API_KEY is not set")
        raise HTTPException(status.HTTP_503_SERVICE_UNAVAILABLE, _UNAVAILABLE)
    database_url = settings.database_url.get_secret_value()
    store = PgStore(database_url) if database_url else LocalStore.load(INDEX_DIR)
    return CoachService(
        Retriever(store, BgeEmbedder()), GeminiCoach(api_key, settings.gemini_model)
    )


def current_user(
    verifier: Annotated[TokenVerifier, Depends(get_verifier)],
    limiter: Annotated[RateLimiter, Depends(get_limiter)],
    credentials: Annotated[HTTPAuthorizationCredentials | None, Depends(_bearer)],
) -> str:
    if credentials is None:
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "Sign in first")
    try:
        user_id = verifier.user_id(credentials.credentials)
    except InvalidTokenError as error:
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "Sign in again") from error
    if not limiter.allow(user_id):
        raise HTTPException(status.HTTP_429_TOO_MANY_REQUESTS, "Try again in a minute")
    return user_id


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}


# Route dependencies run first, so an unauthenticated call never loads models.
@app.post("/coach/tips", dependencies=[Depends(current_user)])
def coach_tips(
    metrics: SessionMetrics,
    service: Annotated[CoachService, Depends(get_service)],
) -> CoachAnswer:
    started = time.perf_counter()
    try:
        answer = service.advise(metrics)
    except CoachModelError as error:
        logger.exception("Model call failed")
        raise HTTPException(status.HTTP_502_BAD_GATEWAY, _UNAVAILABLE) from error
    logger.info(
        "answered model=%s tips=%d dropped=%d ms=%d",
        answer.model,
        len(answer.tips),
        answer.dropped_tips,
        (time.perf_counter() - started) * 1000,
    )
    return answer
