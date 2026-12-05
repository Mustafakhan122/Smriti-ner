"""End-to-end offline synchronization verification script (runs in-process via TestClient)."""

import sys
import uuid
from pathlib import Path

ROOT_DIR = Path(__file__).resolve().parents[1]
BACKEND_DIR = ROOT_DIR / "backend"
if str(BACKEND_DIR) not in sys.path:
    sys.path.insert(0, str(BACKEND_DIR))

from fastapi.testclient import TestClient  # noqa: E402
from app.main import app  # noqa: E402


def main() -> None:
    with TestClient(app) as client:
        phone = f"9864{uuid.uuid4().int % 1000000:06d}"
        reg = client.post(
            "/api/auth/register",
            json={
                "role": "patient",
                "full_name": "Sync Verify Elder",
                "phone": phone,
                "password": "SyncVerifyPass1!",
            },
        )
        reg.raise_for_status()
        token = reg.json()["access_token"]
        headers = {"Authorization": f"Bearer {token}"}

        client_id = str(uuid.uuid4())
        batch = {
            "device_id": "verify-cli-device",
            "records": [
                {
                    "client_id": client_id,
                    "type": "game_session",
                    "timestamp": "2026-12-04T10:00:00Z",
                    "payload": {
                        "game_slug": "memory_match",
                        "difficulty": "BEGINNER",
                        "duration_seconds": 65,
                        "attempts": 5,
                        "accuracy": 88.0,
                        "score": 88.0,
                        "max_score": 100.0,
                        "completion_status": "completed",
                    },
                }
            ],
        }
        first = client.post("/api/sync/batch", headers=headers, json=batch)
        first.raise_for_status()
        second = client.post("/api/sync/batch", headers=headers, json=batch)
        second.raise_for_status()
        print("First sync:", first.json())
        print("Duplicate sync:", second.json())


if __name__ == "__main__":
    main()
