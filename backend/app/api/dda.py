"""Dynamic Difficulty Adjustment (DDA) endpoints."""

from typing import Literal, Optional

from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.orm import Session

from app.api.deps import get_authorized_patient_or_403, get_current_user
from app.database.connection import get_db
from app.database.models import User
from app.repositories.user_repo import get_patient_for_user
from app.schemas.dda import DDAConfigOut, DDAEvaluationRequest, DDARecommendationResponse
from app.services.dda_service import (
    DEFAULT_POLICY,
    BanditContext,
    PROFILE_DEFAULTS,
    get_or_create_dda_config,
)
from app.services.report_service import NON_DIAGNOSTIC_DISCLAIMER

router = APIRouter(prefix="/api/dda", tags=["dda"])


def _resolve_patient(db: Session, current_user: User, patient_id: Optional[str]):
    if current_user.role.name == "patient":
        own = get_patient_for_user(db, current_user)
        if not own:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Patient profile not found.")
        if patient_id and patient_id != own.id:
            raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Access denied.")
        return own
    return get_authorized_patient_or_403(db, current_user, patient_id)


@router.get("/config", response_model=DDAConfigOut)
def get_dda_config(
    game_slug: Literal["word_puzzle", "family_guess", "memory_match", "auditory_recall"] = Query(...),
    patient_id: Optional[str] = Query(default=None),
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    patient = _resolve_patient(db, current_user, patient_id)
    cfg = get_or_create_dda_config(db, patient, game_slug)
    return DDAConfigOut(
        patient_id=cfg.patient_id,
        game_slug=cfg.game_slug,
        current_difficulty=cfg.current_difficulty,
        grid_rows=cfg.grid_rows,
        grid_cols=cfg.grid_cols,
        item_count=cfg.item_count,
        time_limit_sec=cfg.time_limit_sec,
        choices_count=cfg.choices_count,
        distractors_count=cfg.distractors_count,
        rounds=cfg.rounds,
        sequence_length=cfg.sequence_length,
        last_reason=cfg.last_reason,
    )


@router.post("/evaluate", response_model=DDARecommendationResponse)
def evaluate_dda(
    payload: DDAEvaluationRequest,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    patient = _resolve_patient(db, current_user, payload.patient_id)
    cfg = get_or_create_dda_config(db, patient, payload.game_slug)
    ctx = BanditContext(
        recent_accuracy=payload.recent_accuracy,
        recent_score=payload.recent_score,
        session_duration=payload.session_duration,
        current_difficulty=cfg.current_difficulty,
        game_type=payload.game_slug,
        number_of_recent_sessions=payload.number_of_recent_sessions,
    )
    decision = DEFAULT_POLICY.select_action(
        ctx, ["word_puzzle", "family_guess", "memory_match", "auditory_recall"]
    )
    defaults = PROFILE_DEFAULTS[decision.recommended_difficulty]
    cfg.current_difficulty = decision.recommended_difficulty
    for k, v in defaults.items():
        setattr(cfg, k, v)
    cfg.last_reason = decision.explanation[:255]
    db.commit()
    db.refresh(cfg)

    return DDARecommendationResponse(
        recommended_difficulty=decision.recommended_difficulty,
        recommended_game=decision.recommended_game,
        decision_policy=decision.policy_name,
        explanation=decision.explanation,
        config=DDAConfigOut(
            patient_id=cfg.patient_id,
            game_slug=cfg.game_slug,
            current_difficulty=cfg.current_difficulty,
            grid_rows=cfg.grid_rows,
            grid_cols=cfg.grid_cols,
            item_count=cfg.item_count,
            time_limit_sec=cfg.time_limit_sec,
            choices_count=cfg.choices_count,
            distractors_count=cfg.distractors_count,
            rounds=cfg.rounds,
            sequence_length=cfg.sequence_length,
            last_reason=cfg.last_reason,
        ),
        disclaimer=NON_DIAGNOSTIC_DISCLAIMER,
    )
