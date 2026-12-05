# REST API Reference

Base URL: `http://localhost:8000` (interactive OpenAPI docs at `/docs`).

## Authentication
- `POST /api/auth/register` — Register `patient` or `caretaker` account; returns JWT access & refresh tokens.
- `POST /api/auth/login` — Authenticate with `identifier` (email/phone) + `password` or elderly 4–6 digit `pin`.
- `POST /api/auth/refresh` — Rotate refresh token and issue fresh token pair.
- `POST /api/auth/logout` — Revoke refresh token(s).
- `GET /api/auth/me` — Current user summary.

## Patients & Caretakers
- `GET /api/patients` — Scoped list (self for patient; assigned patients for caretaker).
- `GET /api/patients/{id}` — Authorized patient summary.
- `PUT /api/patients/{id}` — Update profile, language, or baseline preset.
- `GET /api/caretakers/overview` — Caretaker-only daily activity summary & recent events.
- `POST /api/caretakers/link-patient` — Link patient via `patient_link_code`.
- `GET /api/caretakers/analytics` — Weekly longitudinal usage trends.

## Private Family Memory Dataset
- `GET /api/family-members`
- `POST /api/family-members`
- `PUT /api/family-members/{id}`
- `DELETE /api/family-members/{id}`
- `POST /api/family-members/{id}/photo` & `GET /api/family-members/{id}/photo` (authorized media streaming)
- `POST /api/family-members/{id}/voice` & `GET /api/family-members/{id}/voice`

## Medicine & Task Reminders (Separate Modules)
- `GET /api/medicines`, `POST /api/medicines`, `PUT /api/medicines/{id}`, `DELETE /api/medicines/{id}`
- `POST /api/medicines/{id}/log` — Log `completed`, `missed`, `snoozed`, `pending`
- `GET /api/tasks`, `POST /api/tasks`, `PUT /api/tasks/{id}`, `DELETE /api/tasks/{id}`

## Cognitive Games & DDA
- `GET /api/games`, `GET /api/games/{id}`
- `POST /api/games/sessions`, `POST /api/games/scores`, `GET /api/games/sessions/history`
- `GET /api/dda/config`, `POST /api/dda/evaluate`

## Offline Sync, Alerts & Reports
- `POST /api/sync/batch` — Idempotent multi-record sync returning per-record status (`synced`, `duplicate`, `failed`).
- `GET /api/sync/status`
- `GET /api/alerts`, `POST /api/alerts/evaluate`, `POST /api/alerts/{id}/resolve`
- `GET /api/reports`, `GET /api/reports/export?format=csv|json`
- `GET /api/localization/packs`, `GET /api/localization/packs/{language_code}`
