"""Authentication and registration Pydantic schemas."""

from typing import Literal, Optional

from pydantic import BaseModel, Field, model_validator


class RegisterRequest(BaseModel):
    role: Literal["patient", "caretaker"]
    full_name: str = Field(min_length=2, max_length=150)
    email: Optional[str] = Field(default=None, max_length=255)
    phone: Optional[str] = Field(default=None, max_length=32)
    password: str = Field(min_length=6, max_length=128)
    pin: Optional[str] = Field(default=None, pattern=r"^\d{4,6}$")
    preferred_language: str = Field(default="en", max_length=16)

    # Patient-specific fields
    age: Optional[int] = Field(default=None, ge=1, le=125)
    date_of_birth: Optional[str] = Field(default=None, max_length=32)
    gender: Optional[str] = Field(default=None, max_length=32)
    baseline_profile: Literal["BEGINNER", "INTERMEDIATE", "ADVANCED"] = "BEGINNER"
    caretaker_link_email_or_phone: Optional[str] = Field(default=None, max_length=255)

    # Caretaker-specific fields
    organization: Optional[str] = Field(default=None, max_length=200)
    worker_role: Optional[str] = Field(default=None, max_length=100)
    patient_link_code: Optional[str] = Field(default=None, max_length=16)

    @model_validator(mode="after")
    def validate_contact(self) -> "RegisterRequest":
        if not self.email and not self.phone:
            raise ValueError("Either email or phone is required.")
        return self


class LoginRequest(BaseModel):
    identifier: str = Field(min_length=3, max_length=255)  # email or phone
    password: Optional[str] = Field(default=None, min_length=1, max_length=128)
    pin: Optional[str] = Field(default=None, pattern=r"^\d{4,6}$")

    @model_validator(mode="after")
    def validate_secret(self) -> "LoginRequest":
        if not self.password and not self.pin:
            raise ValueError("Password or PIN is required.")
        return self


class RefreshRequest(BaseModel):
    refresh_token: str = Field(min_length=10)


class LogoutRequest(BaseModel):
    refresh_token: Optional[str] = None


class UserSummary(BaseModel):
    id: str
    role: str
    full_name: str
    email: Optional[str] = None
    phone: Optional[str] = None
    preferred_language: str
    patient_id: Optional[str] = None
    patient_link_code: Optional[str] = None
    caretaker_id: Optional[str] = None


class TokenResponse(BaseModel):
    access_token: str
    refresh_token: str
    token_type: str = "bearer"
    expires_in: int
    user: UserSummary
