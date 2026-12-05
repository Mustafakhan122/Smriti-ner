"""Idempotent reference data bootstrap for roles, baseline profiles, and core games."""

from sqlalchemy.orm import Session

from app.database.models import BaselineProfile, Game, Role

ROLES = [
    ("patient", "Elderly patient using cognitive games and daily reminders"),
    ("caretaker", "Caregiver or community health worker monitoring assigned patients"),
]

BASELINE_PROFILES = [
    {
        "name": "BEGINNER",
        "description": "Gentle pace with small grids, longer timers, and fewer choices.",
        "default_grid_rows": 2,
        "default_grid_cols": 2,
        "default_item_count": 3,
        "default_time_limit_sec": 60,
        "default_choices_count": 3,
        "default_rounds": 4,
        "default_sequence_length": 3,
    },
    {
        "name": "INTERMEDIATE",
        "description": "Balanced pace with medium grids and moderate recall length.",
        "default_grid_rows": 3,
        "default_grid_cols": 4,
        "default_item_count": 6,
        "default_time_limit_sec": 45,
        "default_choices_count": 4,
        "default_rounds": 5,
        "default_sequence_length": 4,
    },
    {
        "name": "ADVANCED",
        "description": "Challenging pace with larger grids, shorter timers, and longer sequences.",
        "default_grid_rows": 4,
        "default_grid_cols": 4,
        "default_item_count": 8,
        "default_time_limit_sec": 30,
        "default_choices_count": 4,
        "default_rounds": 6,
        "default_sequence_length": 5,
    },
]

CORE_GAMES = [
    {
        "slug": "word_puzzle",
        "name": "Word Puzzle",
        "description": "Arrange letters or complete familiar local and everyday words.",
        "category": "language",
        "supports_offline": True,
    },
    {
        "slug": "family_guess",
        "name": "Guess My Family Member",
        "description": "Recognize verified family members from personal photos and voice hints.",
        "category": "personal_memory",
        "supports_offline": True,
    },
    {
        "slug": "memory_match",
        "name": "Memory Matching",
        "description": "Flip cards to match culturally familiar pairs at a comfortable pace.",
        "category": "visual_memory",
        "supports_offline": True,
    },
    {
        "slug": "auditory_recall",
        "name": "Object & Auditory Recall",
        "description": "Observe or listen to everyday objects and recall them after a pause.",
        "category": "recall",
        "supports_offline": True,
    },
]


def ensure_reference_data(db: Session) -> None:
    """Create missing roles, baseline profiles, and the 4 core games."""
    for role_name, desc in ROLES:
        existing = db.query(Role).filter(Role.name == role_name).first()
        if not existing:
            db.add(Role(name=role_name, description=desc))

    for profile in BASELINE_PROFILES:
        existing = db.query(BaselineProfile).filter(BaselineProfile.name == profile["name"]).first()
        if not existing:
            db.add(BaselineProfile(**profile))

    for game in CORE_GAMES:
        existing = db.query(Game).filter(Game.slug == game["slug"]).first()
        if not existing:
            db.add(Game(**game))

    db.commit()
