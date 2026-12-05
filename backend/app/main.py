"""FastAPI application entrypoint for SmritiNER."""

from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.api import alerts, auth, caretakers, dda, family, games, localization, patients, reminders, reports, sync
from app.config import get_settings
from app.database.bootstrap import ensure_reference_data
from app.database.connection import Base, SessionLocal, engine
from app.middleware.rate_limit import RateLimitMiddleware
from app.middleware.request_logging import RequestLoggingMiddleware
from app.utils.logging_config import configure_logging


@asynccontextmanager
async def lifespan(_app: FastAPI):
    settings = get_settings()
    configure_logging(settings.log_level)
    Base.metadata.create_all(bind=engine)
    db = SessionLocal()
    try:
        ensure_reference_data(db)
    finally:
        db.close()
    yield


def create_app() -> FastAPI:
    settings = get_settings()
    app = FastAPI(
        title="SmritiNER API",
        version="1.0.0",
        description=(
            "Offline-first cognitive gaming, family-memory, and reminder companion API "
            "for elderly users in North East India. Non-diagnostic system."
        ),
        lifespan=lifespan,
    )

    app.add_middleware(
        CORSMiddleware,
        allow_origins=settings.cors_origin_list,
        allow_credentials=True,
        allow_methods=["*"],
        allow_headers=["*"],
    )
    app.add_middleware(RateLimitMiddleware)
    app.add_middleware(RequestLoggingMiddleware)

    app.include_router(auth.router)
    app.include_router(patients.router)
    app.include_router(caretakers.router)
    app.include_router(family.router)
    app.include_router(reminders.router)
    app.include_router(games.router)
    app.include_router(sync.router)
    app.include_router(alerts.router)
    app.include_router(reports.router)
    app.include_router(dda.router)
    app.include_router(localization.router)

    @app.get("/health")
    def health_check():
        return {"status": "ok", "service": settings.app_name, "non_diagnostic": True}

    return app


app = create_app()
