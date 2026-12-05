"""Tests for separate Medicine Reminders and Task Reminders modules."""


def test_medicine_and_task_reminders_crud(client):
    p = client.post(
        "/api/auth/register",
        json={
            "role": "patient",
            "full_name": "Maya Kalita",
            "phone": "9864000020",
            "password": "Password123!",
        },
    ).json()
    headers = {"Authorization": f"Bearer {p['access_token']}"}

    # Medicine reminder CRUD
    med = client.post(
        "/api/medicines",
        headers=headers,
        json={
            "name": "Morning Vitamin",
            "dosage_text": "1 tablet after breakfast",
            "schedule_time": "08:00",
            "frequency": "daily",
        },
    )
    assert med.status_code == 201
    med_id = med.json()["id"]

    logged = client.post(
        f"/api/medicines/{med_id}/log",
        headers=headers,
        json={"status": "completed"},
    )
    assert logged.status_code == 200
    assert logged.json()["today_status"] == "completed"

    # Task reminder CRUD (completely separate from medicines)
    task = client.post(
        "/api/tasks",
        headers=headers,
        json={
            "title": "Morning Walk",
            "task_date": "2026-12-04",
            "task_time": "07:00",
            "repeat_frequency": "daily",
        },
    )
    assert task.status_code == 201
    task_id = task.json()["id"]

    updated_task = client.put(
        f"/api/tasks/{task_id}",
        headers=headers,
        json={"status": "completed"},
    )
    assert updated_task.status_code == 200
    assert updated_task.json()["status"] == "completed"

    meds_list = client.get("/api/medicines", headers=headers).json()
    tasks_list = client.get("/api/tasks", headers=headers).json()
    assert len(meds_list) == 1
    assert len(tasks_list) == 1
    assert meds_list[0]["name"] == "Morning Vitamin"
    assert tasks_list[0]["title"] == "Morning Walk"
