"""Repository helpers for patient access and authorization scoping."""

from typing import List, Optional

from sqlalchemy.orm import Session

from app.database.models import Caretaker, CaretakerPatient, Patient, User
from app.repositories.user_repo import get_caretaker_for_user, get_patient_for_user, is_caretaker_assigned


def resolve_authorized_patient(db: Session, current_user: User, requested_patient_id: Optional[str] = None) -> Optional[Patient]:
    """Return the target Patient only if current_user is authorized to access them."""
    role_name = current_user.role.name if current_user.role else ""
    if role_name == "patient":
        own_patient = get_patient_for_user(db, current_user)
        if not own_patient:
            return None
        if requested_patient_id and requested_patient_id != own_patient.id:
            return None
        return own_patient

    if role_name == "caretaker":
        caretaker = get_caretaker_for_user(db, current_user)
        if not caretaker or not requested_patient_id:
            return None
        if not is_caretaker_assigned(db, caretaker.id, requested_patient_id):
            return None
        return db.query(Patient).filter(Patient.id == requested_patient_id).first()

    return None


def list_assigned_patients(db: Session, caretaker: Caretaker) -> List[Patient]:
    """Return all patients explicitly linked to the caretaker."""
    return (
        db.query(Patient)
        .join(CaretakerPatient, CaretakerPatient.patient_id == Patient.id)
        .filter(CaretakerPatient.caretaker_id == caretaker.id)
        .all()
    )
