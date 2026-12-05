"""Cognitive games catalog, session submission, and score endpoints."""

from datetime import datetime, timezone
from typing import List, Optional

from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.orm import Session

from app.api.deps import get_authorized_patient_or_403, get_current_user
from app.database.bootstrap import ensure_reference_data
from app.database.connection import get_db
from app.database.models import Game, GameScore, GameSession, User
from app.repositories.user_repo import get_patient_for_user
from app.schemas.game import GameOut, GameScoreCreate, GameSessionCreate, GameSessionOut
from app.services.dda_service import apply_dda_from_recent_sessions

router = APIRouter(prefix="/api/games", tags=["games"])


def _resolve_patient(db: Session, current_user: User, patient_id: Optional[str]):
    if current_user.role.name == "patient":
        own = get_patient_for_user(db, current_user)
        if not own:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Patient profile not found.")
        if patient_id and patient_id != own.id:
            raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Access denied.")
        return own
    return get_authorized_patient_or_403(db, current_user, patient_id)


@router.get("", response_model=List[GameOut])
def list_games(db: Session = Depends(get_db)):
    ensure_reference_data(db)
    return db.query(Game).order_by(Game.slug.asc()).all()


@router.get("/{game_id}", response_model=GameOut)
def get_game(game_id: str, db: Session = Depends(get_db)):
    ensure_reference_data(db)
    game = db.query(Game).filter((Game.id == game_id) | (Game.slug == game_id)).first()
    if not game:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Game not found.")
    return game


@router.post("/sessions", response_model=GameSessionOut, status_code=status.HTTP_201_CREATED)
def record_game_session(
    payload: GameSessionCreate,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    ensure_reference_data(db)
    patient = _resolve_patient(db, current_user, payload.patient_id)
    game = db.query(Game).filter(Game.slug == payload.game_slug).first()
    if not game:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Game not found.")

    now = datetime.now(timezone.utc)
    if payload.id:
        existing = db.query(GameSession).filter(GameSession.id == payload.id).first()
        if existing:
            return GameSessionOut(
                id=existing.id,
                patient_id=existing.patient_id,
                game_slug=game.slug,
                difficulty=existing.difficulty,
                duration_seconds=existing.duration_seconds,
                attempts=existing.attempts,
                accuracy=existing.accuracy,
                score=existing.score,
                max_score=existing.max_score,
                completion_status=existing.completion_status,
                language_code=existing.language_code,
                started_at=existing.started_at,
                completed_at=existing.completed_at,
                synced_at=existing.synced_at,
            )

    session = GameSession(
        patient_id=patient.id,
        game_id=game.id,
        difficulty=payload.difficulty,
        duration_seconds=payload.duration_seconds,
        attempts=payload.attempts,
        accuracy=payload.accuracy,
        score=payload.score,
        max_score=payload.max_score,
        completion_status=payload.completion_status,
        language_code=payload.language_code,
        device_id=payload.device_id,
        started_at=payload.started_at or now,
        completed_at=payload.completed_at or now,
        synced_at=now,
    )
    if payload.id:
        session.id = payload.id
    db.add(session)
    db.flush()

    db.add(
        GameScore(
            session_id=session.id,
            patient_id=patient.id,
            game_slug=game.slug,
            score=session.score,
            accuracy=session.accuracy,
            attempts=session.attempts,
            recorded_at=session.completed_at or now,
        )
    )
    patient.last_active_at = now
    db.commit()
    db.refresh(session)

    apply_dda_from_recent_sessions(db, patient, game.slug)

    return GameSessionOut(
        id=session.id,
        patient_id=session.patient_id,
        game_slug=game.slug,
        difficulty=session.difficulty,
        duration_seconds=session.duration_seconds,
        attempts=session.attempts,
        accuracy=session.accuracy,
        score=session.score,
        max_score=session.max_score,
        completion_status=session.completion_status,
        language_code=session.language_code,
        started_at=session.started_at,
        completed_at=session.completed_at,
        synced_at=session.synced_at,
    )


@router.post("/scores", status_code=status.HTTP_201_CREATED)
def record_game_score(
    payload: GameScoreCreate,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    patient = _resolve_patient(db, current_user, payload.patient_id)
    gs = db.query(GameSession).filter(GameSession.id == payload.session_id, GameSession.patient_id == patient.id).first()
    if not gs:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Game session not found.")

    score = GameScore(
        session_id=gs.id,
        patient_id=patient.id,
        game_slug=payload.game_slug,
        score=payload.score,
        accuracy=payload.accuracy,
        attempts=payload.attempts,
    )
    db.add(score)
    db.commit()
    db.refresh(score)
    return {"id": score.id, "session_id": score.session_id, "score": score.score}


@router.get("/sessions/history", response_model=List[GameSessionOut])
def list_game_sessions(
    patient_id: Optional[str] = Query(default=None),
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    patient = _resolve_patient(db, current_user, patient_id)
    sessions = (
        db.query(GameSession)
        .filter(GameSession.patient_id == patient.id)
        .order_by(GameSession.started_at.desc())
        .limit(100)
        .all()
    )
    games_map = {g.id: g.slug for g in db.query(Game).all()}
    return [
        GameSessionOut(
            id=s.id,
            patient_id=s.patient_id,
            game_slug=games_map.get(s.game_id, "unknown"),
            difficulty=s.difficulty,
            duration_seconds=s.duration_seconds,
            attempts=s.attempts,
            accuracy=s.accuracy,
            score=s.score,
            max_score=s.max_score,
            completion_status=s.completion_status,
            language_code=s.language_code,
            started_at=s.started_at,
            completed_at=s.completed_at,
            synced_at=s.synced_at,
        )
        for s in sessions
    ]
