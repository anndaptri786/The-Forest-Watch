"""Dispatch task endpoints (Fase 2 — Modul Dispatching)."""

from fastapi import APIRouter, Depends, HTTPException, Query, status

from app.schemas import (
    DispatchActionRequest,
    DispatchCreateRequest,
    DispatchRecord,
    DispatchStatus,
)
from app.services import auth, dispatch as dispatch_service
from app.services.alert_bus import alert_bus
from app.services.store import hotspot_store

router = APIRouter(prefix="/api/v1/dispatches", tags=["dispatch"])

_ALLOWED_ACTIONS = {"accept", "decline", "en-route", "complete", "cancel"}


def _get_or_404(dispatch_id: str) -> dict:
    record = dispatch_service.get_dispatch(dispatch_id)
    if record is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Tugas dispatch {dispatch_id} tidak ditemukan.",
        )
    return record


def _ensure_can_view(record: dict, actor: dict) -> None:
    """Admin & operator melihat semua tugas; ranger hanya miliknya."""
    if actor.get("role") in ("admin", "operator"):
        return
    if record.get("ranger_id") != actor.get("ranger_id"):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Tugas ini bukan milik ranger yang sedang login.",
        )


def _ensure_field_actor(record: dict, actor: dict) -> None:
    """Aksi lapangan (terima/tolak/berangkat/selesai): admin (superuser) atau ranger pemilik."""
    role = actor.get("role")
    if role == "admin":
        return
    if role != "ranger":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Hanya ranger lapangan atau admin yang dapat melakukan aksi tugas.",
        )
    if record.get("ranger_id") != actor.get("ranger_id"):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Tugas ini bukan milik ranger yang sedang login.",
        )


def _conflict(current: str, expected: str) -> HTTPException:
    return HTTPException(
        status_code=status.HTTP_409_CONFLICT,
        detail=f"Status tugas {current} tidak dapat diubah menjadi {expected}.",
    )


def _already_applied(
    record: dict, payload: DispatchActionRequest | None
) -> DispatchRecord | None:
    """Retry dari antrean offline: jangan terapkan aksi dua kali."""
    if payload is None or not payload.client_action_id:
        return None
    previous = dispatch_service.find_applied_action(
        record["dispatch_id"], payload.client_action_id
    )
    return DispatchRecord(**previous) if previous is not None else None


def _client_action_id(payload: DispatchActionRequest | None) -> str | None:
    return payload.client_action_id if payload else None


@router.get("", response_model=list[DispatchRecord])
def list_dispatches(
    status_filter: DispatchStatus | None = Query(None, alias="status"),
    ranger_id: str | None = Query(None),
    limit: int = Query(50, ge=1, le=200),
    ranger: dict = Depends(auth.get_current_ranger),
) -> list[DispatchRecord]:
    # Rangers only ever see their own tasks; admin & operator see all.
    if ranger.get("role") == "ranger":
        ranger_id = ranger["ranger_id"]
    items = dispatch_service.list_dispatches(
        ranger_id=ranger_id,
        status=status_filter.value if status_filter else None,
        limit=limit,
    )
    return [DispatchRecord(**item) for item in items]


@router.get("/{dispatch_id}", response_model=DispatchRecord)
def get_dispatch(
    dispatch_id: str,
    ranger: dict = Depends(auth.get_current_ranger),
) -> DispatchRecord:
    record = _get_or_404(dispatch_id)
    _ensure_can_view(record, ranger)
    return DispatchRecord(**record)


@router.post("", response_model=DispatchRecord, status_code=status.HTTP_201_CREATED)
def create_dispatch(
    payload: DispatchCreateRequest,
    ranger: dict = Depends(auth.require_role("admin", "operator")),
) -> DispatchRecord:
    hotspot = hotspot_store().find_one("hotspot_id", payload.hotspot_id)
    if hotspot is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Hotspot {payload.hotspot_id} tidak ditemukan.",
        )
    try:
        record = dispatch_service.create_dispatch(
            hotspot,
            ranger_id=payload.ranger_id,
            priority=payload.priority,
            notes=payload.notes,
            deadline_minutes=payload.deadline_minutes,
            source="MANUAL",
        )
    except ValueError as error:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST, detail=str(error)
        ) from error

    alert_bus.publish_threadsafe("dispatch.created", record)
    return DispatchRecord(**record)


@router.post("/{dispatch_id}/accept", response_model=DispatchRecord)
def accept(
    dispatch_id: str,
    payload: DispatchActionRequest | None = None,
    ranger: dict = Depends(auth.get_current_ranger),
) -> DispatchRecord:
    record = _get_or_404(dispatch_id)
    _ensure_field_actor(record, ranger)
    replay = _already_applied(record, payload)
    if replay is not None:
        return replay
    if record["status"] != DispatchStatus.PENDING.value:
        raise _conflict(record["status"], DispatchStatus.ACCEPTED.value)
    updated = dispatch_service.transition(
        dispatch_id,
        DispatchStatus.ACCEPTED,
        client_action_id=_client_action_id(payload),
    )
    alert_bus.publish_threadsafe("dispatch.updated", updated)
    return DispatchRecord(**updated)


@router.post("/{dispatch_id}/decline", response_model=DispatchRecord)
def decline(
    dispatch_id: str,
    payload: DispatchActionRequest | None = None,
    ranger: dict = Depends(auth.get_current_ranger),
) -> DispatchRecord:
    record = _get_or_404(dispatch_id)
    _ensure_field_actor(record, ranger)
    replay = _already_applied(record, payload)
    if replay is not None:
        return replay
    if record["status"] != DispatchStatus.PENDING.value:
        raise _conflict(record["status"], DispatchStatus.DECLINED.value)
    updated = dispatch_service.transition(
        dispatch_id,
        DispatchStatus.DECLINED,
        notes=payload.notes if payload else None,
        client_action_id=_client_action_id(payload),
    )
    alert_bus.publish_threadsafe("dispatch.updated", updated)
    return DispatchRecord(**updated)


@router.post("/{dispatch_id}/en-route", response_model=DispatchRecord)
def en_route(
    dispatch_id: str,
    payload: DispatchActionRequest | None = None,
    ranger: dict = Depends(auth.get_current_ranger),
) -> DispatchRecord:
    record = _get_or_404(dispatch_id)
    _ensure_field_actor(record, ranger)
    replay = _already_applied(record, payload)
    if replay is not None:
        return replay
    if record["status"] != DispatchStatus.ACCEPTED.value:
        raise _conflict(record["status"], DispatchStatus.EN_ROUTE.value)
    updated = dispatch_service.transition(
        dispatch_id,
        DispatchStatus.EN_ROUTE,
        client_action_id=_client_action_id(payload),
    )
    alert_bus.publish_threadsafe("dispatch.updated", updated)
    return DispatchRecord(**updated)


@router.post("/{dispatch_id}/complete", response_model=DispatchRecord)
def complete(
    dispatch_id: str,
    payload: DispatchActionRequest | None = None,
    ranger: dict = Depends(auth.get_current_ranger),
) -> DispatchRecord:
    record = _get_or_404(dispatch_id)
    _ensure_field_actor(record, ranger)
    replay = _already_applied(record, payload)
    if replay is not None:
        return replay
    if record["status"] not in (
        DispatchStatus.ACCEPTED.value,
        DispatchStatus.EN_ROUTE.value,
    ):
        raise _conflict(record["status"], DispatchStatus.COMPLETED.value)
    updated = dispatch_service.transition(
        dispatch_id,
        DispatchStatus.COMPLETED,
        notes=payload.notes if payload else None,
        report_id=payload.report_id if payload else None,
        client_action_id=_client_action_id(payload),
    )
    alert_bus.publish_threadsafe("dispatch.updated", updated)
    return DispatchRecord(**updated)


@router.post("/{dispatch_id}/cancel", response_model=DispatchRecord)
def cancel(
    dispatch_id: str,
    payload: DispatchActionRequest | None = None,
    ranger: dict = Depends(auth.require_role("admin", "operator")),
) -> DispatchRecord:
    record = _get_or_404(dispatch_id)
    replay = _already_applied(record, payload)
    if replay is not None:
        return replay
    if record["status"] not in dispatch_service.ACTIVE_STATUSES:
        raise _conflict(record["status"], DispatchStatus.CANCELLED.value)
    updated = dispatch_service.transition(
        dispatch_id,
        DispatchStatus.CANCELLED,
        notes=payload.notes if payload else None,
        client_action_id=_client_action_id(payload),
    )
    alert_bus.publish_threadsafe("dispatch.updated", updated)
    return DispatchRecord(**updated)
