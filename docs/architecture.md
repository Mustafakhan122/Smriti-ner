# System Architecture

## High-Level Topology

```
Flutter Mobile App (Offline-First)          Caretaker Web Dashboard (React/TS)
  ├── Local SQLite + sync_queue               ├── Overview, Patients, Alerts
  ├── 4 Cognitive Games                       ├── Longitudinal Trends (Recharts)
  ├── Medicine & Task Reminders               └── Raw Reports + CSV/JSON Export
  ├── Private Family Memory Dataset                        │
  └── SyncEngine (UUID + Backoff)                          │
                 │                                         │
                 └───────────────────┬─────────────────────┘
                                     ▼
                          Nginx Reverse Proxy
                                     │
                                     ▼
                         FastAPI REST API (Python)
                           ├── JWT + RBAC Enforcement
                           ├── Idempotent Batch Sync Service
                           ├── Explainable DDA & Safe Bandit Interface
                           ├── Non-Diagnostic Alert Engine
                           └── Pandas/NumPy Report Service
                                     │
                          ┌──────────┴──────────┐
                          ▼                     ▼
               PostgreSQL (Prod) /         Private Media
               SQLite (Local Dev)        Storage (/uploads)
```

## Key Design Boundaries
- **Role Isolation**: Patients access only their own data; caretakers access only patients explicitly linked via `caretaker_patient`.
- **Offline Continuity**: All patient gameplay, reminders, family-memory access, FAQ chatbot, and accessibility settings execute locally against SQLite with zero internet dependency.
- **Medical Safety**: Zero diagnostic models or claims. DDA relies on predefined baseline profiles (`BEGINNER`, `INTERMEDIATE`, `ADVANCED`) and smooth accuracy bands.
