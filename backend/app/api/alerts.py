"""Caregiver alerts endpoints (non-diagnostic)."""

from datetime import datetime, timezone
from typing import List, Optional

from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.orm import Session

from app.api.deps import get_authorized_patient_or_403, require_role
from app.database.connection import get_db
from app.database.models import Alert, User
from app.repositories.patient_repo import list_assigned_patients
from app.repositories.user_repo import get_caretaker_for_user
from app.schemas.alert import AlertOut
from app.services.alert_service import evaluate_patient_alerts

router = APIRouter(prefix="/api/alerts", tags=["alerts"])


@router.get("", response_model=List[AlertOut])
def list_alerts(
    patient_id: Optional[str] = Query(default=None),
    include_resolved: bool = Query(default=False),
    current_user: User = Depends(require_role("caretaker")),
    db: Session = Depends(get_db),
):
    caretaker = get_caretaker_for_user(db, current_user)
    assigned = list_assigned_patients(db, caretaker) if caretaker else []
    if patient_id:
        p = get_authorized_patient_or_403(db, current_user, patient_id)
        patients = [p]
    else:
        patients = assigned

    if not patients:
        return []

    p_map = {p.id: (p.user.full_name if p.user else "Patient") for p in patients}
    query = db.query(Alert).filter(Alert.patient_id.in_(list(p_map.keys())))
    if not include_resolved:
        query = query.filter(Alert.is_resolved == False)  # noqa: E712
    alerts = query.order_by(Alert.created_at.desc()).all()

    return [
        AlertOut(
            id=a.id,
            patient_id=a.patient_id,
            patient_name=p_map.get(a.patient_id, "Patient"),
            alert_type=a.alert_type,
            severity=a.severity,
            title=a.title,
            message=a.message,
            rule_code=a.rule_code,
            is_resolved=a.is_resolved,
            created_at=a.created_at,
            resolved_at=a.resolved_at,
        )
        for a in alerts
    ]


@router.post("/evaluate", response_model=List[AlertOut])
def evaluate_alerts_now(
    current_user: User = Depends(require_role("caretaker")),
    db: Session = Depends(get_db),
):
    caretaker = get_caretaker_for_user(db, current_user)
    assigned = list_assigned_patients(db, caretaker) if caretaker else []
    created: List[Alert] = []
    for patient in assigned:
        created.extend(evaluate_patient_alerts(db, patient))
    p_map = {p.id: (p.user.full_name if p.user else "Patient") for p in assigned}
    return [
        AlertOut(
            id=a.id,
            patient_id=a.patient_id,
            patient_name=p_map.get(a.patient_id, "Patient"),
            alert_type=a.alert_type,
            severity=a.severity,
            title=a.title,
            message=a.message,
            rule_code=a.rule_code,
            is_resolved=a.is_resolved,
            created_at=a.created_at,
            resolved_at=a.resolved_at,
        )
        for a in created
    ]


@router.post("/{alert_id}/resolve")
def resolve_alert(
    alert_id: str,
    current_user: User = Depends(require_role("caretaker")),
    db: Session = Depends(get_db),
):
    alert = db.query(Alert).filter(Alert.id == alert_id).first()
    if not alert:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Alert not found.")
    get_authorized_patient_or_403(db, current_user, alert.patient_id)
    alert.is_resolved = True
    alert.resolved_at = datetime.now(timezone.utc)
    db.commit()
    return {"id": alert.id, "is_resolved": True}
