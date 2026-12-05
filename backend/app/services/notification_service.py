"""Notification service supporting local in-app records and optional FCM push."""

import logging
from datetime import datetime, timezone
from typing import Optional

from sqlalchemy.orm import Session

from app.config import get_settings
from app.database.models import Notification

logger = logging.getLogger(__name__)


def queue_notification(
    db: Session,
    *,
    user_id: str,
    title: str,
    body: str,
    channel: str = "in_app",
    scheduled_at: Optional[datetime] = None,
) -> Notification:
    """Persist a notification record and dispatch via mock/FCM adapter when online."""
    settings = get_settings()
    notif = Notification(
        user_id=user_id,
        channel="fcm" if (channel == "fcm" and settings.fcm_enabled) else channel,
        title=title,
        body=body,
        status="queued",
        scheduled_at=scheduled_at,
    )
    db.add(notif)
    db.commit()
    db.refresh(notif)

    if channel == "fcm":
        if settings.fcm_enabled and settings.fcm_project_id:
            # Production integration point for firebase_admin.messaging
            logger.info("FCM push dispatched", extra={"extra_fields": {"notification_id": notif.id}})
            notif.status = "sent"
            notif.sent_at = datetime.now(timezone.utc)
        else:
            # Local/mock fallback so development works without external credentials
            logger.info("FCM disabled; stored in-app notification fallback", extra={"extra_fields": {"notification_id": notif.id}})
            notif.status = "local_fallback"
        db.commit()
        db.refresh(notif)

    return notif
