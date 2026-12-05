"""Secure private file storage with MIME and size validation."""

import uuid
from pathlib import Path
from typing import Set

from fastapi import HTTPException, UploadFile, status

from app.config import get_settings

ALLOWED_IMAGE_MIME_TYPES: Set[str] = {"image/jpeg", "image/png", "image/webp"}
ALLOWED_AUDIO_MIME_TYPES: Set[str] = {"audio/mpeg", "audio/mp4", "audio/wav", "audio/ogg", "audio/aac"}

MIME_EXTENSIONS = {
    "image/jpeg": ".jpg",
    "image/png": ".png",
    "image/webp": ".webp",
    "audio/mpeg": ".mp3",
    "audio/mp4": ".m4a",
    "audio/wav": ".wav",
    "audio/ogg": ".ogg",
    "audio/aac": ".aac",
}


async def save_private_upload(
    file: UploadFile,
    *,
    patient_id: str,
    kind: str,  # "photo" or "voice"
) -> str:
    """Validate MIME type and size, and write under private per-patient directory."""
    settings = get_settings()
    allowed = ALLOWED_IMAGE_MIME_TYPES if kind == "photo" else ALLOWED_AUDIO_MIME_TYPES
    content_type = (file.content_type or "").lower()
    if content_type not in allowed:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Unsupported file type '{content_type}'. Allowed: {sorted(allowed)}",
        )

    data = await file.read()
    if not data:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Uploaded file is empty.")
    if len(data) > settings.max_upload_bytes:
        raise HTTPException(
            status_code=status.HTTP_413_REQUEST_ENTITY_TOO_LARGE,
            detail=f"File exceeds maximum size of {settings.max_upload_bytes} bytes.",
        )

    ext = MIME_EXTENSIONS[content_type]
    target_dir = settings.upload_path / "patients" / patient_id / kind
    target_dir.mkdir(parents=True, exist_ok=True)
    filename = f"{uuid.uuid4()}{ext}"
    full_path = target_dir / filename
    full_path.write_bytes(data)
    return str(Path("patients") / patient_id / kind / filename).replace("\\", "/")


def resolve_private_file(relative_path: str) -> Path:
    """Safely resolve a stored relative upload path without directory traversal."""
    settings = get_settings()
    base = settings.upload_path.resolve()
    target = (base / relative_path).resolve()
    if base not in target.parents and target != base:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Invalid file path.")
    if not target.exists() or not target.is_file():
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Media file not found.")
    return target
