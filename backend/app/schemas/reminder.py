"""Medicine and Task reminder schemas (strictly separated modules)."""

from datetime import datetime
from typing import Literal, Optional

from pydantic import BaseModel, Field


class MedicineCreate(BaseModel):
    id: Optional[str] = Field(default=None, max_length=36)
    patient_id: Optional[str] = None
    name: str = Field(min_length=1, max_length=150)
    dosage_text: str = Field(min_length=1, max_length=120)
    schedule_time: str = Field(pattern=r"^\d{2}:\d{2}$")
    frequency: str = Field(default="daily", max_length=64)
    start_date: Optional[str] = Field(default=None, max_length=32)
    end_date: Optional[str] = Field(default=None, max_length=32)
    instructions: Optional[str] = Field(default=None, max_length=500)


class MedicineUpdate(BaseModel):
    name: Optional[str] = Field(default=None, min_length=1, max_length=150)
    dosage_text: Optional[str] = Field(default=None, min_length=1, max_length=120)
    schedule_time: Optional[str] = Field(default=None, pattern=r"^\d{2}:\d{2}$")
    frequency: Optional[str] = Field(default=None, max_length=64)
    start_date: Optional[str] = Field(default=None, max_length=32)
    end_date: Optional[str] = Field(default=None, max_length=32)
    instructions: Optional[str] = Field(default=None, max_length=500)
    is_active: Optional[bool] = None


class MedicineLogRequest(BaseModel):
    status: Literal["completed", "missed", "snoozed", "pending"]
    scheduled_for: Optional[datetime] = None


class MedicineOut(BaseModel):
    id: str
    patient_id: str
    name: str
    dosage_text: str
    schedule_time: str
    frequency: str
    start_date: Optional[str] = None
    end_date: Optional[str] = None
    instructions: Optional[str] = None
    is_active: bool
    today_status: str = "pending"
    created_at: datetime
    updated_at: datetime


class TaskCreate(BaseModel):
    id: Optional[str] = Field(default=None, max_length=36)
    patient_id: Optional[str] = None
    title: str = Field(min_length=1, max_length=150)
    task_date: str = Field(min_length=4, max_length=32)
    task_time: str = Field(pattern=r"^\d{2}:\d{2}$")
    repeat_frequency: str = Field(default="daily", max_length=64)
    description: Optional[str] = Field(default=None, max_length=500)
    status: Literal["completed", "missed", "snoozed", "pending"] = "pending"


class TaskUpdate(BaseModel):
    title: Optional[str] = Field(default=None, min_length=1, max_length=150)
    task_date: Optional[str] = Field(default=None, min_length=4, max_length=32)
    task_time: Optional[str] = Field(default=None, pattern=r"^\d{2}:\d{2}$")
    repeat_frequency: Optional[str] = Field(default=None, max_length=64)
    description: Optional[str] = Field(default=None, max_length=500)
    status: Optional[Literal["completed", "missed", "snoozed", "pending"]] = None


class TaskOut(BaseModel):
    id: str
    patient_id: str
    title: str
    task_date: str
    task_time: str
    repeat_frequency: str
    description: Optional[str] = None
    status: str
    created_at: datetime
    updated_at: datetime
