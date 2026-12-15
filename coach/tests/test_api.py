import time
from collections.abc import Iterator
from types import SimpleNamespace
from typing import Any, cast

import jwt
import pytest
from cryptography.hazmat.primitives.asymmetric import ec
from fastapi.testclient import TestClient
from httpx import Response

from coach import api
from coach.auth import AuthUnavailableError, InvalidTokenError, SupabaseVerifier
from coach.llm import CoachModelError, ExtractiveCoach
from coach.models import DraftAnswer
from coach.prompt import CoachPrompt
from coach.rate_limit import RateLimiter
from coach.retrieval import Retriever
from coach.service import CoachService

PROJECT = "https://demo.supabase.co"
KEY = ec.generate_private_key(ec.SECP256R1())
BODY = {"strokes": [{"stroke_type": "smash", "count": 3, "swing_kmh": [40, 41, 39]}]}


def make_token(key: ec.EllipticCurvePrivateKey = KEY, **changes: object) -> str:
    claims: dict[str, Any] = {
        "sub": "user-1",
        "aud": "authenticated",
        "iss": f"{PROJECT}/auth/v1",
        "exp": time.time() + 60,
        **changes,
    }
    return jwt.encode(claims, key, algorithm="ES256")


def make_verifier() -> SupabaseVerifier:
    keys = SimpleNamespace(
        get_signing_key_from_jwt=lambda token: SimpleNamespace(key=KEY.public_key())
    )
    return SupabaseVerifier(PROJECT, cast(jwt.PyJWKClient, keys))


@pytest.fixture
def client(retriever: Retriever) -> Iterator[TestClient]:
    service = CoachService(retriever, ExtractiveCoach())
    limiter = RateLimiter(per_minute=2)
    api.app.dependency_overrides = {
        api.get_verifier: make_verifier,
        api.get_limiter: lambda: limiter,
        api.get_service: lambda: service,
    }
    yield TestClient(api.app)
    api.app.dependency_overrides = {}


def ask(client: TestClient, token: str, body: object = BODY) -> Response:
    headers = {"Authorization": f"Bearer {token}"}
    return client.post("/coach/tips", json=body, headers=headers)


def test_signed_in_player_gets_cited_tips(client: TestClient) -> None:
    response = ask(client, make_token())
    assert response.status_code == 200
    tips = response.json()["tips"]
    assert tips
    assert all(tip["sources"] for tip in tips)


def test_request_without_token_is_refused(client: TestClient) -> None:
    assert client.post("/coach/tips", json=BODY).status_code == 401


@pytest.mark.parametrize(
    "token",
    [
        make_token(exp=time.time() - 60),
        make_token(aud="anon"),
        make_token(iss="https://evil.example/auth/v1"),
        make_token(key=ec.generate_private_key(ec.SECP256R1())),
        "not-a-token",
    ],
    ids=["expired", "audience", "issuer", "signature", "garbage"],
)
def test_bad_tokens_are_refused(client: TestClient, token: str) -> None:
    with pytest.raises(InvalidTokenError):
        make_verifier().user_id(token)
    assert ask(client, token).status_code == 401


def test_too_many_requests_are_refused(client: TestClient) -> None:
    codes = [ask(client, make_token()).status_code for _ in range(3)]
    assert codes == [200, 200, 429]


def test_limit_resets_after_a_minute() -> None:
    limiter = RateLimiter(per_minute=1)
    assert limiter.allow("a", now=0)
    assert not limiter.allow("a", now=59)
    assert limiter.allow("b", now=59)
    assert limiter.allow("a", now=60)


def test_invalid_session_is_refused(client: TestClient) -> None:
    assert ask(client, make_token(), {"strokes": []}).status_code == 422


def test_model_failure_is_reported_without_details(
    client: TestClient, retriever: Retriever
) -> None:
    class Failing(ExtractiveCoach):
        def generate(self, prompt: CoachPrompt) -> DraftAnswer:
            raise CoachModelError("secret detail")

    service = CoachService(retriever, Failing())
    api.app.dependency_overrides[api.get_service] = lambda: service
    response = ask(client, make_token())
    assert response.status_code == 502
    assert "secret" not in response.text


def test_outages_are_not_reported_as_a_bad_token(client: TestClient) -> None:
    def fail(token: str) -> None:
        raise jwt.PyJWKClientConnectionError("offline")

    keys = cast(jwt.PyJWKClient, SimpleNamespace(get_signing_key_from_jwt=fail))
    verifier = SupabaseVerifier(PROJECT, keys)
    with pytest.raises(AuthUnavailableError):
        verifier.user_id(make_token())
    api.app.dependency_overrides[api.get_verifier] = lambda: verifier
    assert ask(client, make_token()).status_code == 503


def test_missing_index_is_a_clean_503(client: TestClient) -> None:
    def no_index() -> CoachService:
        raise FileNotFoundError("data/index")

    api.app.dependency_overrides[api.get_service] = no_index
    response = ask(client, make_token())
    assert response.status_code == 503
    assert "index" not in response.text


def test_unconfigured_service_refuses_instead_of_skipping_auth(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setattr(api, "get_settings", lambda: SimpleNamespace(supabase_url=""))
    api.get_verifier.cache_clear()
    assert ask(TestClient(api.app), make_token()).status_code == 503
