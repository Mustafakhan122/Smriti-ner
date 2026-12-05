"""Family memory dataset schemas."""

from datetime import datetime
from typing import Optional

from pydantic import BaseModel, Field


class FamilyMemberCreate(BaseModel):
    id: Optional[str] = Field(default=None, max_length=36)
    patient_id: Optional[str] = None
    name: str = Field(min_length=1, max_length=150)
    relationship_label: str = Field(min_length=1, max_length=100)
    nickname: Optional[str] = Field(default=None, max_length=100)
    pronunciation_hint: Optional[str] = Field(default=None, max_length=200)
    notes: Optional[str] = Field(default=None, max_length=1000)


class FamilyMemberUpdate(BaseModel):
    name: Optional[str] = Field(default=None, min_length=1, max_length=150)
    relationship_label: Optional[str] = Field(default=None, min_length=1, max_length=100)
    nickname: Optional[str] = Field(default=None, max_length=100)
    pronunciation_hint: Optional[str] = Field(default=None, max_length=200)
    notes: Optional[str] = Field(default=None, max_length=1000)


class FamilyMemberOut(BaseModel):
    id: str
    patient_id: str
    name: str
    relationship_label: str
    nickname: Optional[str] = None
    photo_url: Optional[str] = None
    voice_note_url: Optional[str] = None
    pronunciation_hint: Optional[str] = None
    notes: Optional[str] = None
    is_verified: bool
    created_at: datetime
    updated_at: datetime
