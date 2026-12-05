"""Tests for offline batch synchronization and idempotency."""


def test_batch_sync_idempotency_and_partial_failures(client):
    p = client.post(
        "/api/auth/register",
        json={
            "role": "patient",
            "full_name": "Lakshmi Barua",
            "phone": "9864000040",
            "password": "Password123!",
        },
    ).json()
    headers = {"Authorization": f"Bearer {p['access_token']}"}

    payload = {
        "device_id": "android-device-01",
        "records": [
            {
                "client_id": "11111111-1111-1111-1111-111111111111",
                "type": "game_session",
                "timestamp": "2026-12-04T09:00:00Z",
                "payload": {
                    "game_slug": "word_puzzle",
                    "difficulty": "BEGINNER",
                    "duration_seconds": 120,
                    "attempts": 5,
                    "accuracy": 80.0,
                    "score": 80.0,
                    "max_score": 100.0,
                    "completion_status": "completed",
                },
            },
            {
                "client_id": "22222222-2222-2222-2222-222222222222",
                "type": "task",
                "timestamp": "2026-12-04T09:05:00Z",
                "payload": {
                    "title": "Drink Water",
                    "task_date": "2026-12-04",
                    "task_time": "10:00",
                    "repeat_frequency": "daily",
                    "status": "completed",
                },
            },
            {
                "client_id": "33333333-3333-3333-3333-333333333333",
                "type": "game_session",
                "timestamp": "2026-12-04T09:10:00Z",
                "payload": {"game_slug": "nonexistent_game"},
            },
        ],
    }

    first_sync = client.post("/api/sync/batch", headers=headers, json=payload)
    assert first_sync.status_code == 200
    body1 = first_sync.json()
    assert body1["succeeded"] == 2
    assert body1["failed"] == 1
    assert body1["duplicates"] == 0

    # Re-sending the same valid records must mark them as duplicate without duplicating DB rows
    retry_sync = client.post(
        "/api/sync/batch",
        headers=headers,
        json={
            "device_id": "android-device-01",
            "records": payload["records"][:2],
        },
    )
    assert retry_sync.status_code == 200
    body2 = retry_sync.json()
    assert body2["duplicates"] == 2
    assert body2["succeeded"] == 0

    history = client.get("/api/games/sessions/history", headers=headers).json()
    assert len(history) == 1
