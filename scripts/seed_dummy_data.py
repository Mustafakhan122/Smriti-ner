"""Local fictional dummy-data generator for SmritiNER (6 patients, 2 caretakers, 4 weeks of history)."""

import random
import sys
import uuid
from datetime import datetime, timedelta, timezone
from pathlib import Path

ROOT_DIR = Path(__file__).resolve().parents[1]
BACKEND_DIR = ROOT_DIR / "backend"
if str(BACKEND_DIR) not in sys.path:
    sys.path.insert(0, str(BACKEND_DIR))

from app.database.bootstrap import ensure_reference_data  # noqa: E402
from app.database.connection import Base, SessionLocal, engine  # noqa: E402
from app.database.models import (  # noqa: E402
    BaselineProfile,
    Caretaker,
    CaretakerPatient,
    FamilyMember,
    Game,
    GameScore,
    GameSession,
    Medicine,
    MedicineLog,
    Patient,
    Role,
    SyncRecord,
    Task,
    User,
)
from app.services.alert_service import evaluate_patient_alerts  # noqa: E402
from app.services.dda_service import apply_dda_from_recent_sessions  # noqa: E402
from app.utils.security import hash_secret  # noqa: E402

FICTIONAL_PATIENTS = [
    ("Rita Sharma", "9864100001", 72, "as", "BEGINNER"),
    ("Arun Das", "9864100002", 68, "bn", "INTERMEDIATE"),
    ("Maya Devi", "9864100003", 75, "mni", "BEGINNER"),
    ("Rajen Bora", "9864100004", 71, "as", "INTERMEDIATE"),
    ("Lakshmi Kalita", "9864100005", 66, "en", "ADVANCED"),
    ("Hira Barua", "9864100006", 79, "as", "BEGINNER"),
]


def seed_all() -> None:
    Base.metadata.create_all(bind=engine)
    db = SessionLocal()
    try:
        ensure_reference_data(db)
        patient_role = db.query(Role).filter(Role.name == "patient").first()
        caretaker_role = db.query(Role).filter(Role.name == "caretaker").first()
        games = db.query(Game).all()
        now = datetime.now(timezone.utc)

        # Create 2 fictional caretakers
        caretakers = []
        for name, email, org, role_title in [
            ("Ananya Goswami", "ananya.care@demo.smritiner.org", "Guwahati Community Care (Demo)", "Family Caregiver"),
            ("Bimala Devi", "bimala.chw@demo.smritiner.org", "Imphal PHC Outreach (Demo)", "ASHA / CHW"),
        ]:
            existing = db.query(User).filter(User.email == email).first()
            if existing and existing.caretaker_profile:
                caretakers.append(existing.caretaker_profile)
                continue
            u = User(
                role_id=caretaker_role.id,
                full_name=name,
                email=email,
                password_hash=hash_secret("DemoCaretaker123!"),
                preferred_language="en",
            )
            db.add(u)
            db.flush()
            ct = Caretaker(user_id=u.id, organization=org, worker_role=role_title)
            db.add(ct)
            db.flush()
            caretakers.append(ct)

        rng = random.Random(2026)

        for idx, (full_name, phone, age, lang, bp_name) in enumerate(FICTIONAL_PATIENTS):
            existing_u = db.query(User).filter(User.phone == phone).first()
            if existing_u:
                continue

            u = User(
                role_id=patient_role.id,
                full_name=full_name,
                phone=phone,
                password_hash=hash_secret("DemoPatient123!"),
                pin_hash=hash_secret("1234"),
                preferred_language=lang,
            )
            db.add(u)
            db.flush()

            bp = db.query(BaselineProfile).filter(BaselineProfile.name == bp_name).first()
            patient = Patient(
                user_id=u.id,
                age=age,
                preferred_language=lang,
                link_code=f"SMR-DEMO{idx + 1}",
                baseline_profile_id=bp.id if bp else None,
                last_active_at=now - timedelta(days=4 if idx == 5 else 0),
                last_synced_at=now - timedelta(hours=72 if idx == 5 else 1),
            )
            db.add(patient)
            db.flush()

            # Assign to caretaker(s)
            assigned_ct = caretakers[0] if idx < 4 else caretakers[1]
            db.add(CaretakerPatient(caretaker_id=assigned_ct.id, patient_id=patient.id, relationship_note="Demo link"))

            # Verified family members
            for fm_name, rel, nick in [
                ("Rina", "Daughter", "Mina"),
                ("Arun", "Son", "Babu"),
                ("Maya", "Granddaughter", "Titu"),
            ]:
                db.add(
                    FamilyMember(
                        patient_id=patient.id,
                        name=f"{fm_name} ({full_name.split()[0]}'s family)",
                        relationship_label=rel,
                        nickname=nick,
                        is_verified=True,
                    )
                )

            # Medicines (separate from tasks)
            for m_name, dose, time_str in [
                ("Morning Vitamin", "1 tablet after breakfast", "08:00"),
                ("Afternoon Supplement", "1 tablet after lunch", "13:00"),
                ("Night Tablet", "1 tablet before sleep", "20:00"),
            ]:
                med = Medicine(
                    patient_id=patient.id,
                    name=m_name,
                    dosage_text=dose,
                    schedule_time=time_str,
                    frequency="daily",
                )
                db.add(med)
                db.flush()
                status = "missed" if (idx % 2 == 1 and m_name == "Night Tablet") else "completed"
                db.add(
                    MedicineLog(
                        medicine_id=med.id,
                        patient_id=patient.id,
                        status=status,
                        scheduled_for=now - timedelta(hours=2),
                        actioned_at=now - timedelta(hours=1),
                    )
                )

            # Daily tasks
            for t_title, t_time, t_status in [
                ("Morning Walk", "07:00", "completed"),
                ("Drink Water", "10:30", "completed"),
                ("Call Family", "17:00", "missed" if idx == 4 else "pending"),
            ]:
                db.add(
                    Task(
                        patient_id=patient.id,
                        title=t_title,
                        task_date=now.strftime("%Y-%m-%d"),
                        task_time=t_time,
                        status=t_status,
                    )
                )

            # 4 weeks of historical game sessions across all 4 games
            if idx != 5:  # Leave 6th patient inactive for engagement alert demo
                for day_offset in range(0, 28, 2):
                    g = games[(day_offset + idx) % len(games)]
                    started = now - timedelta(days=day_offset, hours=rng.randint(1, 8))
                    acc = round(rng.uniform(62.0, 96.0), 1)
                    gs = GameSession(
                        id=str(uuid.uuid4()),
                        patient_id=patient.id,
                        game_id=g.id,
                        difficulty=bp_name,
                        duration_seconds=rng.randint(45, 210),
                        attempts=rng.randint(3, 10),
                        accuracy=acc,
                        score=acc,
                        max_score=100.0,
                        completion_status="completed",
                        language_code=lang,
                        device_id=f"demo-android-{idx + 1}",
                        started_at=started,
                        completed_at=started + timedelta(minutes=2),
                        synced_at=started + timedelta(minutes=3),
                    )
                    db.add(gs)
                    db.flush()
                    db.add(
                        GameScore(
                            session_id=gs.id,
                            patient_id=patient.id,
                            game_slug=g.slug,
                            score=gs.score,
                            accuracy=gs.accuracy,
                            attempts=gs.attempts,
                            recorded_at=gs.completed_at,
                        )
                    )
                    db.add(
                        SyncRecord(
                            patient_id=patient.id,
                            device_id=f"demo-android-{idx + 1}",
                            client_id=gs.id,
                            record_type="game_session",
                            status="synced",
                            client_timestamp=started,
                            synced_at=started + timedelta(minutes=3),
                        )
                    )

                for g in games:
                    apply_dda_from_recent_sessions(db, patient, g.slug)

            evaluate_patient_alerts(db, patient)

        db.commit()
        print("Seeded fictional demo dataset successfully.")
        print("Demo Caretaker Login: ananya.care@demo.smritiner.org / DemoCaretaker123!")
        print("Demo Patient Login (PIN): 9864100001 / PIN 1234 (or password DemoPatient123!)")
    finally:
        db.close()


if __name__ == "__main__":
    seed_all()
