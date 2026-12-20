"""Pengelolaan akun oleh admin Pusdalops (superuser).

Admin utama tidak dapat ditambah, dinonaktifkan, diubah perannya, atau
di-reset PIN-nya lewat API — pemulihan lewat seed/CLI.
"""

from fastapi import APIRouter, Depends, HTTPException, Query, status

from app.schemas import (
    AccountCreateRequest,
    AccountResponse,
    AccountUpdateRequest,
    MessageResponse,
    ResetPinRequest,
)
from app.services import accounts, auth

router = APIRouter(prefix="/api/v1/accounts", tags=["accounts"])


def _actor(ranger: dict) -> str:
    return str(ranger.get("account_id") or ranger.get("ranger_id") or "admin")


def _raise(error: accounts.AccountError) -> None:
    raise HTTPException(status_code=error.status_code, detail=error.message) from error


@router.get("", response_model=list[AccountResponse])
def list_accounts(
    status_filter: str | None = Query(None, alias="status"),
    ranger: dict = Depends(auth.require_role("admin")),
) -> list[AccountResponse]:
    return [
        AccountResponse(**item)
        for item in accounts.list_accounts_public(status_filter)
    ]


@router.post(
    "", response_model=AccountResponse, status_code=status.HTTP_201_CREATED
)
def create_account(
    payload: AccountCreateRequest,
    ranger: dict = Depends(auth.require_role("admin")),
) -> AccountResponse:
    try:
        record = accounts.create_account_admin(
            actor=_actor(ranger),
            badge_id=payload.badge_id,
            full_name=payload.full_name,
            squad_number=payload.squad_number,
            base_camp=payload.base_camp,
            role=payload.role,
            pin=payload.pin,
        )
    except accounts.AccountError as error:
        _raise(error)
    return AccountResponse(**accounts.public_account(record))


@router.post("/{account_id}/approve", response_model=AccountResponse)
def approve_account(
    account_id: str,
    ranger: dict = Depends(auth.require_role("admin")),
) -> AccountResponse:
    try:
        record = accounts.approve(account_id, _actor(ranger))
    except accounts.AccountError as error:
        _raise(error)
    return AccountResponse(**accounts.public_account(record))


@router.post("/{account_id}/reject", response_model=AccountResponse)
def reject_account(
    account_id: str,
    ranger: dict = Depends(auth.require_role("admin")),
) -> AccountResponse:
    try:
        record = accounts.reject(account_id, _actor(ranger))
    except accounts.AccountError as error:
        _raise(error)
    return AccountResponse(**accounts.public_account(record))


@router.post("/{account_id}/deactivate", response_model=AccountResponse)
def deactivate_account(
    account_id: str,
    ranger: dict = Depends(auth.require_role("admin")),
) -> AccountResponse:
    try:
        record = accounts.deactivate(account_id, _actor(ranger))
    except accounts.AccountError as error:
        _raise(error)
    return AccountResponse(**accounts.public_account(record))


@router.post("/{account_id}/reset-pin", response_model=MessageResponse)
def reset_account_pin(
    account_id: str,
    payload: ResetPinRequest,
    ranger: dict = Depends(auth.require_role("admin")),
) -> MessageResponse:
    try:
        accounts.reset_pin(account_id, payload.pin, _actor(ranger))
    except accounts.AccountError as error:
        _raise(error)
    return MessageResponse(message=f"PIN {account_id} berhasil direset.")


@router.patch("/{account_id}", response_model=AccountResponse)
def update_account_role(
    account_id: str,
    payload: AccountUpdateRequest,
    ranger: dict = Depends(auth.require_role("admin")),
) -> AccountResponse:
    try:
        record = accounts.change_role(account_id, payload.role, _actor(ranger))
    except accounts.AccountError as error:
        _raise(error)
    return AccountResponse(**accounts.public_account(record))
