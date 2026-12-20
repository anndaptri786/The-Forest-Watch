"""Ranger directory — used by the admin dispatch creation sheet."""

from fastapi import APIRouter, Depends

from app.schemas import RangerProfile
from app.services import auth, dispatch as dispatch_service

router = APIRouter(prefix="/api/v1/rangers", tags=["rangers"])


@router.get("", response_model=list[RangerProfile])
def list_rangers(
    ranger: dict = Depends(auth.require_role("admin", "operator")),
) -> list[RangerProfile]:
    """Field rangers only; admin accounts are not assignable."""
    return [auth.to_profile(item) for item in dispatch_service.ranger_directory()]
