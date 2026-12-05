# Database Architecture

## Backend Schema (`backend/app/database/models.py`)
Supports **PostgreSQL** in production and **SQLite** in local development/testing via SQLAlchemy 2.x and Alembic (`backend/alembic/versions/0001_initial_schema.py`).

Core tables:
- Identity & RBAC: `roles`, `users`, `refresh_tokens`, `patients`, `caretakers`, `caretaker_patient`, `audit_logs`
- Family Memory: `family_members` (stores relative private media paths, never public URLs)
- Reminders: `medicines`, `medicine_logs`, `tasks`, `task_logs`
- Games & DDA: `games`, `game_sessions`, `game_scores`, `baseline_profiles`, `dda_configs`
- Monitoring & Sync: `alerts`, `notifications`, `sync_records`

## Mobile Local SQLite Schema (`mobile/lib/core/database/local_database.dart`)
Tables: `users`, `patients`, `caretakers`, `family_members`, `medicines`, `tasks`, `games`, `game_sessions`, `game_scores`, `baseline_profiles`, `dda_configurations`, `notifications`, `sync_queue`, `app_settings`, `language_preferences`.

All offline-created rows use client-generated UUIDv4 primary keys and include `created_at`, `updated_at`, `synced`, `sync_attempts`, and `last_sync_attempt`.
