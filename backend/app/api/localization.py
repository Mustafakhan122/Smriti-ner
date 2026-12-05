"""Configurable NER language pack endpoints."""

from fastapi import APIRouter, HTTPException, status

router = APIRouter(prefix="/api/localization", tags=["localization"])

LANGUAGE_PACKS = {
    "en": {
        "language_code": "en",
        "display_name": "English",
        "coverage": "full",
        "audio_asset": "tts:en-IN",
        "content_pack": "ner_general_en",
    },
    "as": {
        "language_code": "as",
        "display_name": "অসমীয়া (Assamese)",
        "coverage": "starter_pack",
        "audio_asset": "tts:as-IN",
        "content_pack": "ner_assamese_starter",
    },
    "bn": {
        "language_code": "bn",
        "display_name": "বাংলা (Bengali)",
        "coverage": "starter_pack",
        "audio_asset": "tts:bn-IN",
        "content_pack": "ner_bengali_starter",
    },
    "mni": {
        "language_code": "mni",
        "display_name": "মৈতৈলোন্ (Manipuri)",
        "coverage": "starter_pack",
        "audio_asset": "tts:mni-IN",
        "content_pack": "ner_manipuri_starter",
    },
}


@router.get("/packs")
def list_language_packs():
    return {"packs": list(LANGUAGE_PACKS.values())}


@router.get("/packs/{language_code}")
def get_language_pack(language_code: str):
    pack = LANGUAGE_PACKS.get(language_code)
    if not pack:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Language pack not found.")
    return pack
