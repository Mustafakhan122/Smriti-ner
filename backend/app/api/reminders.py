"""Strictly separate Medicine Reminder and Task Reminder REST endpoints."""

from datetime import datetime, timezone
from typing import List, Optional

from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.orm import Session

from app.api.deps import get_authorized_patient_or_403, get_current_user
from app.database.connection import get_db
from app.database.models import Medicine, MedicineLog, Task, TaskLog, User
from app.repositories.user_repo import get_patient_for_user
from app.schemas.reminder import (
    MedicineCreate,
    MedicineLogRequest,
    MedicineOut,
    MedicineUpdate,
    TaskCreate,
    TaskOut,
    TaskUpdate,
)
from app.services.alert_service import evaluate_patient_alerts
from app.services.notification_service import queue_notification

router = APIRouter(prefix="/api", tags=["reminders"])


def _resolve_patient(db: Session, current_user: User, patient_id: Optional[str]):
    if current_user.role.name == "patient":
        own = get_patient_for_user(db, current_user)
        if not own:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Patient profile not found.")
        if patient_id and patient_id != own.id:
            raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Access denied.")
        return own
    return get_authorized_patient_or_403(db, current_user, patient_id)


def _med_out(db: Session, med: Medicine) -> MedicineOut:
    day_start = datetime.now(timezone.utc).replace(hour=0, minute=0, second=0, microsecond=0)
    latest_log = (
        db.query(MedicineLog)
        .filter(MedicineLog.medicine_id == med.id, MedicineLog.scheduled_for >= day_start)
        .order_by(MedicineLog.created_at.desc())
        .first()
    )
    return MedicineOut(
        id=med.id,
        patient_id=med.patient_id,
        name=med.name,
        dosage_text=med.dosage_text,
        schedule_time=med.schedule_time,
        frequency=med.frequency,
        start_date=med.start_date,
        end_date=med.end_date,
        instructions=med.instructions,
        is_active=med.is_active,
        today_status=latest_log.status if latest_log else "pending",
        created_at=med.created_at,
        updated_at=med.updated_at,
    )


# ---------------- MEDICINES ----------------


@router.get("/medicines", response_model=List[MedicineOut])
def list_medicines(
    patient_id: Optional[str] = Query(default=None),
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    patient = _resolve_patient(db, current_user, patient_id)
    meds = (
        db.query(Medicine)
        .filter(Medicine.patient_id == patient.id)
        .order_by(Medicine.schedule_time.asc())
        .all()
    )
    return [_med_out(db, m) for m in meds]


@router.post("/medicines", response_model=MedicineOut, status_code=status.HTTP_201_CREATED)
def create_medicine(
    payload: MedicineCreate,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    patient = _resolve_patient(db, current_user, payload.patient_id)
    med = Medicine(
        patient_id=patient.id,
        name=payload.name.strip(),
        dosage_text=payload.dosage_text.strip(),
        schedule_time=payload.schedule_time,
        frequency=payload.frequency,
        start_date=payload.start_date,
        end_date=payload.end_date,
        instructions=payload.instructions,
    )
    if payload.id:
        med.id = payload.id
    db.add(med)
    db.commit()
    db.refresh(med)
    queue_notification(
        db,
        user_id=patient.user_id,
        title=f"Medicine reminder set: {med.name}",
        body=f"Scheduled at {med.schedule_time} ({med.dosage_text}).",
        channel="local",
    )
    return _med_out(db, med)


@router.put("/medicines/{medicine_id}", response_model=MedicineOut)
def update_medicine(
    medicine_id: str,
    payload: MedicineUpdate,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    med = db.query(Medicine).filter(Medicine.id == medicine_id).first()
    if not med:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Medicine reminder not found.")
    get_authorized_patient_or_403(db, current_user, med.patient_id)

    for field in ("name", "dosage_text", "schedule_time", "frequency", "start_date", "end_date", "instructions", "is_active"):
        val = getattr(payload, field)
        if val is not None:
            setattr(med, field, val)
    db.commit()
    db.refresh(med)
    return _med_out(db, med)


@router.delete("/medicines/{medicine_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_medicine(
    medicine_id: str,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    med = db.query(Medicine).filter(Medicine.id == medicine_id).first()
    if not med:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Medicine reminder not found.")
    get_authorized_patient_or_403(db, current_user, med.patient_id)
    db.delete(med)
    db.commit()


@router.post("/medicines/{medicine_id}/log", response_model=MedicineOut)
def log_medicine_status(
    medicine_id: str,
    payload: MedicineLogRequest,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    med = db.query(Medicine).filter(Medicine.id == medicine_id).first()
    if not med:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Medicine reminder not found.")
    patient = get_authorized_patient_or_403(db, current_user, med.patient_id)

    now = datetime.now(timezone.utc)
    db.add(
        MedicineLog(
            medicine_id=med.id,
            patient_id=patient.id,
            status=payload.status,
            scheduled_for=payload.scheduled_for or now,
            actioned_at=now,
        )
    )
    patient.last_active_at = now
    db.commit()
    evaluate_patient_alerts(db, patient)
    return _med_out(db, med)


# ---------------- TASKS ----------------


@router.get("/tasks", response_model=List[TaskOut])
def list_tasks(
    patient_id: Optional[str] = Query(default=None),
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    patient = _resolve_patient(db, current_user, patient_id)
    return (
        db.query(Task)
        .filter(Task.patient_id == patient.id)
        .order_by(Task.task_date.asc(), Task.task_time.asc())
        .all()
    )


@router.post("/tasks", response_model=TaskOut, status_code=status.HTTP_201_CREATED)
def create_task(
    payload: TaskCreate,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    patient = _resolve_patient(db, current_user, payload.patient_id)
    task = Task(
        patient_id=patient.id,
        title=payload.title.strip(),
        task_date=payload.task_date,
        task_time=payload.task_time,
        repeat_frequency=payload.repeat_frequency,
        description=payload.description,
        status=payload.status,
    )
    if payload.id:
        task.id = payload.id
    db.add(task)
    db.commit()
    db.refresh(task)
    return task


@router.put("/tasks/{task_id}", response_model=TaskOut)
def update_task(
    task_id: str,
    payload: TaskUpdate,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    task = db.query(Task).filter(Task.id == task_id).first()
    if not task:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Task not found.")
    patient = get_authorized_patient_or_403(db, current_user, task.patient_id)

    for field in ("title", "task_date", "task_time", "repeat_frequency", "description", "status"):
        val = getattr(payload, field)
        if val is not None:
            setattr(task, field, val)

    if payload.status is not None:
        db.add(TaskLog(task_id=task.id, patient_id=patient.id, status=payload.status))
        patient.last_active_at = datetime.now(timezone.utc)

    db.commit()
    db.refresh(task)
    evaluate_patient_alerts(db, patient)
    return task


@router.delete("/tasks/{task_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_task(
    task_id: str,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    task = db.query(Task).filter(Task.id == task_id).first()
    if not task:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Task not found.")
    get_authorized_patient_or_403(db, current_user, task.patient_id)
    db.delete(task)
    db.commit()
