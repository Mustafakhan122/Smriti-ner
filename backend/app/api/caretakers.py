"""Caretaker-only endpoints for overview metrics, patient linking, and longitudinal trends."""

from datetime import datetime, timezone

from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.orm import Session

from app.api.deps import get_authorized_patient_or_403, require_role
from app.database.connection import get_db
from app.database.models import (
    CaretakerPatient,
    Game,
    GameSession,
    MedicineLog,
    Patient,
    Task,
    User,
)
from app.repositories.patient_repo import list_assigned_patients
from app.repositories.user_repo import get_caretaker_for_user, record_audit_log
from app.schemas.patient import LinkPatientRequest
from app.schemas.report import CaretakerOverviewResponse, LongitudinalAnalyticsResponse
from app.services.report_service import NON_DIAGNOSTIC_DISCLAIMER, compute_longitudinal_analytics

router = APIRouter(prefix="/api/caretakers", tags=["caretakers"])


@router.get("/overview", response_model=CaretakerOverviewResponse)
def get_overview(
    current_user: User = Depends(require_role("caretaker")),
    db: Session = Depends(get_db),
):
    caretaker = get_caretaker_for_user(db, current_user)
    if not caretaker:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Caretaker profile not found.")

    patients = list_assigned_patients(db, caretaker)
    patient_ids = [p.id for p in patients]
    now = datetime.now(timezone.utc)
    day_start = now.replace(hour=0, minute=0, second=0, microsecond=0)

    if not patient_ids:
        return CaretakerOverviewResponse(
            total_patients=0,
            active_today=0,
            inactive_today=0,
            games_played_today=0,
            reminders_completed_today=0,
            tasks_completed_today=0,
            missed_reminders_today=0,
            average_session_duration_sec=0.0,
            recent_activity=[],
            disclaimer=NON_DIAGNOSTIC_DISCLAIMER,
        )

    sessions_today = (
        db.query(GameSession)
        .filter(GameSession.patient_id.in_(patient_ids), GameSession.started_at >= day_start)
        .all()
    )
    active_patient_ids = {s.patient_id for s in sessions_today}
    for p in patients:
        if p.last_active_at:
            la = p.last_active_at if p.last_active_at.tzinfo else p.last_active_at.replace(tzinfo=timezone.utc)
            if la >= day_start:
                active_patient_ids.add(p.id)

    med_logs_today = (
        db.query(MedicineLog)
        .filter(MedicineLog.patient_id.in_(patient_ids), MedicineLog.scheduled_for >= day_start)
        .all()
    )
    reminders_completed = sum(1 for m in med_logs_today if m.status == "completed")
    missed_reminders = sum(1 for m in med_logs_today if m.status == "missed")

    tasks_completed = (
        db.query(Task)
        .filter(Task.patient_id.in_(patient_ids), Task.status == "completed")
        .count()
    )

    all_recent_sessions = (
        db.query(GameSession)
        .filter(GameSession.patient_id.in_(patient_ids))
        .order_by(GameSession.started_at.desc())
        .limit(10)
        .all()
    )
    games_map = {g.id: g.name for g in db.query(Game).all()}
    patients_map = {p.id: (p.user.full_name if p.user else "Patient") for p in patients}

    avg_dur = (
        round(sum(s.duration_seconds for s in sessions_today) / len(sessions_today), 1)
        if sessions_today
        else 0.0
    )

    recent_activity = []
    for s in all_recent_sessions[:6]:
        recent_activity.append(
            {
                "type": "game_session",
                "patient_id": s.patient_id,
                "patient_name": patients_map.get(s.patient_id, "Patient"),
                "message": f"{patients_map.get(s.patient_id, 'Patient')} completed {games_map.get(s.game_id, 'Game')}",
                "timestamp": s.started_at.isoformat(),
            }
        )
    for m in [ml for ml in med_logs_today if ml.status == "missed"][:4]:
        recent_activity.append(
            {
                "type": "missed_reminder",
                "patient_id": m.patient_id,
                "patient_name": patients_map.get(m.patient_id, "Patient"),
                "message": f"{patients_map.get(m.patient_id, 'Patient')} missed medicine reminder",
                "timestamp": m.scheduled_for.isoformat(),
            }
        )

    recent_activity.sort(key=lambda item: item["timestamp"], reverse=True)

    return CaretakerOverviewResponse(
        total_patients=len(patients),
        active_today=len(active_patient_ids),
        inactive_today=max(0, len(patients) - len(active_patient_ids)),
        games_played_today=len(sessions_today),
        reminders_completed_today=reminders_completed,
        tasks_completed_today=tasks_completed,
        missed_reminders_today=missed_reminders,
        average_session_duration_sec=avg_dur,
        recent_activity=recent_activity[:8],
        disclaimer=NON_DIAGNOSTIC_DISCLAIMER,
    )


@router.post("/link-patient")
def link_patient(
    payload: LinkPatientRequest,
    current_user: User = Depends(require_role("caretaker")),
    db: Session = Depends(get_db),
):
    """Assign an existing patient to the authenticated caretaker via patient's link code."""
    caretaker = get_caretaker_for_user(db, current_user)
    if not caretaker:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Caretaker profile not found.")

    patient = (
        db.query(Patient).filter(Patient.link_code == payload.patient_link_code.strip().upper()).first()
    )
    if not patient:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Invalid patient link code.")

    existing = (
        db.query(CaretakerPatient)
        .filter(CaretakerPatient.caretaker_id == caretaker.id, CaretakerPatient.patient_id == patient.id)
        .first()
    )
    if not existing:
        db.add(
            CaretakerPatient(
                caretaker_id=caretaker.id,
                patient_id=patient.id,
                relationship_note=payload.relationship_note,
            )
        )
        db.commit()
        record_audit_log(
            db,
            actor_user_id=current_user.id,
            actor_role="caretaker",
            action="patient_linked",
            resource_type="patient",
            resource_id=patient.id,
        )

    return {"message": "Patient linked successfully.", "patient_id": patient.id}


@router.get("/analytics", response_model=LongitudinalAnalyticsResponse)
def get_longitudinal_analytics(
    patient_id: str | None = Query(default=None),
    weeks: int = Query(default=4, ge=1, le=26),
    current_user: User = Depends(require_role("caretaker")),
    db: Session = Depends(get_db),
):
    caretaker = get_caretaker_for_user(db, current_user)
    assigned = list_assigned_patients(db, caretaker) if caretaker else []
    if patient_id:
        get_authorized_patient_or_403(db, current_user, patient_id)
    return compute_longitudinal_analytics(db, patients=assigned, patient_id=patient_id, weeks=weeks)
