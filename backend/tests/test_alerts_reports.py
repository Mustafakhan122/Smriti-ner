"""Tests for caretaker overview, alerts, filtered reports, and CSV/JSON export."""


def test_caretaker_alerts_reports_and_exports(client):
    p = client.post(
        "/api/auth/register",
        json={
            "role": "patient",
            "full_name": "Dipak Nath",
            "phone": "9864000050",
            "password": "Password123!",
        },
    ).json()
    c = client.post(
        "/api/auth/register",
        json={
            "role": "caretaker",
            "full_name": "CHW Sunita",
            "email": "sunita@chw.org",
            "password": "Password123!",
            "patient_link_code": p["user"]["patient_link_code"],
        },
    ).json()
    h_p = {"Authorization": f"Bearer {p['access_token']}"}
    h_c = {"Authorization": f"Bearer {c['access_token']}"}

    # Add missed medicine + game session
    med = client.post(
        "/api/medicines",
        headers=h_p,
        json={"name": "Night Tablet", "dosage_text": "1 tab", "schedule_time": "20:00"},
    ).json()
    client.post(f"/api/medicines/{med['id']}/log", headers=h_p, json={"status": "missed"})

    client.post(
        "/api/games/sessions",
        headers=h_p,
        json={
            "game_slug": "auditory_recall",
            "difficulty": "BEGINNER",
            "duration_seconds": 90,
            "attempts": 3,
            "accuracy": 75.0,
            "score": 75.0,
            "max_score": 100.0,
            "completion_status": "completed",
        },
    )

    # Evaluate and list alerts (non-diagnostic wording)
    client.post("/api/alerts/evaluate", headers=h_c)
    alerts = client.get("/api/alerts", headers=h_c).json()
    assert len(alerts) >= 1
    assert any(a["alert_type"] == "reminder" for a in alerts)
    for a in alerts:
        assert "dementia has worsened" not in a["message"].lower()

    # Resolve first alert
    res_alert = client.post(f"/api/alerts/{alerts[0]['id']}/resolve", headers=h_c)
    assert res_alert.status_code == 200

    # Caretaker overview & analytics
    overview = client.get("/api/caretakers/overview", headers=h_c).json()
    assert overview["total_patients"] == 1
    assert overview["games_played_today"] == 1
    assert overview["missed_reminders_today"] == 1

    trends = client.get("/api/caretakers/analytics?weeks=4", headers=h_c).json()
    assert len(trends["trends"]) == 4

    # Filtered raw reports & CSV/JSON exports
    reports = client.get("/api/reports?game_slug=auditory_recall", headers=h_c).json()
    assert len(reports) == 1
    assert reports[0]["game_slug"] == "auditory_recall"

    csv_resp = client.get("/api/reports/export?format=csv", headers=h_c)
    assert csv_resp.status_code == 200
    assert "auditory_recall" in csv_resp.text

    json_resp = client.get("/api/reports/export?format=json", headers=h_c)
    assert json_resp.status_code == 200
    assert json_resp.json()["count"] == 1
