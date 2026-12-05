# Dynamic Difficulty Adjustment (DDA) & Contextual Bandit Design

## Non-Diagnostic Baseline Profiles
- `BEGINNER`: 2x2 grid, 3 items, 60s timer, 3 choices, 4 rounds, 3-item sequence
- `INTERMEDIATE`: 3x4 grid, 6 items, 45s timer, 4 choices, 5 rounds, 4-item sequence
- `ADVANCED`: 4x4 grid, 8 items, 30s timer, 4 choices, 6 rounds, 5-item sequence

## Safe Gradual Policy
Implemented identically on backend (`backend/app/services/dda_service.py`) and mobile (`mobile/lib/services/dda_service.dart`):
- Requires at least 2 recent sessions before adjusting.
- `recent_accuracy > 85%` -> step up by at most **one** preset level.
- `recent_accuracy < 50%` -> gently lower by at most **one** preset level.
- `50% <= recent_accuracy <= 85%` -> keep current difficulty stable.
- Every decision records an explainable `last_reason` string.

## Extensibility for Contextual Bandits & Future Deep Learning
`DifficultyPolicy` is a Python `Protocol` accepting `BanditContext(recent_accuracy, recent_score, session_duration, current_difficulty, game_type, number_of_recent_sessions)`. A trained Contextual Bandit (or future consented/validated PyTorch/TensorFlow model) can replace `SafeRuleBasedPolicy` without changing game or API code. No clinical prediction model is claimed or shipped in this prototype.
