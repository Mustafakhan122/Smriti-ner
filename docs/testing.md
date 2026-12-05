# Testing Guide

## Backend Tests (Pytest)
```bash
cd backend
pytest -v
```
Covers:
- `tests/test_auth_rbac.py`: Patient/caretaker signup, elderly PIN login, refresh rotation, logout revocation, RBAC 403 checks.
- `tests/test_family_privacy.py`: Family CRUD, MIME validation, private photo authorization (401/403 vs 200).
- `tests/test_medicines_tasks.py`: Separate medicine & task reminder lifecycles.
- `tests/test_games_dda.py`: 4 core games catalog, session scoring, gradual DDA adaptation.
- `tests/test_sync_idempotency.py`: Offline batch sync, duplicate prevention, partial failure isolation.
- `tests/test_alerts_reports.py`: Non-diagnostic alerts, overview metrics, filtered reports, CSV/JSON export, weekly trends.

## Caretaker Dashboard Tests (Vitest + Testing Library)
```bash
cd dashboard
npm test
```
Covers CSV export, Overview rendering + disclaimer, Patients listing, and Reports filtering.

## Mobile Tests (Flutter Test + sqflite_common_ffi)
```bash
cd mobile
flutter test
```
Covers DDA logic, FAQ chatbot & medical refusal, NER localization switching, offline SQLite persistence, SyncEngine partial failures, accessibility controls, and GamesHub widget rendering.
