"""Patient endpoints with strict ownership and caretaker assignment enforcement."""

from datetime import datetime, timezone
from typing import List

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.api.deps import get_authorized_patient_or_403, get_current_user
from app.database.connection import get_db
from app.database.models import BaselineProfile, GameSession, Medicine, MedicineLog, Patient, User
from app.repositories.patient_repo import list_assigned_patients
from app.repositories.user_repo import get_caretaker_for_user, get_patient_for_user, record_audit_log
from app.schemas.patient import PatientSummary, PatientUpdate

router = APIRouter(prefix="/api/patients", tags=["patients"])


def _to_summary(db: Session, patient: Patient) -> PatientSummary:
    now = datetime.now(timezone.utc)
    day_start = now.replace(hour=0, minute=0, second=0, microsecond=0)
    games_today = (
        db.query(GameSession)
        .filter(GameSession.patient_id == patient.id, GameSession.started_at >= day_start)
        .count()
    )
    active_meds = (
        db.query(Medicine)
        .filter(Medicine.patient_id == patient.id, Medicine.is_active == True)  # noqa: E712
        .count()
    )
    completed_meds_today = (
        db.query(MedicineLog)
        .filter(
            MedicineLog.patient_id == patient.id,
            MedicineLog.status == "completed",
            MedicineLog.scheduled_for >= day_start,
        )
        .count()
    )
    bp_name = patient.baseline_profile.name if patient.baseline_profile else "BEGINNER"
    return PatientSummary(
        id=patient.id,
        user_id=patient.user_id,
        full_name=patient.user.full_name if patient.user else "Patient",
        age=patient.age,
        date_of_birth=patient.date_of_birth,
        gender=patient.gender,
        preferred_language=patient.preferred_language,
        link_code=patient.link_code,
        baseline_profile=bp_name,
        last_active_at=patient.last_active_at,
        last_synced_at=patient.last_synced_at,
        games_played_today=games_today,
        reminders_completed_today=completed_meds_today,
        reminders_total_today=active_meds,
    )


@router.get("", response_model=List[PatientSummary])
def list_patients(current_user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    """Patients see only themselves; caretakers see only patients assigned to them."""
    role = current_user.role.name
    if role == "patient":
        patient = get_patient_for_user(db, current_user)
        return [_to_summary(db, patient)] if patient else []
    if role == "caretaker":
        caretaker = get_caretaker_for_user(db, current_user)
        if not caretaker:
            return []
        assigned = list_assigned_patients(db, caretaker)
        return [_to_summary(db, p) for p in assigned]
    raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Unauthorized role.")


@router.get("/{patient_id}", response_model=PatientSummary)
def get_patient(
    patient_id: str,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    patient = get_authorized_patient_or_403(db, current_user, patient_id)
    return _to_summary(db, patient)


@router.put("/{patient_id}", response_model=PatientSummary)
def update_patient(
    patient_id: str,
    payload: PatientUpdate,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    patient = get_authorized_patient_or_403(db, current_user, patient_id)
    if payload.full_name is not None and patient.user:
        patient.user.full_name = payload.full_name
    if payload.age is not None:
        patient.age = payload.age
    if payload.date_of_birth is not None:
        patient.date_of_birth = payload.date_of_birth
    if payload.gender is not None:
        patient.gender = payload.gender
    if payload.preferred_language is not None:
        patient.preferred_language = payload.preferred_language
        if patient.user:
            patient.user.preferred_language = payload.preferred_language
    if payload.baseline_profile is not None:
        bp = db.query(BaselineProfile).filter(BaselineProfile.name == payload.baseline_profile).first()
        if bp:
            patient.baseline_profile_id = bp.id
    db.commit()
    db.refresh(patient)
    record_audit_log(
        db,
        actor_user_id=current_user.id,
        actor_role=current_user.role.name,
        action="patient_updated",
        resource_type="patient",
        resource_id=patient.id,
    )
    return _to_summary(db, patient)
