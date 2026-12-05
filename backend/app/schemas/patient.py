"""Patient and Caretaker schemas."""

from datetime import datetime
from typing import Literal, Optional

from pydantic import BaseModel, Field


class PatientSummary(BaseModel):
    id: str
    user_id: str
    full_name: str
    age: Optional[int] = None
    date_of_birth: Optional[str] = None
    gender: Optional[str] = None
    preferred_language: str
    link_code: str
    baseline_profile: str
    last_active_at: Optional[datetime] = None
    last_synced_at: Optional[datetime] = None
    games_played_today: int = 0
    reminders_completed_today: int = 0
    reminders_total_today: int = 0


class PatientUpdate(BaseModel):
    full_name: Optional[str] = Field(default=None, min_length=2, max_length=150)
    age: Optional[int] = Field(default=None, ge=1, le=125)
    date_of_birth: Optional[str] = Field(default=None, max_length=32)
    gender: Optional[str] = Field(default=None, max_length=32)
    preferred_language: Optional[str] = Field(default=None, max_length=16)
    baseline_profile: Optional[Literal["BEGINNER", "INTERMEDIATE", "ADVANCED"]] = None


class LinkPatientRequest(BaseModel):
    patient_link_code: str = Field(min_length=4, max_length=16)
    relationship_note: Optional[str] = Field(default=None, max_length=100)
