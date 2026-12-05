"""Application settings loaded from environment variables."""

from functools import lru_cache
from pathlib import Path
from typing import List

from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """Central configuration for the SmritiNER backend."""

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    app_env: str = "development"
    app_name: str = "SmritiNER"
    log_level: str = "INFO"

    database_url: str = "sqlite:///./smriti_ner.db"

    jwt_secret_key: str = "dev-only-insecure-secret-change-in-production-32chars"
    jwt_algorithm: str = "HS256"
    access_token_expire_minutes: int = 60
    refresh_token_expire_days: int = 14

    cors_origins: str = "http://localhost:5173,http://localhost:3000,http://localhost:8080"
    rate_limit_requests_per_minute: int = 120

    upload_dir: str = "./uploads"
    max_upload_bytes: int = 5 * 1024 * 1024  # 5 MB

    redis_url: str = "redis://localhost:6379/0"
    fcm_enabled: bool = False
    fcm_project_id: str = ""

    alert_inactivity_days: int = 3
    alert_sync_stale_hours: int = 48

    @property
    def cors_origin_list(self) -> List[str]:
        return [origin.strip() for origin in self.cors_origins.split(",") if origin.strip()]

    @property
    def upload_path(self) -> Path:
        path = Path(self.upload_dir)
        path.mkdir(parents=True, exist_ok=True)
        return path


@lru_cache
def get_settings() -> Settings:
    """Return cached application settings instance."""
    return Settings()
