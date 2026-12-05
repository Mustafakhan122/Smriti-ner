# Security & Privacy Controls

1. **Password & PIN Hashing**: Salted `scrypt` (`hashlib.scrypt` with 16-byte random salt and constant-time comparison). Plaintext secrets are never stored or logged.
2. **JWT & Refresh Token Rotation**: Short-lived access JWTs (`sub`, `role`) paired with hashed refresh tokens in `refresh_tokens` revoked on refresh/logout.
3. **Backend RBAC & Ownership Scoping**:
   - `require_role("caretaker")` rejects patient tokens (`403 Forbidden`) even if frontend state is altered.
   - `resolve_authorized_patient` restricts caretakers strictly to patients linked in `caretaker_patient` and restricts patients strictly to themselves.
4. **Private Family Media**: Photos and voice notes are saved outside static web roots (`backend/uploads/patients/<patient_id>/...`), validated for allowed MIME types (`image/jpeg`, `image/png`, `image/webp`; `audio/*`) and size (`<= 5 MB`), and served only via authenticated, ownership-checked endpoints (`/api/family-members/{id}/photo`).
5. **Input Validation & Injection Safety**: Pydantic v2 schemas + SQLAlchemy parameterized queries.
6. **Structured Logging & Audit Trail**: `JsonLogFormatter` redacts password/token keys; `audit_logs` records registrations, logins, logouts, and patient updates.
7. **Rate Limiting & CORS**: Configurable per-IP sliding-window middleware (`RateLimitMiddleware`) and explicit CORS origin allowlist.
