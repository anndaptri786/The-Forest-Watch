"""JWT authentication & RBAC — 3 peran (admin, operator, ranger).

Peran & status akun selalu dibaca langsung dari store akun, bukan hanya dari
klaim JWT, sehingga perubahan peran/nonaktif langsung berlaku.
"""

from datetime import datetime, timedelta, timezone

import jwt
from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer

from app.config import JWT_ALGORITHM, JWT_EXPIRE_HOURS, JWT_SECRET
from app.schemas import RangerProfile
from app.services import accounts

_bearer_scheme = HTTPBearer(auto_error=False)


def authenticate(
    badge_id: str, pin: str
) -> tuple[dict | None, int, str]:
    """Returns (ranger_view | None, http_status, message).

    PIN diverifikasi lebih dulu agar status akun tidak bocor ke penebak PIN.
    """
    record = accounts.get_by_badge(badge_id)
    if record is None or not accounts.verify_pin(record, pin):
        return None, status.HTTP_401_UNAUTHORIZED, "Badge ID atau PIN salah."
    account_status = record.get("status")
    if account_status == accounts.STATUS_PENDING:
        return None, status.HTTP_403_FORBIDDEN, "Akun menunggu persetujuan admin."
    if account_status != accounts.STATUS_ACTIVE:
        return (
            None,
            status.HTTP_403_FORBIDDEN,
            "Akun dinonaktifkan.",
        )
    accounts.mark_login(record["account_id"])
    return accounts.as_ranger(record), 200, ""


def list_rangers() -> list[dict]:
    """Semua akun aktif (internal, kompatibel dengan modul dispatch)."""
    return accounts.list_active_rangers()


def _resolve_token(token: str) -> tuple[dict | None, str]:
    try:
        payload = jwt.decode(token, JWT_SECRET, algorithms=[JWT_ALGORITHM])
    except jwt.PyJWTError:
        return None, "Token tidak valid atau tidak ada. Silakan login kembali."
    record = accounts.get_account(str(payload.get("sub", "")))
    if record is None:
        record = accounts.get_by_badge(str(payload.get("badge_id", "")))
    if record is None:
        return None, "Token tidak valid atau tidak ada. Silakan login kembali."
    account_status = record.get("status")
    if account_status == accounts.STATUS_PENDING:
        return None, "Akun menunggu persetujuan admin."
    if account_status != accounts.STATUS_ACTIVE:
        return None, "Akun dinonaktifkan."
    return accounts.as_ranger(record), ""


def ranger_from_token(token: str) -> dict | None:
    """Resolve a raw JWT string (dipakai WebSocket handshake)."""
    ranger, _ = _resolve_token(token)
    return ranger


def create_access_token(ranger: dict) -> tuple[str, int]:
    """Create a signed JWT. Returns (token, expires_in_seconds)."""
    expires_in = JWT_EXPIRE_HOURS * 3600
    now = datetime.now(timezone.utc)
    payload = {
        "sub": ranger.get("account_id") or ranger["ranger_id"],
        "badge_id": ranger["badge_id"],
        "name": ranger["full_name"],
        "role": ranger["role"],
        "iat": int(now.timestamp()),
        "exp": int((now + timedelta(seconds=expires_in)).timestamp()),
    }
    token = jwt.encode(payload, JWT_SECRET, algorithm=JWT_ALGORITHM)
    return token, expires_in


def to_profile(ranger: dict) -> RangerProfile:
    return RangerProfile(
        ranger_id=ranger.get("ranger_id") or ranger["account_id"],
        badge_id=ranger["badge_id"],
        full_name=ranger["full_name"],
        squad_number=ranger["squad_number"],
        base_camp=ranger["base_camp"],
        role=ranger["role"],
    )


def get_current_ranger(
    credentials: HTTPAuthorizationCredentials | None = Depends(_bearer_scheme),
) -> dict:
    """FastAPI dependency: resolve live account from a Bearer token."""
    if credentials is None:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Token tidak valid atau tidak ada. Silakan login kembali.",
            headers={"WWW-Authenticate": "Bearer"},
        )
    ranger, error = _resolve_token(credentials.credentials)
    if ranger is None:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail=error,
            headers={"WWW-Authenticate": "Bearer"},
        )
    return ranger


def require_role(*roles: str):
    """FastAPI dependency factory enforcing RBAC by live role."""

    def dependency(ranger: dict = Depends(get_current_ranger)) -> dict:
        if ranger.get("role") not in roles:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Akses ditolak untuk peran ini.",
            )
        return ranger

    return dependency
