"""Non-diagnostic engagement analysis and longitudinal reporting using Pandas/NumPy."""

import csv
import io
from datetime import datetime, timedelta, timezone
from typing import Dict, List, Optional

import numpy as np
import pandas as pd
from sqlalchemy.orm import Session

from app.database.models import Game, GameSession, MedicineLog, Patient, Task
from app.schemas.report import LongitudinalAnalyticsResponse, ReportRow, WeeklyTrendPoint

NON_DIAGNOSTIC_DISCLAIMER = (
    "Usage and activity metrics only. This system does not diagnose dementia or any medical "
    "condition and does not claim clinical cognitive decline or improvement. Discuss any "
    "concerning changes with a qualified healthcare professional."
)


def _patient_reminder_rates(db: Session, patient_id: str) -> tuple[float, float]:
    med_logs = db.query(MedicineLog).filter(MedicineLog.patient_id == patient_id).all()
    if med_logs:
        completed_meds = sum(1 for m in med_logs if m.status == "completed")
        med_rate = round((completed_meds / len(med_logs)) * 100.0, 1)
    else:
        med_rate = 100.0

    tasks = db.query(Task).filter(Task.patient_id == patient_id).all()
    if tasks:
        completed_tasks = sum(1 for t in tasks if t.status == "completed")
        task_rate = round((completed_tasks / len(tasks)) * 100.0, 1)
    else:
        task_rate = 100.0

    return med_rate, task_rate


def build_raw_reports(
    db: Session,
    *,
    patients: List[Patient],
    game_slug: Optional[str] = None,
    difficulty: Optional[str] = None,
    completion_status: Optional[str] = None,
    start_date: Optional[str] = None,
    end_date: Optional[str] = None,
) -> List[ReportRow]:
    """Assemble filterable raw performance report rows."""
    if not patients:
        return []
    patient_map: Dict[str, Patient] = {p.id: p for p in patients}
    games_map: Dict[str, Game] = {g.id: g for g in db.query(Game).all()}

    query = db.query(GameSession).filter(GameSession.patient_id.in_(list(patient_map.keys())))
    if difficulty:
        query = query.filter(GameSession.difficulty == difficulty)
    if completion_status:
        query = query.filter(GameSession.completion_status == completion_status)

    sessions = query.order_by(GameSession.started_at.desc()).all()

    rate_cache: Dict[str, tuple[float, float]] = {}
    rows: List[ReportRow] = []
    for sess in sessions:
        game = games_map.get(sess.game_id)
        slug = game.slug if game else "unknown"
        if game_slug and slug != game_slug:
            continue

        dt = sess.started_at
        date_str = dt.strftime("%Y-%m-%d")
        if start_date and date_str < start_date:
            continue
        if end_date and date_str > end_date:
            continue

        if sess.patient_id not in rate_cache:
            rate_cache[sess.patient_id] = _patient_reminder_rates(db, sess.patient_id)
        med_rate, task_rate = rate_cache[sess.patient_id]

        patient = patient_map[sess.patient_id]
        patient_name = patient.user.full_name if patient.user else "Patient"

        rows.append(
            ReportRow(
                session_id=sess.id,
                patient_id=sess.patient_id,
                patient_name=patient_name,
                date=date_str,
                time=dt.strftime("%H:%M"),
                game_slug=slug,
                game_name=game.name if game else slug,
                difficulty=sess.difficulty,
                score=round(sess.score, 2),
                max_score=round(sess.max_score, 2),
                accuracy=round(sess.accuracy, 2),
                attempts=sess.attempts,
                duration_seconds=sess.duration_seconds,
                completion_status=sess.completion_status,
                reminder_completion_rate=med_rate,
                task_completion_rate=task_rate,
                synced=sess.synced_at is not None,
            )
        )
    return rows


def export_reports_csv(rows: List[ReportRow]) -> str:
    """Serialize report rows to RFC-4180 CSV."""
    output = io.StringIO()
    writer = csv.writer(output)
    writer.writerow(
        [
            "session_id",
            "patient_id",
            "patient_name",
            "date",
            "time",
            "game_slug",
            "game_name",
            "difficulty",
            "score",
            "max_score",
            "accuracy",
            "attempts",
            "duration_seconds",
            "completion_status",
            "reminder_completion_rate",
            "task_completion_rate",
            "synced",
        ]
    )
    for r in rows:
        writer.writerow(
            [
                r.session_id,
                r.patient_id,
                r.patient_name,
                r.date,
                r.time,
                r.game_slug,
                r.game_name,
                r.difficulty,
                r.score,
                r.max_score,
                r.accuracy,
                r.attempts,
                r.duration_seconds,
                r.completion_status,
                r.reminder_completion_rate,
                r.task_completion_rate,
                "Yes" if r.synced else "No",
            ]
        )
    return output.getvalue()


def compute_longitudinal_analytics(
    db: Session,
    *,
    patients: List[Patient],
    patient_id: Optional[str] = None,
    weeks: int = 4,
) -> LongitudinalAnalyticsResponse:
    """Compute longitudinal weekly usage & performance trends with Pandas/NumPy."""
    target_ids = [patient_id] if patient_id else [p.id for p in patients]
    if not target_ids:
        return LongitudinalAnalyticsResponse(
            patient_id=patient_id,
            trends=[],
            engagement_summary={"sessions_per_week": 0.0, "completion_rate": 0.0},
            disclaimer=NON_DIAGNOSTIC_DISCLAIMER,
        )

    now = datetime.now(timezone.utc)
    cutoff = now - timedelta(weeks=weeks)
    sessions = (
        db.query(GameSession)
        .filter(GameSession.patient_id.in_(target_ids), GameSession.started_at >= cutoff)
        .all()
    )
    med_logs = (
        db.query(MedicineLog)
        .filter(MedicineLog.patient_id.in_(target_ids), MedicineLog.scheduled_for >= cutoff)
        .all()
    )
    tasks = db.query(Task).filter(Task.patient_id.in_(target_ids)).all()

    med_rate = (
        round((sum(1 for m in med_logs if m.status == "completed") / len(med_logs)) * 100.0, 1)
        if med_logs
        else 100.0
    )
    task_rate = (
        round((sum(1 for t in tasks if t.status == "completed") / len(tasks)) * 100.0, 1)
        if tasks
        else 100.0
    )

    if not sessions:
        trends = [
            WeeklyTrendPoint(
                week_label=f"Week {i + 1}",
                sessions_count=0,
                average_score=0.0,
                average_accuracy=0.0,
                average_duration_sec=0.0,
                reminder_completion_rate=med_rate,
                task_completion_rate=task_rate,
            )
            for i in range(weeks)
        ]
        return LongitudinalAnalyticsResponse(
            patient_id=patient_id,
            trends=trends,
            engagement_summary={
                "sessions_per_week": 0.0,
                "average_session_duration_sec": 0.0,
                "game_completion_rate": 0.0,
                "reminder_completion_rate": med_rate,
                "task_completion_rate": task_rate,
            },
            disclaimer=NON_DIAGNOSTIC_DISCLAIMER,
        )

    records = []
    for s in sessions:
        dt = s.started_at if s.started_at.tzinfo else s.started_at.replace(tzinfo=timezone.utc)
        days_ago = max(0, (now - dt).days)
        week_idx = min(weeks - 1, days_ago // 7)
        week_number = weeks - week_idx  # oldest Week 1 -> latest Week N
        records.append(
            {
                "week_num": week_number,
                "score": float(s.score),
                "accuracy": float(s.accuracy),
                "duration": float(s.duration_seconds),
                "completed": 1.0 if s.completion_status == "completed" else 0.0,
            }
        )

    df = pd.DataFrame(records)
    trends: List[WeeklyTrendPoint] = []
    for wk in range(1, weeks + 1):
        sub = df[df["week_num"] == wk]
        if sub.empty:
            trends.append(
                WeeklyTrendPoint(
                    week_label=f"Week {wk}",
                    sessions_count=0,
                    average_score=0.0,
                    average_accuracy=0.0,
                    average_duration_sec=0.0,
                    reminder_completion_rate=med_rate,
                    task_completion_rate=task_rate,
                )
            )
        else:
            trends.append(
                WeeklyTrendPoint(
                    week_label=f"Week {wk}",
                    sessions_count=int(len(sub)),
                    average_score=round(float(np.mean(sub["score"])), 1),
                    average_accuracy=round(float(np.mean(sub["accuracy"])), 1),
                    average_duration_sec=round(float(np.mean(sub["duration"])), 1),
                    reminder_completion_rate=med_rate,
                    task_completion_rate=task_rate,
                )
            )

    summary = {
        "sessions_per_week": round(float(len(df)) / max(1, weeks), 2),
        "average_session_duration_sec": round(float(np.mean(df["duration"])), 1),
        "game_completion_rate": round(float(np.mean(df["completed"])) * 100.0, 1),
        "reminder_completion_rate": med_rate,
        "task_completion_rate": task_rate,
    }
    return LongitudinalAnalyticsResponse(
        patient_id=patient_id,
        trends=trends,
        engagement_summary=summary,
        disclaimer=NON_DIAGNOSTIC_DISCLAIMER,
    )
