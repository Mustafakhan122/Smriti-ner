"""Dynamic Difficulty Adjustment (DDA) and safe recommendation schemas."""

from typing import Literal, Optional

from pydantic import BaseModel, Field


class DDAConfigOut(BaseModel):
    patient_id: str
    game_slug: str
    current_difficulty: Literal["BEGINNER", "INTERMEDIATE", "ADVANCED"]
    grid_rows: int
    grid_cols: int
    item_count: int
    time_limit_sec: int
    choices_count: int
    distractors_count: int
    rounds: int
    sequence_length: int
    last_reason: str


class DDAEvaluationRequest(BaseModel):
    patient_id: Optional[str] = None
    game_slug: Literal["word_puzzle", "family_guess", "memory_match", "auditory_recall"]
    recent_accuracy: float = Field(ge=0.0, le=100.0)
    recent_score: float = Field(ge=0.0, le=10000.0)
    session_duration: int = Field(ge=0, le=7200)
    number_of_recent_sessions: int = Field(default=3, ge=1, le=50)


class DDARecommendationResponse(BaseModel):
    recommended_difficulty: Literal["BEGINNER", "INTERMEDIATE", "ADVANCED"]
    recommended_game: str
    decision_policy: str
    explanation: str
    config: DDAConfigOut
    disclaimer: str
