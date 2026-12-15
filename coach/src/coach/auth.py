"""Verify the Supabase access token sent by the app."""

from typing import Protocol

import jwt

_ALGORITHMS = ["ES256", "RS256"]


class InvalidTokenError(Exception):
    """The caller isn't signed in."""


class AuthUnavailableError(Exception):
    """Supabase's public keys couldn't be fetched, so nobody can be checked."""


class TokenVerifier(Protocol):
    def user_id(self, token: str) -> str: ...


class SupabaseVerifier:
    """Checks signature, issuer, audience and expiry against the project's
    public keys, so this service holds no Supabase secret."""

    def __init__(self, supabase_url: str, keys: jwt.PyJWKClient | None = None) -> None:
        self._issuer = f"{supabase_url.rstrip('/')}/auth/v1"
        self._keys = keys or jwt.PyJWKClient(f"{self._issuer}/.well-known/jwks.json")

    def user_id(self, token: str) -> str:
        try:
            claims = jwt.decode(
                token,
                self._keys.get_signing_key_from_jwt(token).key,
                algorithms=_ALGORITHMS,
                audience="authenticated",
                issuer=self._issuer,
                options={"require": ["exp", "sub"]},
            )
        except jwt.PyJWKClientConnectionError as error:
            raise AuthUnavailableError from error
        except jwt.PyJWTError as error:
            raise InvalidTokenError from error
        return str(claims["sub"])
