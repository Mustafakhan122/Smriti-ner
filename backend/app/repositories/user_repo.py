"""Repository helpers for users, caretakers, and audit logs."""

import json
from typing import Any, Dict, Optional

from sqlalchemy.orm import Session

from app.database.models import AuditLog, Caretaker, CaretakerPatient, Patient, Role, User


def get_user_by_identifier(db: Session, identifier: str) -> Optional[User]:
    """Lookup user by email or phone."""
    cleaned = identifier.strip()
    return (
        db.query(User)
        .filter((User.email == cleaned) | (User.phone == cleaned))
        .first()
    )


def get_role_by_name(db: Session, name: str) -> Optional[Role]:
    return db.query(Role).filter(Role.name == name).first()


def record_audit_log(
    db: Session,
    *,
    actor_user_id: Optional[str],
    actor_role: Optional[str],
    action: str,
    resource_type: str,
    resource_id: Optional[str] = None,
    outcome: str = "success",
    details: Optional[Dict[str, Any]] = None,
) -> None:
    """Persist an audit log entry for sensitive actions without sensitive secrets."""
    entry = AuditLog(
        actor_user_id=actor_user_id,
        actor_role=actor_role,
        action=action,
        resource_type=resource_type,
        resource_id=resource_id,
        outcome=outcome,
        details_json=json.dumps(details, default=str) if details else None,
    )
    db.add(entry)
    db.commit()


def is_caretaker_assigned(db: Session, caretaker_id: str, patient_id: str) -> bool:
    """Verify caretaker-to-patient assignment in the database."""
    link = (
        db.query(CaretakerPatient)
        .filter(
            CaretakerPatient.caretaker_id == caretaker_id,
            CaretakerPatient.patient_id == patient_id,
        )
        .first()
    )
    return link is not None


def get_patient_for_user(db: Session, user: User) -> Optional[Patient]:
    return db.query(Patient).filter(Patient.user_id == user.id).first()


def get_caretaker_for_user(db: Session, user: User) -> Optional[Caretaker]:
    return db.query(Caretaker).filter(Caretaker.user_id == user.id).first()
