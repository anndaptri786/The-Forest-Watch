"""Authentication endpoints — login, pendaftaran, dan profil aktif."""

from fastapi import APIRouter, Depends, HTTPException, status

from app.schemas import (
    AccountResponse,
    LoginRequest,
    RangerProfile,
    RegisterRequest,
    TokenResponse,
)
from app.services import accounts, auth

router = APIRouter(prefix="/api/v1/auth", tags=["auth"])


@router.post("/login", response_model=TokenResponse)
def login(payload: LoginRequest) -> TokenResponse:
    ranger, code, message = auth.authenticate(payload.badge_id, payload.pin)
    if ranger is None:
        raise HTTPException(status_code=code, detail=message)
    token, expires_in = auth.create_access_token(ranger)
    return TokenResponse(
        access_token=token,
        token_type="bearer",
        expires_in=expires_in,
        ranger=auth.to_profile(ranger),
    )


@router.post(
    "/register",
    response_model=AccountResponse,
    status_code=status.HTTP_201_CREATED,
)
def register(payload: RegisterRequest) -> AccountResponse:
    """Pendaftaran publik — akun selalu ``pending`` menunggu persetujuan admin."""
    try:
        record = accounts.register(
            badge_id=payload.badge_id,
            full_name=payload.full_name,
            squad_number=payload.squad_number,
            base_camp=payload.base_camp,
            role=payload.role,
            pin=payload.pin,
        )
    except accounts.AccountError as error:
        raise HTTPException(
            status_code=error.status_code, detail=error.message
        ) from error
    return AccountResponse(**accounts.public_account(record))


@router.get("/me", response_model=RangerProfile)
def me(ranger: dict = Depends(auth.get_current_ranger)) -> RangerProfile:
    return auth.to_profile(ranger)
