"""Tests for authentication, PIN login, token refresh, logout, and RBAC."""


def test_patient_and_caretaker_auth_and_rbac(client):
    # 1. Patient signup with PIN
    p_res = client.post(
        "/api/auth/register",
        json={
            "role": "patient",
            "full_name": "Rita Sharma",
            "phone": "9864000001",
            "password": "StrongPassword1!",
            "pin": "4321",
            "age": 72,
            "preferred_language": "as",
            "baseline_profile": "BEGINNER",
        },
    )
    assert p_res.status_code == 201, p_res.text
    p_data = p_res.json()
    assert p_data["user"]["role"] == "patient"
    assert p_data["user"]["patient_link_code"].startswith("SMR-")
    patient_headers = {"Authorization": f"Bearer {p_data['access_token']}"}

    # 2. Elderly simplified PIN login
    pin_login = client.post(
        "/api/auth/login",
        json={"identifier": "9864000001", "pin": "4321"},
    )
    assert pin_login.status_code == 200
    assert pin_login.json()["user"]["full_name"] == "Rita Sharma"

    # 3. Patient MUST NOT access caretaker endpoints (403)
    overview_attempt = client.get("/api/caretakers/overview", headers=patient_headers)
    assert overview_attempt.status_code == 403

    # 4. Caretaker signup and link via patient_link_code
    c_res = client.post(
        "/api/auth/register",
        json={
            "role": "caretaker",
            "full_name": "Ananya Das",
            "email": "ananya@example.org",
            "password": "CaretakerPass1!",
            "organization": "Guwahati Community Care",
            "worker_role": "Family Caregiver",
            "patient_link_code": p_data["user"]["patient_link_code"],
        },
    )
    assert c_res.status_code == 201, c_res.text
    c_data = c_res.json()
    caretaker_headers = {"Authorization": f"Bearer {c_data['access_token']}"}

    # 5. Caretaker can see linked patient
    listed = client.get("/api/patients", headers=caretaker_headers)
    assert listed.status_code == 200
    assert len(listed.json()) == 1
    assert listed.json()[0]["full_name"] == "Rita Sharma"

    # 6. Refresh token rotation & logout revocation
    refresh_res = client.post("/api/auth/refresh", json={"refresh_token": c_data["refresh_token"]})
    assert refresh_res.status_code == 200
    new_refresh = refresh_res.json()["refresh_token"]

    # Old refresh token should now be rejected
    reuse_old = client.post("/api/auth/refresh", json={"refresh_token": c_data["refresh_token"]})
    assert reuse_old.status_code == 401

    logout_res = client.post("/api/auth/logout", json={"refresh_token": new_refresh}, headers=caretaker_headers)
    assert logout_res.status_code == 200
    after_logout = client.post("/api/auth/refresh", json={"refresh_token": new_refresh})
    assert after_logout.status_code == 401
