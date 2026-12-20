"""Akun & RBAC 3 peran (admin, operator, ranger).

Penyimpanan memakai ``JsonListStore`` (thread-safe, atomic) di
``data/accounts.json`` — 1 baris = 1 akun, siap dimigrasikan ke SQL.
PIN tidak pernah disimpan plaintext (PBKDF2-HMAC-SHA256 + salt per akun).
"""

import hashlib
import hmac
import os
import re
import threading

from app.config import DATA_DIR, SEED_DIR
from app.services.store import JsonListStore, utcnow_iso

ROLE_ADMIN = "admin"
ROLE_OPERATOR = "operator"
ROLE_RANGER = "ranger"
ROLES = {ROLE_ADMIN, ROLE_OPERATOR, ROLE_RANGER}
REGISTERABLE_ROLES = {ROLE_OPERATOR, ROLE_RANGER}

STATUS_PENDING = "pending"
STATUS_ACTIVE = "active"
STATUS_INACTIVE = "inactive"

PIN_ITERATIONS = 120_000
# ID akun berupa nama biasa (mis. "Andi Putra", "Admin", "ranger001").
_BADGE_INVALID_RE = re.compile(r"[^\w .\-']", re.UNICODE)

_store: JsonListStore | None = None
_store_lock = threading.Lock()


class AccountError(Exception):
    """Kesalahan domain akun dengan status HTTP yang disarankan."""

    def __init__(self, message: str, status_code: int = 400):
        super().__init__(message)
        self.message = message
        self.status_code = status_code


def _get_store() -> JsonListStore:
    global _store
    if _store is None:
        with _store_lock:
            if _store is None:
                _store = JsonListStore(
                    DATA_DIR / "accounts.json", SEED_DIR / "accounts.json"
                )
    return _store


def reset_store_for_tests() -> None:
    """Hanya untuk pengujian — paksa muat ulang dari berkas data."""
    global _store
    with _store_lock:
        _store = None


def _hash_pin(pin: str, salt_hex: str) -> str:
    return hashlib.pbkdf2_hmac(
        "sha256", pin.encode("utf-8"), bytes.fromhex(salt_hex), PIN_ITERATIONS
    ).hex()


def verify_pin(record: dict, pin: str) -> bool:
    salt = record.get("pin_salt")
    expected = record.get("pin_hash")
    if not salt or not expected:
        return False
    actual = _hash_pin(pin, str(salt))
    return hmac.compare_digest(actual, str(expected))


def _set_pin(record: dict, pin: str) -> None:
    salt = os.urandom(16).hex()
    record["pin_salt"] = salt
    record["pin_hash"] = _hash_pin(pin, salt)


def _validate_pin(pin: str) -> str:
    if not isinstance(pin, str) or not re.fullmatch(r"\d{4,8}", pin):
        raise AccountError("PIN harus 4–8 digit angka.", 422)
    return pin


def clean_badge(badge_id: str) -> str:
    """Rapikan spasi ganda di awal/akhir tanpa mengubah huruf besar-kecil."""
    return " ".join((badge_id or "").strip().split())


def badge_key(badge_id: str) -> str:
    """Kunci pencarian unik case-insensitive (mis. 'admin' == 'Admin')."""
    return clean_badge(badge_id).casefold()


def normalize_badge(badge_id: str) -> str:
    return badge_key(badge_id)


def validate_badge(badge_id: str) -> str:
    badge = clean_badge(badge_id)
    if (
        not 3 <= len(badge) <= 40
        or not any(ch.isalnum() for ch in badge)
        or _BADGE_INVALID_RE.search(badge)
    ):
        raise AccountError(
            "ID akun 3–40 karakter (huruf, angka, spasi, titik, garis hubung).",
            422,
        )
    return badge


def validate_role(role: str, *, allow_admin: bool = False) -> str:
    value = (role or "").strip().lower()
    allowed = ROLES if allow_admin else REGISTERABLE_ROLES
    if value not in allowed:
        raise AccountError(
            "Peran tidak valid. Gunakan 'operator' atau 'ranger'.", 422
        )
    return value


def _find_raw(field: str, value: str) -> dict | None:
    return _get_store().find_one(field, value)


def get_account(account_id: str) -> dict | None:
    direct = _find_raw("account_id", account_id)
    if direct is not None:
        return direct
    wanted = badge_key(account_id)
    for item in _get_store().items:
        if badge_key(str(item.get("account_id", ""))) == wanted:
            return item
    return None


def get_by_badge(badge_id: str) -> dict | None:
    """Cari akun berdasarkan ID/nama tanpa peduli huruf besar-kecil."""
    wanted = badge_key(badge_id)
    if not wanted:
        return None
    for item in _get_store().items:
        item_key = item.get("badge_key")
        if isinstance(item_key, str) and item_key == wanted:
            return item
        if badge_key(str(item.get("badge_id", ""))) == wanted:
            return item
    return None


def _badge_exists(badge: str) -> bool:
    wanted = badge_key(badge)
    return any(
        badge_key(str(item.get("badge_id", ""))) == wanted
        or badge_key(str(item.get("account_id", ""))) == wanted
        for item in _get_store().items
    )


def as_ranger(record: dict) -> dict:
    """Bentuk kompatibel untuk service lama (ranger_id = account_id)."""
    data = {
        key: value
        for key, value in record.items()
        if key not in ("pin_hash", "pin_salt")
    }
    data["ranger_id"] = record["account_id"]
    return data


def all_accounts() -> list[dict]:
    return [dict(item) for item in _get_store().items]


def list_accounts_public(status: str | None = None) -> list[dict]:
    items = all_accounts()
    if status:
        wanted = status.strip().lower()
        items = [item for item in items if item.get("status") == wanted]
    order = {STATUS_PENDING: 0, STATUS_ACTIVE: 1, STATUS_INACTIVE: 2}
    items.sort(
        key=lambda item: (
            order.get(item.get("status", ""), 9),
            item.get("created_at", ""),
            item.get("full_name", ""),
        )
    )
    return [public_account(item) for item in items]


def list_active_rangers() -> list[dict]:
    """Semua akun aktif (internal) dalam bentuk ranger_view."""
    return [
        as_ranger(item)
        for item in all_accounts()
        if item.get("status") == STATUS_ACTIVE
    ]


def public_account(record: dict) -> dict:
    data = {
        key: record.get(key)
        for key in (
            "account_id",
            "badge_id",
            "full_name",
            "squad_number",
            "base_camp",
            "role",
            "status",
            "base_location",
            "created_at",
            "created_by",
            "approved_at",
            "approved_by",
            "last_login_at",
        )
    }
    return data


def _new_record(
    *,
    badge_id: str,
    full_name: str,
    squad_number: str | None,
    base_camp: str | None,
    role: str,
    pin: str,
    status: str,
    created_by: str,
    base_location: dict | None = None,
) -> dict:
    badge = validate_badge(badge_id)
    name = (full_name or "").strip()
    if len(name) < 2:
        raise AccountError("Nama lengkap minimal 2 karakter.", 422)
    if len(name) > 80:
        raise AccountError("Nama lengkap maksimal 80 karakter.", 422)
    valid_role = validate_role(role)
    valid_pin = _validate_pin(pin)
    if _badge_exists(badge):
        raise AccountError(f"ID akun {badge} sudah terdaftar.", 409)

    default_squad = "PUSDALOPS" if valid_role == ROLE_OPERATOR else "REGU-BARU"
    default_camp = (
        "Pusdalops Palangka Raya"
        if valid_role == ROLE_OPERATOR
        else "Posko belum ditentukan"
    )
    now = utcnow_iso()
    record = {
        "account_id": badge,
        "badge_id": badge,
        "badge_key": badge_key(badge),
        "full_name": name,
        "squad_number": (squad_number or "").strip() or default_squad,
        "base_camp": (base_camp or "").strip() or default_camp,
        "role": valid_role,
        "status": status,
        "base_location": base_location,
        "created_at": now,
        "created_by": created_by,
        "approved_at": now if status == STATUS_ACTIVE else None,
        "approved_by": created_by if status == STATUS_ACTIVE else None,
        "last_login_at": None,
    }
    _set_pin(record, valid_pin)
    return record


def register(
    *,
    badge_id: str,
    full_name: str,
    squad_number: str | None,
    base_camp: str | None,
    role: str,
    pin: str,
) -> dict:
    """Pendaftaran mandiri — selalu berstatus ``pending``."""
    record = _new_record(
        badge_id=badge_id,
        full_name=full_name,
        squad_number=squad_number,
        base_camp=base_camp,
        role=role,
        pin=pin,
        status=STATUS_PENDING,
        created_by="self-register",
    )
    return _get_store().add(record)


def create_account_admin(
    *,
    actor: str,
    badge_id: str,
    full_name: str,
    squad_number: str | None,
    base_camp: str | None,
    role: str,
    pin: str,
) -> dict:
    record = _new_record(
        badge_id=badge_id,
        full_name=full_name,
        squad_number=squad_number,
        base_camp=base_camp,
        role=role,
        pin=pin,
        status=STATUS_ACTIVE,
        created_by=actor,
    )
    return _get_store().add(record)


def _must_get(account_id: str) -> dict:
    record = get_account(account_id)
    if record is None:
        raise AccountError(f"Akun {account_id} tidak ditemukan.", 404)
    return record


def _guard_not_admin(record: dict, action: str) -> None:
    if record.get("role") == ROLE_ADMIN:
        raise AccountError(
            f"Akun admin utama tidak dapat {action}.", 403
        )


def approve(account_id: str, actor: str) -> dict:
    record = _must_get(account_id)
    if record.get("status") != STATUS_PENDING:
        raise AccountError("Hanya akun berstatus menunggu yang dapat disetujui.", 409)
    now = utcnow_iso()
    updated = _get_store().update_one(
        "account_id",
        account_id,
        {
            "status": STATUS_ACTIVE,
            "approved_at": now,
            "approved_by": actor,
        },
    )
    assert updated is not None
    return updated


def reject(account_id: str, actor: str) -> dict:
    record = _must_get(account_id)
    if record.get("status") != STATUS_PENDING:
        raise AccountError("Hanya akun berstatus menunggu yang dapat ditolak.", 409)
    now = utcnow_iso()
    updated = _get_store().update_one(
        "account_id",
        account_id,
        {
            "status": STATUS_INACTIVE,
            "rejected_at": now,
            "rejected_by": actor,
        },
    )
    assert updated is not None
    return updated


def deactivate(account_id: str, actor: str) -> dict:
    record = _must_get(account_id)
    _guard_not_admin(record, "dinonaktifkan")
    if record.get("status") != STATUS_ACTIVE:
        raise AccountError("Hanya akun aktif yang dapat dinonaktifkan.", 409)
    updated = _get_store().update_one(
        "account_id",
        account_id,
        {
            "status": STATUS_INACTIVE,
            "deactivated_at": utcnow_iso(),
            "deactivated_by": actor,
        },
    )
    assert updated is not None
    return updated


def reset_pin(account_id: str, pin: str, actor: str) -> dict:
    record = _must_get(account_id)
    _guard_not_admin(record, "di-reset PIN-nya")
    valid_pin = _validate_pin(pin)
    updates = {
        "pin_salt": None,
        "pin_hash": None,
        "pin_changed_at": utcnow_iso(),
        "pin_changed_by": actor,
    }
    _set_pin(updates, valid_pin)
    updated = _get_store().update_one("account_id", account_id, updates)
    assert updated is not None
    return updated


def change_role(account_id: str, role: str, actor: str) -> dict:
    record = _must_get(account_id)
    _guard_not_admin(record, "diubah perannya")
    valid_role = validate_role(role)
    if record.get("role") == valid_role:
        return record
    updated = _get_store().update_one(
        "account_id",
        account_id,
        {
            "role": valid_role,
            "role_changed_at": utcnow_iso(),
            "role_changed_by": actor,
        },
    )
    assert updated is not None
    return updated


def mark_login(account_id: str) -> None:
    """Best-effort update waktu login terakhir."""
    _get_store().update_one("account_id", account_id, {"last_login_at": utcnow_iso()})
