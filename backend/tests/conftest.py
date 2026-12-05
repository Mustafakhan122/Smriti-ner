"""Shared pytest fixtures for the SmritiNER backend test suite."""

import os
import sys
from pathlib import Path

import pytest
from fastapi.testclient import TestClient

BACKEND_DIR = Path(__file__).resolve().parents[1]
if str(BACKEND_DIR) not in sys.path:
    sys.path.insert(0, str(BACKEND_DIR))


@pytest.fixture()
def client(tmp_path: Path):
    db_file = tmp_path / "test_smriti.db"
    upload_dir = tmp_path / "uploads"
    os.environ["APP_ENV"] = "test"
    os.environ["DATABASE_URL"] = f"sqlite:///{db_file.as_posix()}"
    os.environ["UPLOAD_DIR"] = str(upload_dir)
    os.environ["JWT_SECRET_KEY"] = "test-secret-key-for-smriti-ner-32bytes"

    from app.config import get_settings

    get_settings.cache_clear()

    from sqlalchemy import create_engine, event
    from sqlalchemy.orm import sessionmaker

    from app.database import connection
    from app.database.bootstrap import ensure_reference_data
    from app.database.connection import Base, get_db
    from app.main import create_app

    eng = create_engine(
        os.environ["DATABASE_URL"],
        connect_args={"check_same_thread": False},
        future=True,
    )

    @event.listens_for(eng, "connect")
    def _pragma(dbapi_conn, _):
        cur = dbapi_conn.cursor()
        cur.execute("PRAGMA foreign_keys=ON")
        cur.close()

    TestingSession = sessionmaker(bind=eng, autoflush=False, autocommit=False, expire_on_commit=False)
    connection.engine = eng
    connection.SessionLocal = TestingSession
    Base.metadata.create_all(bind=eng)

    db = TestingSession()
    ensure_reference_data(db)
    db.close()

    app = create_app()

    def override_get_db():
        s = TestingSession()
        try:
            yield s
        finally:
            s.close()

    app.dependency_overrides[get_db] = override_get_db

    with TestClient(app) as tc:
        yield tc

    eng.dispose()
