"""Tests for the 4 core games and explainable DDA engine."""


def test_four_games_and_gradual_dda(client):
    p = client.post(
        "/api/auth/register",
        json={
            "role": "patient",
            "full_name": "Bhaben Bora",
            "phone": "9864000030",
            "password": "Password123!",
            "baseline_profile": "BEGINNER",
        },
    ).json()
    headers = {"Authorization": f"Bearer {p['access_token']}"}

    games = client.get("/api/games").json()
    slugs = {g["slug"] for g in games}
    assert slugs == {"word_puzzle", "family_guess", "memory_match", "auditory_recall"}

    # Initial DDA config should match BEGINNER
    cfg = client.get("/api/dda/config?game_slug=memory_match", headers=headers).json()
    assert cfg["current_difficulty"] == "BEGINNER"
    assert cfg["grid_rows"] == 2 and cfg["grid_cols"] == 2

    # Record 2 high-accuracy sessions -> should step gradually from BEGINNER to INTERMEDIATE
    for _ in range(2):
        res = client.post(
            "/api/games/sessions",
            headers=headers,
            json={
                "game_slug": "memory_match",
                "difficulty": "BEGINNER",
                "duration_seconds": 40,
                "attempts": 4,
                "accuracy": 95.0,
                "score": 95.0,
                "max_score": 100.0,
                "completion_status": "completed",
            },
        )
        assert res.status_code == 201

    cfg_after = client.get("/api/dda/config?game_slug=memory_match", headers=headers).json()
    assert cfg_after["current_difficulty"] == "INTERMEDIATE"
    assert cfg_after["grid_rows"] == 3 and cfg_after["grid_cols"] == 4

    # Evaluate low accuracy -> gently steps down to BEGINNER
    eval_res = client.post(
        "/api/dda/evaluate",
        headers=headers,
        json={
            "game_slug": "memory_match",
            "recent_accuracy": 35.0,
            "recent_score": 35.0,
            "session_duration": 55,
            "number_of_recent_sessions": 3,
        },
    )
    assert eval_res.status_code == 200
    assert eval_res.json()["recommended_difficulty"] == "BEGINNER"
    assert "not diagnose" in eval_res.json()["disclaimer"].lower()
