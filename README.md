# SmritiNER — AI-Based Cognitive Gaming & Memory Assistance Platform for NER Elderly

**Smart India Hackathon 2026 Full-Stack Prototype**

> **Non-Diagnostic Medical Safety Notice:** SmritiNER is a daily routine, family-memory, and cognitive game companion. It **does not diagnose** dementia, Alzheimer's disease, or any medical condition, and **does not claim** that game scores prove clinical decline or improvement. All metrics represent usage, reminder completion, and gameplay activity only. Any concerning pattern should be discussed with a qualified healthcare professional.

## Monorepo Layout
- `backend/`: Python FastAPI REST API, SQLAlchemy ORM, Alembic migrations, JWT + RBAC, offline batch sync, DDA engine, alert engine, Pandas/NumPy longitudinal reporting.
- `dashboard/`: React + TypeScript + Tailwind CSS Caretaker & Community Health Worker (CHW) web portal with Recharts trends, filters, and CSV/JSON export.
- `mobile/`: Flutter offline-first Android application with SQLite persistence, 4 cognitive games, separate medicine & task reminders, private family-memory dataset, deterministic FAQ chatbot, voice support, accessibility controls, and NER starter language packs.
- `scripts/`: Fictional demo dataset generator (`seed_dummy_data.py`) and offline sync verification script (`verify_offline_sync.py`).
- `infra/`: Nginx reverse proxy configuration.
- `docs/`: Complete architecture, API, database, sync, DDA, localization, security, testing, deployment, user guide, and verification checklist.

## Quick Start (Local Development)

### 1. Backend (FastAPI + SQLite)
```bash
cd backend
python -m venv .venv
# Windows: .venv\Scripts\activate  |  Linux/macOS: source .venv/bin/activate
pip install -r requirements.txt
alembic upgrade head
uvicorn app.main:app --reload --port 8000
```

### 2. Seed Fictional Demo Data
```bash
python scripts/seed_dummy_data.py
```
Demo credentials created by the seed script:
- Caretaker: `ananya.care@demo.smritiner.org` / `DemoCaretaker123!`
- Patient (PIN or password): `9864100001` / PIN `1234` (or `DemoPatient123!`)

### 3. Caretaker Dashboard (React + Vite)
```bash
cd dashboard
npm install
npm run dev
```

### 4. Mobile App (Flutter)
```bash
cd mobile
flutter pub get
flutter run
```

### 5. Docker Compose Stack
```bash
docker compose up --build
```
