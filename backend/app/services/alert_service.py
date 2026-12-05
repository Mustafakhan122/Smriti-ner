"""Non-diagnostic caregiver alert engine with configurable thresholds."""

from datetime import datetime, timedelta, timezone
from typing import List

from sqlalchemy.orm import Session

from app.config import get_settings
from app.database.models import Alert, GameSession, MedicineLog, Patient, Task


def _as_utc(dt: datetime) -> datetime:
    if dt.tzinfo is None:
        return dt.replace(tzinfo=timezone.utc)
    return dt.astimezone(timezone.utc)


def _create_alert_if_missing(
    db: Session,
    *,
    patient_id: str,
    alert_type: str,
    severity: str,
    title: str,
    message: str,
    rule_code: str,
) -> Alert | None:
    existing = (
        db.query(Alert)
        .filter(
            Alert.patient_id == patient_id,
            Alert.rule_code == rule_code,
            Alert.is_resolved == False,  # noqa: E712
        )
        .first()
    )
    if existing:
        return None
    alert = Alert(
        patient_id=patient_id,
        alert_type=alert_type,
        severity=severity,
        title=title,
        message=message,
        rule_code=rule_code,
    )
    db.add(alert)
    return alert


def evaluate_patient_alerts(db: Session, patient: Patient) -> List[Alert]:
    """Generate usage, reminder, task, and sync alerts without any medical claims."""
    settings = get_settings()
    now = datetime.now(timezone.utc)
    created: List[Alert] = []
    patient_name = patient.user.full_name if patient.user else "Patient"

    # 1. Engagement alert: No game session in ALERT_INACTIVITY_DAYS
    latest_session = (
        db.query(GameSession)
        .filter(GameSession.patient_id == patient.id)
        .order_by(GameSession.started_at.desc())
        .first()
    )
    inactivity_cutoff = now - timedelta(days=settings.alert_inactivity_days)
    if latest_session is None or _as_utc(latest_session.started_at) < inactivity_cutoff:
        a = _create_alert_if_missing(
            db,
            patient_id=patient.id,
            alert_type="engagement",
            severity="warning",
            title=f"Reduced app engagement detected for {patient_name}",
            message=(
                f"No cognitive game activity has been recorded in the last {settings.alert_inactivity_days} days. "
                "This is a usage indicator only and not a medical assessment; consider checking in or "
                "discussing routines with a qualified healthcare professional if needed."
            ),
            rule_code="ENGAGEMENT_INACTIVITY",
        )
        if a:
            created.append(a)

    # 2. Reminder alert: Missed medicine reminders in last 24h
    since_24h = now - timedelta(hours=24)
    missed_meds = (
        db.query(MedicineLog)
        .filter(
            MedicineLog.patient_id == patient.id,
            MedicineLog.status == "missed",
            MedicineLog.scheduled_for >= since_24h,
        )
        .count()
    )
    if missed_meds > 0:
        a = _create_alert_if_missing(
            db,
            patient_id=patient.id,
            alert_type="reminder",
            severity="attention",
            title=f"Medicine reminder missed ({missed_meds})",
            message=(
                f"{patient_name} has {missed_meds} missed medicine reminder log(s) in the past 24 hours. "
                "Please follow up gently with the patient."
            ),
            rule_code="MISSED_MEDICINE_24H",
        )
        if a:
            created.append(a)

    # 3. Task alert: Missed daily tasks
    missed_tasks = (
        db.query(Task)
        .filter(Task.patient_id == patient.id, Task.status == "missed")
        .count()
    )
    if missed_tasks > 0:
        a = _create_alert_if_missing(
            db,
            patient_id=patient.id,
            alert_type="task",
            severity="info",
            title=f"Daily task not completed ({missed_tasks})",
            message=f"{patient_name} has {missed_tasks} daily task reminder(s) marked as missed.",
            rule_code="MISSED_TASK",
        )
        if a:
            created.append(a)

    # 4. System alert: Stale sync
    stale_cutoff = now - timedelta(hours=settings.alert_sync_stale_hours)
    if patient.last_synced_at is not None and _as_utc(patient.last_synced_at) < stale_cutoff:
        a = _create_alert_if_missing(
            db,
            patient_id=patient.id,
            alert_type="system",
            severity="info",
            title=f"Device synchronization delayed for {patient_name}",
            message=(
                f"Patient device has not synchronized in over {settings.alert_sync_stale_hours} hours. "
                "Offline data remains stored safely on the device until connectivity returns."
            ),
            rule_code="STALE_SYNC",
        )
        if a:
            created.append(a)

    if created:
        db.commit()
    return created
