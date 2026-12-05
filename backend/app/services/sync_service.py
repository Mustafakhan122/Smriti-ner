"""Idempotent offline-first batch synchronization service."""

import logging
import uuid
from datetime import datetime, timezone
from typing import Tuple

from sqlalchemy.orm import Session

from app.database.models import (
    FamilyMember,
    Game,
    GameScore,
    GameSession,
    Medicine,
    MedicineLog,
    Patient,
    SyncRecord,
    Task,
    TaskLog,
)
from app.schemas.sync import SyncItemResult, SyncRecordItem
from app.services.alert_service import evaluate_patient_alerts
from app.services.dda_service import apply_dda_from_recent_sessions

logger = logging.getLogger(__name__)


def _parse_iso(dt_str: str | None, fallback: datetime) -> datetime:
    if not dt_str:
        return fallback
    return datetime.fromisoformat(dt_str.replace("Z", "+00:00"))


def process_sync_record(
    db: Session,
    *,
    patient: Patient,
    device_id: str,
    item: SyncRecordItem,
) -> SyncItemResult:
    """Process one offline record idempotently and return per-record status."""
    existing = (
        db.query(SyncRecord)
        .filter(
            SyncRecord.patient_id == patient.id,
            SyncRecord.client_id == item.client_id,
            SyncRecord.record_type == item.type,
        )
        .first()
    )
    if existing:
        return SyncItemResult(
            client_id=item.client_id,
            type=item.type,
            status="duplicate",
            server_id=existing.client_id,
        )

    now = datetime.now(timezone.utc)
    payload = item.payload

    try:
        server_id = item.client_id
        if item.type == "game_session":
            game_slug = payload["game_slug"]
            game = db.query(Game).filter(Game.slug == game_slug).first()
            if not game:
                raise ValueError(f"Unknown game_slug '{game_slug}'")
            session_id = payload.get("id") or item.client_id
            existing_gs = db.query(GameSession).filter(GameSession.id == session_id).first()
            if existing_gs:
                server_id = existing_gs.id
            else:
                gs = GameSession(
                    id=session_id,
                    patient_id=patient.id,
                    game_id=game.id,
                    difficulty=payload.get("difficulty", "BEGINNER"),
                    duration_seconds=int(payload.get("duration_seconds", 0)),
                    attempts=int(payload.get("attempts", 1)),
                    accuracy=float(payload.get("accuracy", 0.0)),
                    score=float(payload.get("score", 0.0)),
                    max_score=float(payload.get("max_score", 100.0)),
                    completion_status=payload.get("completion_status", "completed"),
                    language_code=payload.get("language_code", "en"),
                    device_id=device_id,
                    started_at=_parse_iso(payload.get("started_at"), item.timestamp),
                    completed_at=_parse_iso(payload.get("completed_at"), item.timestamp),
                    synced_at=now,
                )
                db.add(gs)
                db.flush()
                db.add(
                    GameScore(
                        session_id=gs.id,
                        patient_id=patient.id,
                        game_slug=game_slug,
                        score=gs.score,
                        accuracy=gs.accuracy,
                        attempts=gs.attempts,
                        recorded_at=gs.completed_at or gs.started_at,
                    )
                )
                server_id = gs.id
            patient.last_active_at = now

        elif item.type == "game_score":
            session_id = payload["session_id"]
            gs_exists = db.query(GameSession).filter(GameSession.id == session_id).first()
            if not gs_exists:
                raise ValueError(f"Referenced game_session '{session_id}' not found")
            score_id = payload.get("id") or item.client_id
            if not db.query(GameScore).filter(GameScore.id == score_id).first():
                db.add(
                    GameScore(
                        id=score_id,
                        session_id=session_id,
                        patient_id=patient.id,
                        game_slug=payload["game_slug"],
                        score=float(payload["score"]),
                        accuracy=float(payload["accuracy"]),
                        attempts=int(payload.get("attempts", 1)),
                        recorded_at=item.timestamp,
                    )
                )
            server_id = score_id

        elif item.type == "medicine":
            med_id = payload.get("id") or item.client_id
            med = db.query(Medicine).filter(Medicine.id == med_id, Medicine.patient_id == patient.id).first()
            if med:
                med.name = payload.get("name", med.name)
                med.dosage_text = payload.get("dosage_text", med.dosage_text)
                med.schedule_time = payload.get("schedule_time", med.schedule_time)
                med.frequency = payload.get("frequency", med.frequency)
                med.instructions = payload.get("instructions", med.instructions)
                med.is_active = bool(payload.get("is_active", med.is_active))
            else:
                db.add(
                    Medicine(
                        id=med_id,
                        patient_id=patient.id,
                        name=payload["name"],
                        dosage_text=payload["dosage_text"],
                        schedule_time=payload["schedule_time"],
                        frequency=payload.get("frequency", "daily"),
                        start_date=payload.get("start_date"),
                        end_date=payload.get("end_date"),
                        instructions=payload.get("instructions"),
                        is_active=bool(payload.get("is_active", True)),
                    )
                )
            server_id = med_id

        elif item.type == "medicine_log":
            log_id = payload.get("id") or item.client_id
            if not db.query(MedicineLog).filter(MedicineLog.id == log_id).first():
                db.add(
                    MedicineLog(
                        id=log_id,
                        medicine_id=payload["medicine_id"],
                        patient_id=patient.id,
                        status=payload["status"],
                        scheduled_for=_parse_iso(payload.get("scheduled_for"), item.timestamp),
                        actioned_at=_parse_iso(payload.get("actioned_at"), item.timestamp),
                    )
                )
            server_id = log_id

        elif item.type == "task":
            task_id = payload.get("id") or item.client_id
            task = db.query(Task).filter(Task.id == task_id, Task.patient_id == patient.id).first()
            if task:
                task.title = payload.get("title", task.title)
                task.task_date = payload.get("task_date", task.task_date)
                task.task_time = payload.get("task_time", task.task_time)
                task.repeat_frequency = payload.get("repeat_frequency", task.repeat_frequency)
                task.description = payload.get("description", task.description)
                task.status = payload.get("status", task.status)
            else:
                db.add(
                    Task(
                        id=task_id,
                        patient_id=patient.id,
                        title=payload["title"],
                        task_date=payload["task_date"],
                        task_time=payload["task_time"],
                        repeat_frequency=payload.get("repeat_frequency", "daily"),
                        description=payload.get("description"),
                        status=payload.get("status", "pending"),
                    )
                )
            server_id = task_id

        elif item.type == "task_log":
            tlog_id = payload.get("id") or item.client_id
            if not db.query(TaskLog).filter(TaskLog.id == tlog_id).first():
                db.add(
                    TaskLog(
                        id=tlog_id,
                        task_id=payload["task_id"],
                        patient_id=patient.id,
                        status=payload["status"],
                        logged_at=item.timestamp,
                    )
                )
            server_id = tlog_id

        elif item.type == "family_member":
            fm_id = payload.get("id") or item.client_id
            fm = db.query(FamilyMember).filter(FamilyMember.id == fm_id, FamilyMember.patient_id == patient.id).first()
            if fm:
                fm.name = payload.get("name", fm.name)
                fm.relationship_label = payload.get("relationship_label", fm.relationship_label)
                fm.nickname = payload.get("nickname", fm.nickname)
                fm.pronunciation_hint = payload.get("pronunciation_hint", fm.pronunciation_hint)
                fm.notes = payload.get("notes", fm.notes)
            else:
                db.add(
                    FamilyMember(
                        id=fm_id,
                        patient_id=patient.id,
                        name=payload["name"],
                        relationship_label=payload["relationship_label"],
                        nickname=payload.get("nickname"),
                        pronunciation_hint=payload.get("pronunciation_hint"),
                        notes=payload.get("notes"),
                    )
                )
            server_id = fm_id

        sync_rec = SyncRecord(
            id=str(uuid.uuid4()),
            patient_id=patient.id,
            device_id=device_id,
            client_id=item.client_id,
            record_type=item.type,
            status="synced",
            client_timestamp=item.timestamp,
            synced_at=now,
        )
        db.add(sync_rec)
        patient.last_synced_at = now
        db.commit()

        if item.type == "game_session":
            apply_dda_from_recent_sessions(db, patient, payload["game_slug"])
        evaluate_patient_alerts(db, patient)

        return SyncItemResult(
            client_id=item.client_id,
            type=item.type,
            status="synced",
            server_id=server_id,
        )
    except Exception as exc:
        db.rollback()
        logger.warning(
            "Offline sync record failed",
            extra={"extra_fields": {"client_id": item.client_id, "type": item.type, "error": str(exc)}},
        )
        return SyncItemResult(
            client_id=item.client_id,
            type=item.type,
            status="failed",
            error=str(exc),
        )
