"""Cognitive games and score schemas."""

from datetime import datetime
from typing import Literal, Optional

from pydantic import BaseModel, Field


class GameOut(BaseModel):
    id: str
    slug: str
    name: str
    description: str
    category: str
    supports_offline: bool


class GameSessionCreate(BaseModel):
    id: Optional[str] = Field(default=None, max_length=36)
    patient_id: Optional[str] = None
    game_slug: Literal["word_puzzle", "family_guess", "memory_match", "auditory_recall"]
    difficulty: Literal["BEGINNER", "INTERMEDIATE", "ADVANCED"]
    duration_seconds: int = Field(ge=0, le=7200)
    attempts: int = Field(ge=1, le=500)
    accuracy: float = Field(ge=0.0, le=100.0)
    score: float = Field(ge=0.0, le=10000.0)
    max_score: float = Field(default=100.0, gt=0.0, le=10000.0)
    completion_status: Literal["completed", "abandoned", "timed_out"] = "completed"
    language_code: str = Field(default="en", max_length=16)
    device_id: Optional[str] = Field(default=None, max_length=100)
    started_at: Optional[datetime] = None
    completed_at: Optional[datetime] = None


class GameSessionOut(BaseModel):
    id: str
    patient_id: str
    game_slug: str
    difficulty: str
    duration_seconds: int
    attempts: int
    accuracy: float
    score: float
    max_score: float
    completion_status: str
    language_code: str
    started_at: datetime
    completed_at: Optional[datetime] = None
    synced_at: Optional[datetime] = None


class GameScoreCreate(BaseModel):
    session_id: str
    patient_id: Optional[str] = None
    game_slug: Literal["word_puzzle", "family_guess", "memory_match", "auditory_recall"]
    score: float = Field(ge=0.0, le=10000.0)
    accuracy: float = Field(ge=0.0, le=100.0)
    attempts: int = Field(default=1, ge=1, le=500)
