"""Caretaker raw performance reports and CSV/JSON export endpoints."""

from typing import List, Literal, Optional

from fastapi import APIRouter, Depends, Query
from fastapi.responses import Response
from sqlalchemy.orm import Session

from app.api.deps import get_authorized_patient_or_403, require_role
from app.database.connection import get_db
from app.database.models import User
from app.repositories.patient_repo import list_assigned_patients
from app.repositories.user_repo import get_caretaker_for_user
from app.schemas.report import ReportRow
from app.services.report_service import NON_DIAGNOSTIC_DISCLAIMER, build_raw_reports, export_reports_csv

router = APIRouter(prefix="/api/reports", tags=["reports"])


def _scoped_patients(db: Session, current_user: User, patient_id: Optional[str]):
    caretaker = get_caretaker_for_user(db, current_user)
    assigned = list_assigned_patients(db, caretaker) if caretaker else []
    if patient_id:
        p = get_authorized_patient_or_403(db, current_user, patient_id)
        return [p]
    return assigned


@router.get("", response_model=List[ReportRow])
def get_reports(
    patient_id: Optional[str] = Query(default=None),
    game_slug: Optional[str] = Query(default=None),
    difficulty: Optional[str] = Query(default=None),
    completion_status: Optional[str] = Query(default=None),
    start_date: Optional[str] = Query(default=None),
    end_date: Optional[str] = Query(default=None),
    current_user: User = Depends(require_role("caretaker")),
    db: Session = Depends(get_db),
):
    patients = _scoped_patients(db, current_user, patient_id)
    return build_raw_reports(
        db,
        patients=patients,
        game_slug=game_slug,
        difficulty=difficulty,
        completion_status=completion_status,
        start_date=start_date,
        end_date=end_date,
    )


@router.get("/export")
def export_reports(
    format: Literal["csv", "json"] = Query(default="csv"),
    patient_id: Optional[str] = Query(default=None),
    game_slug: Optional[str] = Query(default=None),
    difficulty: Optional[str] = Query(default=None),
    completion_status: Optional[str] = Query(default=None),
    start_date: Optional[str] = Query(default=None),
    end_date: Optional[str] = Query(default=None),
    current_user: User = Depends(require_role("caretaker")),
    db: Session = Depends(get_db),
):
    patients = _scoped_patients(db, current_user, patient_id)
    rows = build_raw_reports(
        db,
        patients=patients,
        game_slug=game_slug,
        difficulty=difficulty,
        completion_status=completion_status,
        start_date=start_date,
        end_date=end_date,
    )
    if format == "csv":
        csv_text = export_reports_csv(rows)
        return Response(
            content=csv_text,
            media_type="text/csv",
            headers={"Content-Disposition": 'attachment; filename="smritiner_performance_report.csv"'},
        )
    return {
        "disclaimer": NON_DIAGNOSTIC_DISCLAIMER,
        "count": len(rows),
        "records": [r.model_dump() for r in rows],
    }
