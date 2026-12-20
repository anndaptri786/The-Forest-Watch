"""Dispatching module (Fase 2 — PRD roadmap "Modul Dispatching").

Flow
----
1. A CRITICAL hotspot is ingested → :func:`auto_dispatch` picks the least busy
   ranger (tie-break: nearest base camp) and creates a task.
2. Pusdalops (admin) may also dispatch manually via ``POST /api/v1/dispatches``.
3. Ranger accepts / starts travel / declines; a submitted ground-check report
   automatically completes the matching task (see ``routers/reports.py``).

State machine::

    PENDING ──accept──▶ ACCEPTED ──en-route──▶ EN_ROUTE ──complete──▶ COMPLETED
       │                    │                      │
       ├──decline──▶ DECLINED                      └────complete──────▶ COMPLETED
       └──cancel───▶ CANCELLED  (admin, from any active state)
"""

import math
from datetime import datetime, timedelta, timezone

from app.config import DISPATCH_DEADLINE_MINUTES
from app.schemas import DispatchStatus, RiskLevel
from app.services import auth
from app.services.store import dispatch_store, utcnow_iso

ACTIVE_STATUSES = {
    DispatchStatus.PENDING.value,
    DispatchStatus.ACCEPTED.value,
    DispatchStatus.EN_ROUTE.value,
}


def _iso_now() -> str:
    return utcnow_iso()


def haversine_km(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
    """Great-circle distance in kilometres."""
    radius = 6371.0
    phi1, phi2 = math.radians(lat1), math.radians(lat2)
    d_phi = math.radians(lat2 - lat1)
    d_lambda = math.radians(lon2 - lon1)
    a = (
        math.sin(d_phi / 2) ** 2
        + math.cos(phi1) * math.cos(phi2) * math.sin(d_lambda / 2) ** 2
    )
    return radius * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a))


def _ranger_by_id(ranger_id: str) -> dict | None:
    for ranger in auth.list_rangers():
        if ranger.get("ranger_id") == ranger_id:
            return ranger
    return None


def ranger_directory() -> list[dict]:
    """Ranger lapangan aktif saja (admin/operator & akun nonaktif tidak di-assign)."""
    return [
        item
        for item in auth.list_rangers()
        if item.get("role") == "ranger" and item.get("status", "active") == "active"
    ]


def _active_count(ranger_id: str) -> int:
    return sum(
        1
        for item in dispatch_store().items
        if item.get("ranger_id") == ranger_id
        and item.get("status") in ACTIVE_STATUSES
    )


def _distance_from_base(ranger: dict, hotspot: dict) -> float | None:
    location = ranger.get("base_location") or {}
    latitude = location.get("latitude")
    longitude = location.get("longitude")
    if latitude is None or longitude is None:
        return None
    return round(
        haversine_km(
            float(latitude),
            float(longitude),
            float(hotspot["latitude"]),
            float(hotspot["longitude"]),
        ),
        2,
    )


def pick_ranger(hotspot: dict) -> dict:
    """Least busy field ranger; nearest base camp breaks ties."""
    candidates = ranger_directory()
    if not candidates:
        raise RuntimeError("Tidak ada ranger lapangan terdaftar.")

    def score(ranger: dict) -> tuple[int, float]:
        distance = _distance_from_base(ranger, hotspot)
        return (
            _active_count(ranger["ranger_id"]),
            distance if distance is not None else float("inf"),
        )

    return sorted(candidates, key=score)[0]


def create_dispatch(
    hotspot: dict,
    *,
    ranger_id: str | None = None,
    priority: RiskLevel | None = None,
    notes: str | None = None,
    deadline_minutes: int | None = None,
    source: str = "MANUAL",
) -> dict:
    """Create (or return the existing active) task for a hotspot."""
    store = dispatch_store()

    existing = next(
        (
            item
            for item in store.items
            if item.get("hotspot_id") == hotspot["hotspot_id"]
            and item.get("status") in ACTIVE_STATUSES
        ),
        None,
    )
    if existing is not None:
        return existing

    ranger = _ranger_by_id(ranger_id) if ranger_id else pick_ranger(hotspot)
    if ranger is None or ranger.get("role") != "ranger":
        raise ValueError(f"Ranger {ranger_id} tidak ditemukan atau bukan ranger lapangan.")

    risk = priority or RiskLevel(hotspot.get("risk_level", RiskLevel.WARNING.value))
    minutes = deadline_minutes or DISPATCH_DEADLINE_MINUTES.get(risk.value, 120)
    now = datetime.now(timezone.utc)
    deadline = now + timedelta(minutes=minutes)

    record = {
        "dispatch_id": store.next_daily_sequence_id("DSP", "dispatch_id"),
        "hotspot_id": hotspot["hotspot_id"],
        "hotspot_latitude": hotspot["latitude"],
        "hotspot_longitude": hotspot["longitude"],
        "conservation_area": hotspot.get("conservation_area"),
        "priority": risk.value,
        "ranger_id": ranger["ranger_id"],
        "ranger_name": ranger["full_name"],
        "squad_number": ranger["squad_number"],
        "status": DispatchStatus.PENDING.value,
        "assigned_at": now.strftime("%Y-%m-%dT%H:%M:%SZ"),
        "accepted_at": None,
        "started_at": None,
        "completed_at": None,
        "closed_at": None,
        "deadline_at": deadline.strftime("%Y-%m-%dT%H:%M:%SZ"),
        "distance_from_base_km": _distance_from_base(ranger, hotspot),
        "report_id": None,
        "notes": notes,
        "source": source,
        "created_at": _iso_now(),
    }
    store.add(record)
    return record


def auto_dispatch(hotspot: dict) -> dict | None:
    """Dispatch a task automatically for a new CRITICAL hotspot."""
    if hotspot.get("risk_level") != RiskLevel.CRITICAL.value:
        return None
    if not hotspot.get("is_inside_geofence"):
        return None
    return create_dispatch(hotspot, priority=RiskLevel.CRITICAL, source="AUTO")


def get_dispatch(dispatch_id: str) -> dict | None:
    return dispatch_store().find_one("dispatch_id", dispatch_id)


def list_dispatches(
    *,
    ranger_id: str | None = None,
    status: str | None = None,
    limit: int = 50,
) -> list[dict]:
    items = dispatch_store().items
    if ranger_id:
        items = [item for item in items if item.get("ranger_id") == ranger_id]
    if status:
        items = [item for item in items if item.get("status") == status]
    items = sorted(
        items,
        key=lambda item: (item.get("status") in ACTIVE_STATUSES, item.get("assigned_at", "")),
        reverse=True,
    )
    return items[:limit]


def transition(
    dispatch_id: str,
    new_status: DispatchStatus,
    *,
    notes: str | None = None,
    report_id: str | None = None,
    client_action_id: str | None = None,
) -> dict:
    """Apply a state transition, recording the matching timestamp."""
    record = get_dispatch(dispatch_id)
    if record is None:
        raise KeyError(dispatch_id)

    now = _iso_now()
    updates: dict = {"status": new_status.value}
    if notes is not None:
        updates["notes"] = notes
    if report_id is not None:
        updates["report_id"] = report_id
    if client_action_id:
        # Simpan riwayat ID aksi (terbatas) untuk retry dari antrean offline.
        applied = list(record.get("processed_action_ids") or [])
        applied.append(client_action_id)
        updates["processed_action_ids"] = applied[-50:]

    if new_status == DispatchStatus.ACCEPTED:
        updates["accepted_at"] = now
    elif new_status == DispatchStatus.EN_ROUTE:
        updates["started_at"] = now
    elif new_status == DispatchStatus.COMPLETED:
        updates["completed_at"] = now
        updates["closed_at"] = now
    elif new_status in (DispatchStatus.DECLINED, DispatchStatus.CANCELLED):
        updates["closed_at"] = now

    updated = dispatch_store().update_one("dispatch_id", dispatch_id, updates)
    assert updated is not None
    return updated


def complete_for_report(ranger_id: str, hotspot_id: str | None, report_id: str) -> dict | None:
    """Close the ranger's active task when their ground-check report arrives."""
    if not hotspot_id:
        return None
    match = next(
        (
            item
            for item in dispatch_store().items
            if item.get("hotspot_id") == hotspot_id
            and item.get("ranger_id") == ranger_id
            and item.get("status") in ACTIVE_STATUSES
        ),
        None,
    )
    if match is None:
        return None
    return transition(
        match["dispatch_id"],
        DispatchStatus.COMPLETED,
        report_id=report_id,
    )


def find_applied_action(dispatch_id: str, client_action_id: str | None) -> dict | None:
    """Kembalikan record bila aksi dengan ID ini sudah pernah diterapkan."""
    if not client_action_id:
        return None
    record = get_dispatch(dispatch_id)
    if record is None:
        return None
    applied = record.get("processed_action_ids") or []
    return record if client_action_id in applied else None


def ops_counts() -> dict:
    items = dispatch_store().items
    return {
        "active_dispatches": sum(1 for item in items if item.get("status") in ACTIVE_STATUSES),
        "pending_dispatches": sum(
            1 for item in items if item.get("status") == DispatchStatus.PENDING.value
        ),
    }
