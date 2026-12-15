"""Settings from `coach/.env` or the host's secret store."""

from pathlib import Path

from pydantic import SecretStr
from pydantic_settings import BaseSettings, SettingsConfigDict

ROOT = Path(__file__).resolve().parents[2]
SOURCES_FILE = ROOT / "sources.toml"
RAW_DIR = ROOT / "data" / "raw"
INDEX_DIR = ROOT / "data" / "index"
EVAL_DIR = ROOT / "eval"


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_prefix="COACH_", env_file=ROOT / ".env", extra="ignore"
    )

    supabase_url: str = ""
    """Checks user tokens. The API refuses every request while this is empty."""
    gemini_api_key: SecretStr = SecretStr("")
    gemini_model: str = "gemini-3.6-flash"
    database_url: SecretStr = SecretStr("")
    """Postgres with pgvector. Empty: use the local index in data/index."""
    requests_per_minute: int = 10
