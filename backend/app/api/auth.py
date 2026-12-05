"""Authentication endpoints: register, login, refresh, logout, and profile."""

import logging
import secrets
from datetime import datetime, timedelta, timezone

import jwt
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.api.deps import get_current_user
from app.config import get_settings
from app.database.bootstrap import ensure_reference_data
from app.database.connection import get_db
from app.database.models import (
    BaselineProfile,
    Caretaker,
    CaretakerPatient,
    Patient,
    RefreshToken,
    User,
)
from app.repositories.user_repo import (
    get_caretaker_for_user,
    get_patient_for_user,
    get_role_by_name,
    get_user_by_identifier,
    record_audit_log,
)
from app.schemas.auth import (
    LoginRequest,
    LogoutRequest,
    RefreshRequest,
    RegisterRequest,
    TokenResponse,
    UserSummary,
)
from app.utils.security import (
    create_access_token,
    create_refresh_token,
    decode_token,
    hash_secret,
    hash_token,
    verify_secret,
)

router = APIRouter(prefix="/api/auth", tags=["auth"])
logger = logging.getLogger("smriti.auth")


def _generate_link_code(db: Session) -> str:
    for _ in range(10):
        code = f"SMR-{secrets.token_hex(3).upper()}"
        if not db.query(Patient).filter(Patient.link_code == code).first():
            return code
    return f"SMR-{secrets.token_hex(4).upper()}"


def _issue_tokens(db: Session, user: User) -> TokenResponse:
    settings = get_settings()
    role_name = user.role.name
    access = create_access_token(user.id, role_name)
    refresh = create_refresh_token(user.id, role_name)

    db.add(
        RefreshToken(
            user_id=user.id,
            token_hash=hash_token(refresh),
            expires_at=datetime.now(timezone.utc) + timedelta(days=settings.refresh_token_expire_days),
        )
    )
    db.commit()

    patient = get_patient_for_user(db, user) if role_name == "patient" else None
    caretaker = get_caretaker_for_user(db, user) if role_name == "caretaker" else None

    return TokenResponse(
        access_token=access,
        refresh_token=refresh,
        expires_in=settings.access_token_expire_minutes * 60,
        user=UserSummary(
            id=user.id,
            role=role_name,
            full_name=user.full_name,
            email=user.email,
            phone=user.phone,
            preferred_language=user.preferred_language,
            patient_id=patient.id if patient else None,
            patient_link_code=patient.link_code if patient else None,
            caretaker_id=caretaker.id if caretaker else None,
        ),
    )


@router.post("/register", response_model=TokenResponse, status_code=status.HTTP_201_CREATED)
def register(payload: RegisterRequest, db: Session = Depends(get_db)):
    """Register a patient or caretaker account with role-specific profiles."""
    ensure_reference_data(db)

    if payload.email and db.query(User).filter(User.email == payload.email.strip()).first():
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Email is already registered.")
    if payload.phone and db.query(User).filter(User.phone == payload.phone.strip()).first():
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Phone number is already registered.")

    role = get_role_by_name(db, payload.role)
    if not role:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Unsupported role.")

    user = User(
        role_id=role.id,
        full_name=payload.full_name.strip(),
        email=payload.email.strip() if payload.email else None,
        phone=payload.phone.strip() if payload.phone else None,
        password_hash=hash_secret(payload.password),
        pin_hash=hash_secret(payload.pin) if payload.pin else None,
        preferred_language=payload.preferred_language,
    )
    db.add(user)
    db.flush()

    if payload.role == "patient":
        bp = db.query(BaselineProfile).filter(BaselineProfile.name == payload.baseline_profile).first()
        patient = Patient(
            user_id=user.id,
            age=payload.age,
            date_of_birth=payload.date_of_birth,
            gender=payload.gender,
            preferred_language=payload.preferred_language,
            link_code=_generate_link_code(db),
            baseline_profile_id=bp.id if bp else None,
            last_active_at=datetime.now(timezone.utc),
        )
        db.add(patient)
        db.flush()

        # Optional caretaker link by caretaker email/phone
        if payload.caretaker_link_email_or_phone:
            ct_user = get_user_by_identifier(db, payload.caretaker_link_email_or_phone)
            if ct_user and ct_user.caretaker_profile:
                db.add(
                    CaretakerPatient(
                        caretaker_id=ct_user.caretaker_profile.id,
                        patient_id=patient.id,
                        relationship_note="Linked during signup",
                    )
                )
    else:
        caretaker = Caretaker(
            user_id=user.id,
            organization=payload.organization,
            worker_role=payload.worker_role,
        )
        db.add(caretaker)
        db.flush()
        if payload.patient_link_code:
            target_patient = (
                db.query(Patient).filter(Patient.link_code == payload.patient_link_code.strip().upper()).first()
            )
            if target_patient:
                db.add(
                    CaretakerPatient(
                        caretaker_id=caretaker.id,
                        patient_id=target_patient.id,
                        relationship_note="Linked during signup",
                    )
                )

    db.commit()
    db.refresh(user)
    record_audit_log(
        db,
        actor_user_id=user.id,
        actor_role=payload.role,
        action="user_registered",
        resource_type="user",
        resource_id=user.id,
    )
    logger.info("User registered", extra={"extra_fields": {"user_id": user.id, "role": payload.role}})
    return _issue_tokens(db, user)


@router.post("/login", response_model=TokenResponse)
def login(payload: LoginRequest, db: Session = Depends(get_db)):
    """Authenticate via password or elderly simplified PIN."""
    user = get_user_by_identifier(db, payload.identifier)
    if not user or not user.is_active:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid credentials.")

    verified = False
    if payload.password:
        verified = verify_secret(payload.password, user.password_hash)
    elif payload.pin and user.pin_hash:
        verified = verify_secret(payload.pin, user.pin_hash)

    if not verified:
        record_audit_log(
            db,
            actor_user_id=user.id,
            actor_role=user.role.name if user.role else None,
            action="login_failed",
            resource_type="user",
            resource_id=user.id,
            outcome="denied",
        )
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid credentials.")

    record_audit_log(
        db,
        actor_user_id=user.id,
        actor_role=user.role.name,
        action="login_success",
        resource_type="user",
        resource_id=user.id,
    )
    logger.info("User authenticated", extra={"extra_fields": {"user_id": user.id, "role": user.role.name}})
    return _issue_tokens(db, user)


@router.post("/refresh", response_model=TokenResponse)
def refresh_token(payload: RefreshRequest, db: Session = Depends(get_db)):
    """Rotate refresh token and issue a fresh access/refresh pair."""
    try:
        decoded = decode_token(payload.refresh_token)
    except jwt.PyJWTError:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid refresh token.")

    if decoded.get("type") != "refresh":
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid token type.")

    tok_hash = hash_token(payload.refresh_token)
    stored = (
        db.query(RefreshToken)
        .filter(RefreshToken.token_hash == tok_hash, RefreshToken.revoked == False)  # noqa: E712
        .first()
    )
    if not stored:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Refresh token revoked or unknown.")

    stored.revoked = True
    user = db.query(User).filter(User.id == stored.user_id, User.is_active == True).first()  # noqa: E712
    if not user:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="User not found.")
    db.commit()
    return _issue_tokens(db, user)


@router.post("/logout")
def logout(
    payload: LogoutRequest,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """Revoke provided refresh token or all refresh tokens for current user."""
    if payload.refresh_token:
        tok_hash = hash_token(payload.refresh_token)
        db.query(RefreshToken).filter(
            RefreshToken.user_id == current_user.id,
            RefreshToken.token_hash == tok_hash,
        ).update({"revoked": True})
    else:
        db.query(RefreshToken).filter(RefreshToken.user_id == current_user.id).update({"revoked": True})
    db.commit()
    record_audit_log(
        db,
        actor_user_id=current_user.id,
        actor_role=current_user.role.name,
        action="logout",
        resource_type="user",
        resource_id=current_user.id,
    )
    return {"message": "Signed out safely."}


@router.get("/me", response_model=UserSummary)
def get_me(current_user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    role_name = current_user.role.name
    patient = get_patient_for_user(db, current_user) if role_name == "patient" else None
    caretaker = get_caretaker_for_user(db, current_user) if role_name == "caretaker" else None
    return UserSummary(
        id=current_user.id,
        role=role_name,
        full_name=current_user.full_name,
        email=current_user.email,
        phone=current_user.phone,
        preferred_language=current_user.preferred_language,
        patient_id=patient.id if patient else None,
        patient_link_code=patient.link_code if patient else None,
        caretaker_id=caretaker.id if caretaker else None,
    )
