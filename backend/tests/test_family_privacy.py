"""Tests for private family-memory dataset, photo authorization, and upload validation."""


def test_family_member_crud_privacy_and_photo_upload(client):
    p1 = client.post(
        "/api/auth/register",
        json={
            "role": "patient",
            "full_name": "Arun Gogoi",
            "phone": "9864000010",
            "password": "Password123!",
        },
    ).json()
    p2 = client.post(
        "/api/auth/register",
        json={
            "role": "patient",
            "full_name": "Bina Devi",
            "phone": "9864000011",
            "password": "Password123!",
        },
    ).json()
    c_unassigned = client.post(
        "/api/auth/register",
        json={
            "role": "caretaker",
            "full_name": "Unassigned Worker",
            "email": "unassigned@example.org",
            "password": "Password123!",
        },
    ).json()

    h_p1 = {"Authorization": f"Bearer {p1['access_token']}"}
    h_p2 = {"Authorization": f"Bearer {p2['access_token']}"}
    h_c = {"Authorization": f"Bearer {c_unassigned['access_token']}"}

    created = client.post(
        "/api/family-members",
        headers=h_p1,
        json={"name": "Rina", "relationship_label": "Daughter", "nickname": "Mina"},
    )
    assert created.status_code == 201
    fm_id = created.json()["id"]

    # Reject non-image upload
    bad_upload = client.post(
        f"/api/family-members/{fm_id}/photo",
        headers=h_p1,
        files={"file": ("malware.txt", b"not-an-image", "text/plain")},
    )
    assert bad_upload.status_code == 400

    # Valid PNG upload
    png_bytes = b"\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR\x00\x00\x00\x01\x00\x00\x00\x01\x08\x02\x00\x00\x00\x90wS\xde"
    good_upload = client.post(
        f"/api/family-members/{fm_id}/photo",
        headers=h_p1,
        files={"file": ("rina.png", png_bytes, "image/png")},
    )
    assert good_upload.status_code == 200
    assert good_upload.json()["photo_url"] == f"/api/family-members/{fm_id}/photo"

    # Authorized patient can fetch photo
    assert client.get(f"/api/family-members/{fm_id}/photo", headers=h_p1).status_code == 200
    # Unauthenticated request MUST fail
    assert client.get(f"/api/family-members/{fm_id}/photo").status_code == 401
    # Another patient MUST fail (403)
    assert client.get(f"/api/family-members/{fm_id}/photo", headers=h_p2).status_code == 403
    # Unassigned caretaker MUST fail (403)
    assert client.get(f"/api/family-members/{fm_id}/photo", headers=h_c).status_code == 403
