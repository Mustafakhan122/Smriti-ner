"""Offline-first batch synchronization endpoints."""

from datetime import datetime, timezone
from typing import Optional

from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.orm import Session

from app.api.deps import get_authorized_patient_or_403, get_current_user
from app.database.bootstrap import ensure_reference_data
from app.database.connection import get_db
from app.database.models import Notification, SyncRecord, User
from app.repositories.user_repo import get_patient_for_user
from app.schemas.sync import BatchSyncRequest, BatchSyncResponse, SyncStatusResponse
from app.services.sync_service import process_sync_record

router = APIRouter(prefix="/api/sync", tags=["sync"])


def _resolve_patient(db: Session, current_user: User, patient_id: Optional[str]):
    if current_user.role.name == "patient":
        own = get_patient_for_user(db, current_user)
        if not own:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Patient profile not found.")
        if patient_id and patient_id != own.id:
            raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Access denied.")
        return own
    return get_authorized_patient_or_403(db, current_user, patient_id)


@router.post("/batch", response_model=BatchSyncResponse)
def sync_batch(
    payload: BatchSyncRequest,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Idempotently ingest a batch of offline-created records with per-record status."""
    ensure_reference_data(db)
    patient = _resolve_patient(db, current_user, payload.patient_id)

    results = [
        process_sync_record(db, patient=patient, device_id=payload.device_id, item=record)
        for record in payload.records
    ]
    succeeded = sum(1 for r in results if r.status == "synced")
    duplicates = sum(1 for r in results if r.status == "duplicate")
    failed = sum(1 for r in results if r.status == "failed")

    return BatchSyncResponse(
        device_id=payload.device_id,
        processed=len(results),
        succeeded=succeeded,
        duplicates=duplicates,
        failed=failed,
        results=results,
        server_time=datetime.now(timezone.utc),
    )


@router.get("/status", response_model=SyncStatusResponse)
def get_sync_status(
    patient_id: Optional[str] = Query(default=None),
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    patient = _resolve_patient(db, current_user, patient_id)
    total = db.query(SyncRecord).filter(SyncRecord.patient_id == patient.id).count()
    pending_notifs = (
        db.query(Notification)
        .filter(Notification.user_id == patient.user_id, Notification.status == "queued")
        .count()
    )
    return SyncStatusResponse(
        patient_id=patient.id,
        total_synced_records=total,
        last_synced_at=patient.last_synced_at,
        pending_server_notifications=pending_notifs,
    )
