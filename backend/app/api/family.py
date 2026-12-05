"""Private family-memory dataset endpoints with strict ownership & authorized media streaming."""

from typing import List, Optional

from fastapi import APIRouter, Depends, File, HTTPException, Query, UploadFile, status
from fastapi.responses import FileResponse
from sqlalchemy.orm import Session

from app.api.deps import get_authorized_patient_or_403, get_current_user
from app.database.connection import get_db
from app.database.models import FamilyMember, User
from app.repositories.user_repo import get_patient_for_user, record_audit_log
from app.schemas.family import FamilyMemberCreate, FamilyMemberOut, FamilyMemberUpdate
from app.services.file_storage import resolve_private_file, save_private_upload

router = APIRouter(prefix="/api/family-members", tags=["family"])


def _to_out(member: FamilyMember) -> FamilyMemberOut:
    return FamilyMemberOut(
        id=member.id,
        patient_id=member.patient_id,
        name=member.name,
        relationship_label=member.relationship_label,
        nickname=member.nickname,
        photo_url=f"/api/family-members/{member.id}/photo" if member.photo_path else None,
        voice_note_url=f"/api/family-members/{member.id}/voice" if member.voice_note_path else None,
        pronunciation_hint=member.pronunciation_hint,
        notes=member.notes,
        is_verified=member.is_verified,
        created_at=member.created_at,
        updated_at=member.updated_at,
    )


def _resolve_target_patient_id(db: Session, current_user: User, patient_id: Optional[str]) -> str:
    if current_user.role.name == "patient":
        own = get_patient_for_user(db, current_user)
        if not own:
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Patient profile not found.")
        if patient_id and patient_id != own.id:
            raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Access denied.")
        return own.id
    return get_authorized_patient_or_403(db, current_user, patient_id).id


@router.get("", response_model=List[FamilyMemberOut])
def list_family_members(
    patient_id: Optional[str] = Query(default=None),
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    target_id = _resolve_target_patient_id(db, current_user, patient_id)
    members = (
        db.query(FamilyMember)
        .filter(FamilyMember.patient_id == target_id)
        .order_by(FamilyMember.created_at.asc())
        .all()
    )
    return [_to_out(m) for m in members]


@router.post("", response_model=FamilyMemberOut, status_code=status.HTTP_201_CREATED)
def create_family_member(
    payload: FamilyMemberCreate,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    target_id = _resolve_target_patient_id(db, current_user, payload.patient_id)
    member = FamilyMember(
        patient_id=target_id,
        name=payload.name.strip(),
        relationship_label=payload.relationship_label.strip(),
        nickname=payload.nickname,
        pronunciation_hint=payload.pronunciation_hint,
        notes=payload.notes,
        is_verified=True,
    )
    if payload.id:
        member.id = payload.id
    db.add(member)
    db.commit()
    db.refresh(member)
    record_audit_log(
        db,
        actor_user_id=current_user.id,
        actor_role=current_user.role.name,
        action="family_member_created",
        resource_type="family_member",
        resource_id=member.id,
    )
    return _to_out(member)


@router.put("/{member_id}", response_model=FamilyMemberOut)
def update_family_member(
    member_id: str,
    payload: FamilyMemberUpdate,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    member = db.query(FamilyMember).filter(FamilyMember.id == member_id).first()
    if not member:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Family member not found.")
    get_authorized_patient_or_403(db, current_user, member.patient_id)

    if payload.name is not None:
        member.name = payload.name.strip()
    if payload.relationship_label is not None:
        member.relationship_label = payload.relationship_label.strip()
    if payload.nickname is not None:
        member.nickname = payload.nickname
    if payload.pronunciation_hint is not None:
        member.pronunciation_hint = payload.pronunciation_hint
    if payload.notes is not None:
        member.notes = payload.notes

    db.commit()
    db.refresh(member)
    return _to_out(member)


@router.delete("/{member_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_family_member(
    member_id: str,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    member = db.query(FamilyMember).filter(FamilyMember.id == member_id).first()
    if not member:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Family member not found.")
    get_authorized_patient_or_403(db, current_user, member.patient_id)
    db.delete(member)
    db.commit()
    record_audit_log(
        db,
        actor_user_id=current_user.id,
        actor_role=current_user.role.name,
        action="family_member_deleted",
        resource_type="family_member",
        resource_id=member_id,
    )


@router.post("/{member_id}/photo", response_model=FamilyMemberOut)
async def upload_family_photo(
    member_id: str,
    file: UploadFile = File(...),
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    member = db.query(FamilyMember).filter(FamilyMember.id == member_id).first()
    if not member:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Family member not found.")
    get_authorized_patient_or_403(db, current_user, member.patient_id)
    rel_path = await save_private_upload(file, patient_id=member.patient_id, kind="photo")
    member.photo_path = rel_path
    db.commit()
    db.refresh(member)
    return _to_out(member)


@router.get("/{member_id}/photo")
def get_family_photo(
    member_id: str,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    member = db.query(FamilyMember).filter(FamilyMember.id == member_id).first()
    if not member or not member.photo_path:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Photo not found.")
    get_authorized_patient_or_403(db, current_user, member.patient_id)
    file_path = resolve_private_file(member.photo_path)
    return FileResponse(path=str(file_path))


@router.post("/{member_id}/voice", response_model=FamilyMemberOut)
async def upload_family_voice(
    member_id: str,
    file: UploadFile = File(...),
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    member = db.query(FamilyMember).filter(FamilyMember.id == member_id).first()
    if not member:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Family member not found.")
    get_authorized_patient_or_403(db, current_user, member.patient_id)
    rel_path = await save_private_upload(file, patient_id=member.patient_id, kind="voice")
    member.voice_note_path = rel_path
    db.commit()
    db.refresh(member)
    return _to_out(member)


@router.get("/{member_id}/voice")
def get_family_voice(
    member_id: str,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    member = db.query(FamilyMember).filter(FamilyMember.id == member_id).first()
    if not member or not member.voice_note_path:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Voice recording not found.")
    get_authorized_patient_or_403(db, current_user, member.patient_id)
    file_path = resolve_private_file(member.voice_note_path)
    return FileResponse(path=str(file_path))
