"""Offline-first batch synchronization schemas."""

from datetime import datetime
from typing import Any, Dict, List, Literal, Optional

from pydantic import BaseModel, Field


class SyncRecordItem(BaseModel):
    client_id: str = Field(min_length=1, max_length=64)
    type: Literal[
        "game_session",
        "game_score",
        "medicine",
        "medicine_log",
        "task",
        "task_log",
        "family_member",
    ]
    timestamp: datetime
    payload: Dict[str, Any]


class BatchSyncRequest(BaseModel):
    device_id: str = Field(min_length=1, max_length=100)
    patient_id: Optional[str] = None
    records: List[SyncRecordItem] = Field(default_factory=list, max_length=200)


class SyncItemResult(BaseModel):
    client_id: str
    type: str
    status: Literal["synced", "duplicate", "failed"]
    server_id: Optional[str] = None
    error: Optional[str] = None


class BatchSyncResponse(BaseModel):
    device_id: str
    processed: int
    succeeded: int
    duplicates: int
    failed: int
    results: List[SyncItemResult]
    server_time: datetime


class SyncStatusResponse(BaseModel):
    patient_id: str
    total_synced_records: int
    last_synced_at: Optional[datetime] = None
    pending_server_notifications: int = 0
