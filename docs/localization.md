# North Eastern Region (NER) Localization Strategy

## Configurable Language & Content Packs
Instead of hardcoding UI strings or stereotyping NER cultures, SmritiNER decouples:
- **UI Strings & Metadata**: `mobile/assets/lang/<code >.json` (`language_code`, `display_name`, `coverage`, `audio_asset`, `content_pack`)
- **Word Puzzle Packs**: `mobile/assets/content/word_packs.json`
- **Visual & Recall Content**: `mobile/assets/content/memory_items.json`, `mobile/assets/content/recall_items.json`
- **Backend Registry**: `GET /api/localization/packs`

## Current Coverage (Honest Prototype Status)
- **English (`en`)**: Full UI + starter vocabulary/object packs.
- **Assamese (`as`)**: Starter pack (`coverage: "starter_pack"`) covering core navigation, reminders, and sample vocabulary.
- **Bengali (`bn`)**: Starter pack (`coverage: "starter_pack"`).
- **Manipuri / Meitei (`mni`)**: Starter pack (`coverage: "starter_pack"`).
- **Additional NER Languages (Khasi, Mizo, Nagamese, Bodo, Garo, etc.)**: Can be added by dropping new JSON language & word packs into `assets/lang/` and `assets/content/` without modifying application logic.
