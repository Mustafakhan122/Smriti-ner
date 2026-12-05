"""Non-diagnostic caregiver alert schemas."""

from datetime import datetime
from typing import Optional

from pydantic import BaseModel


class AlertOut(BaseModel):
    id: str
    patient_id: str
    patient_name: str
    alert_type: str
    severity: str
    title: str
    message: str
    rule_code: Optional[str] = None
    is_resolved: bool
    created_at: datetime
    resolved_at: Optional[datetime] = None
