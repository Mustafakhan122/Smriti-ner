# Offline-First Synchronization Architecture

## Flow
1. Patient plays a game, logs a medicine, completes a task, or adds a family member offline.
2. Repository persists the record locally in SQLite (`synced = 0`) and appends an entry to `sync_queue` with a client-generated UUID (`client_id`).
3. `SyncEngine.syncPending()` checks device connectivity and auth token:
   - **Offline**: Records remain safely in `sync_queue`; UI displays an elderly-friendly reassurance message.
   - **Online**: Uploads a batch to `POST /api/sync/batch` with exponential backoff on network errors/timeouts.
4. Backend `sync_service.py` checks `(patient_id, client_id, record_type)` uniqueness in `sync_records`:
   - New record -> persisted in DB, returns `status: "synced"`.
   - Repeated `client_id` -> skipped safely, returns `status: "duplicate"` (no duplicate rows).
   - Malformed item -> isolated error, returns `status: "failed"` while healthy records in the same batch still succeed.
5. Mobile updates only `synced` / `duplicate` items to `synced = 1`; failed items increment `sync_attempts` and remain queued for future retry.
