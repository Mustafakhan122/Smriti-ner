"""Safe, explainable Dynamic Difficulty Adjustment (DDA) & Contextual Bandit interface."""

from dataclasses import dataclass
from typing import Dict, List, Optional, Protocol, Tuple

from sqlalchemy.orm import Session

from app.database.models import BaselineProfile, DDAConfig, GameSession, Patient

DIFFICULTY_ORDER = ["BEGINNER", "INTERMEDIATE", "ADVANCED"]

PROFILE_DEFAULTS: Dict[str, Dict[str, int]] = {
    "BEGINNER": {
        "grid_rows": 2,
        "grid_cols": 2,
        "item_count": 3,
        "time_limit_sec": 60,
        "choices_count": 3,
        "distractors_count": 2,
        "rounds": 4,
        "sequence_length": 3,
    },
    "INTERMEDIATE": {
        "grid_rows": 3,
        "grid_cols": 4,
        "item_count": 6,
        "time_limit_sec": 45,
        "choices_count": 4,
        "distractors_count": 3,
        "rounds": 5,
        "sequence_length": 4,
    },
    "ADVANCED": {
        "grid_rows": 4,
        "grid_cols": 4,
        "item_count": 8,
        "time_limit_sec": 30,
        "choices_count": 4,
        "distractors_count": 4,
        "rounds": 6,
        "sequence_length": 5,
    },
}


@dataclass
class BanditContext:
    recent_accuracy: float
    recent_score: float
    session_duration: int
    current_difficulty: str
    game_type: str
    number_of_recent_sessions: int


@dataclass
class BanditDecision:
    recommended_difficulty: str
    recommended_game: str
    policy_name: str
    explanation: str


class DifficultyPolicy(Protocol):
    """Replaceable interface so a trained Contextual Bandit model can be swapped in later."""

    def select_action(self, ctx: BanditContext, available_games: List[str]) -> BanditDecision: ...


class SafeRuleBasedPolicy:
    """Gradual, explainable rule-based DDA policy (never abrupt, non-diagnostic)."""

    def select_action(self, ctx: BanditContext, available_games: List[str]) -> BanditDecision:
        current_idx = (
            DIFFICULTY_ORDER.index(ctx.current_difficulty)
            if ctx.current_difficulty in DIFFICULTY_ORDER
            else 0
        )

        if ctx.number_of_recent_sessions < 2:
            new_idx = current_idx
            reason = (
                f"Kept difficulty at {DIFFICULTY_ORDER[new_idx]} because fewer than 2 recent "
                f"sessions were completed for gradual adjustment."
            )
        elif ctx.recent_accuracy > 85.0:
            new_idx = min(current_idx + 1, len(DIFFICULTY_ORDER) - 1)
            if new_idx > current_idx:
                reason = (
                    f"Recent accuracy ({ctx.recent_accuracy:.1f}%) exceeded 85%; gradually "
                    f"stepped difficulty from {DIFFICULTY_ORDER[current_idx]} to {DIFFICULTY_ORDER[new_idx]}."
                )
            else:
                reason = (
                    f"Recent accuracy ({ctx.recent_accuracy:.1f}%) exceeded 85%; maintained "
                    f"maximum preset {DIFFICULTY_ORDER[new_idx]}."
                )
        elif ctx.recent_accuracy < 50.0:
            new_idx = max(current_idx - 1, 0)
            if new_idx < current_idx:
                reason = (
                    f"Recent accuracy ({ctx.recent_accuracy:.1f}%) was below 50%; gently "
                    f"lowered difficulty from {DIFFICULTY_ORDER[current_idx]} to {DIFFICULTY_ORDER[new_idx]}."
                )
            else:
                reason = (
                    f"Recent accuracy ({ctx.recent_accuracy:.1f}%) was below 50%; kept "
                    f"comfort preset {DIFFICULTY_ORDER[new_idx]}."
                )
        else:
            new_idx = current_idx
            reason = (
                f"Recent accuracy ({ctx.recent_accuracy:.1f}%) is within the balanced 50%-85% band; "
                f"maintained {DIFFICULTY_ORDER[new_idx]}."
            )

        # Rotate safely among core games if user has been repeating one game, keeping familiarity
        recommended_game = ctx.game_type
        if ctx.recent_accuracy >= 70.0 and available_games:
            idx = available_games.index(ctx.game_type) if ctx.game_type in available_games else 0
            recommended_game = available_games[(idx + 1) % len(available_games)]

        return BanditDecision(
            recommended_difficulty=DIFFICULTY_ORDER[new_idx],
            recommended_game=recommended_game,
            policy_name="safe_rule_based_v1",
            explanation=reason,
        )


DEFAULT_POLICY = SafeRuleBasedPolicy()


def get_or_create_dda_config(db: Session, patient: Patient, game_slug: str) -> DDAConfig:
    """Fetch existing DDA config for (patient, game) or initialize from baseline profile."""
    cfg = (
        db.query(DDAConfig)
        .filter(DDAConfig.patient_id == patient.id, DDAConfig.game_slug == game_slug)
        .first()
    )
    if cfg:
        return cfg

    baseline_name = "BEGINNER"
    if patient.baseline_profile_id:
        bp = db.query(BaselineProfile).filter(BaselineProfile.id == patient.baseline_profile_id).first()
        if bp and bp.name in PROFILE_DEFAULTS:
            baseline_name = bp.name

    defaults = PROFILE_DEFAULTS[baseline_name]
    cfg = DDAConfig(
        patient_id=patient.id,
        game_slug=game_slug,
        current_difficulty=baseline_name,
        last_reason=f"Initialized from {baseline_name} baseline profile",
        **defaults,
    )
    db.add(cfg)
    db.commit()
    db.refresh(cfg)
    return cfg


def apply_dda_from_recent_sessions(
    db: Session,
    patient: Patient,
    game_slug: str,
    policy: DifficultyPolicy = DEFAULT_POLICY,
) -> Tuple[DDAConfig, BanditDecision]:
    """Evaluate recent sessions for a patient+game and update DDA parameters smoothly."""
    cfg = get_or_create_dda_config(db, patient, game_slug)
    recent_sessions = (
        db.query(GameSession)
        .join(GameSession.game)
        .filter(GameSession.patient_id == patient.id)
        .order_by(GameSession.started_at.desc())
        .limit(5)
        .all()
    )

    game_sessions = [s for s in recent_sessions if s.game and s.game.slug == game_slug][:3]
    if not game_sessions:
        decision = BanditDecision(
            recommended_difficulty=cfg.current_difficulty,
            recommended_game=game_slug,
            policy_name="safe_rule_based_v1",
            explanation="No recent sessions yet; using baseline profile settings.",
        )
        return cfg, decision

    avg_acc = sum(s.accuracy for s in game_sessions) / len(game_sessions)
    avg_score = sum(s.score for s in game_sessions) / len(game_sessions)
    avg_dur = int(sum(s.duration_seconds for s in game_sessions) / len(game_sessions))

    ctx = BanditContext(
        recent_accuracy=avg_acc,
        recent_score=avg_score,
        session_duration=avg_dur,
        current_difficulty=cfg.current_difficulty,
        game_type=game_slug,
        number_of_recent_sessions=len(game_sessions),
    )
    decision = policy.select_action(
        ctx, ["word_puzzle", "family_guess", "memory_match", "auditory_recall"]
    )

    defaults = PROFILE_DEFAULTS[decision.recommended_difficulty]
    cfg.current_difficulty = decision.recommended_difficulty
    cfg.grid_rows = defaults["grid_rows"]
    cfg.grid_cols = defaults["grid_cols"]
    cfg.item_count = defaults["item_count"]
    cfg.time_limit_sec = defaults["time_limit_sec"]
    cfg.choices_count = defaults["choices_count"]
    cfg.distractors_count = defaults["distractors_count"]
    cfg.rounds = defaults["rounds"]
    cfg.sequence_length = defaults["sequence_length"]
    cfg.last_reason = decision.explanation[:255]
    db.commit()
    db.refresh(cfg)
    return cfg, decision
