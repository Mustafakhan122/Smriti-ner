"""Caretaker overview, raw reports, and longitudinal trend schemas."""

from datetime import datetime
from typing import List, Optional

from pydantic import BaseModel


class CaretakerOverviewResponse(BaseModel):
    total_patients: int
    active_today: int
    inactive_today: int
    games_played_today: int
    reminders_completed_today: int
    tasks_completed_today: int
    missed_reminders_today: int
    average_session_duration_sec: float
    recent_activity: List[dict]
    disclaimer: str


class ReportRow(BaseModel):
    session_id: str
    patient_id: str
    patient_name: str
    date: str
    time: str
    game_slug: str
    game_name: str
    difficulty: str
    score: float
    max_score: float
    accuracy: float
    attempts: int
    duration_seconds: int
    completion_status: str
    reminder_completion_rate: float
    task_completion_rate: float
    synced: bool


class WeeklyTrendPoint(BaseModel):
    week_label: str
    sessions_count: int
    average_score: float
    average_accuracy: float
    average_duration_sec: float
    reminder_completion_rate: float
    task_completion_rate: float


class LongitudinalAnalyticsResponse(BaseModel):
    patient_id: Optional[str] = None
    trends: List[WeeklyTrendPoint]
    engagement_summary: dict
    disclaimer: str
