"""Hotspot endpoints — satellite ingest + spatial validation + risk matrix.

PRD Section 4.1 / 5: GET /api/v1/hotspots, POST /api/v1/hotspots.
"""

from datetime import datetime

from fastapi import APIRouter, Depends, HTTPException, Query, Response, status

from app.schemas import HotspotIngest, HotspotIngestResponse, HotspotRecord, RiskLevel
from app.services import auth, dispatch as dispatch_service
from app.services.alert_bus import alert_bus
from app.services.hotspot_service import ingest
from app.services.store import hotspot_store

router = APIRouter(prefix="/api/v1/hotspots", tags=["hotspots"])


@router.get("", response_model=list[HotspotRecord])
def list_hotspots(
    limit: int = Query(50, ge=1, le=500),
    risk: RiskLevel | None = Query(None, description="Filter by risk level"),
    date: str | None = Query(None, description="UTC date filter (YYYY-MM-DD)"),
    ranger: dict = Depends(auth.get_current_ranger),
) -> list[HotspotRecord]:
    items = hotspot_store().items
    if risk is not None:
        items = [item for item in items if item.get("risk_level") == risk.value]
    if date is not None:
        try:
            datetime.strptime(date, "%Y-%m-%d")
        except ValueError:
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                detail="Format tanggal tidak valid. Gunakan YYYY-MM-DD.",
            )
        items = [item for item in items if str(item.get("acquired_at", "")).startswith(date)]
    items = sorted(items, key=lambda item: str(item.get("acquired_at", "")), reverse=True)
    return [HotspotRecord(**item) for item in items[:limit]]


@router.post("", response_model=HotspotIngestResponse, status_code=status.HTTP_201_CREATED)
def ingest_hotspot(payload: HotspotIngest, response: Response) -> HotspotIngestResponse:
    record, created = ingest(payload)
    if not created:
        # Idempotent replay of a known external_id: 200 instead of 201.
        response.status_code = status.HTTP_200_OK
    else:
        alert_bus.publish_threadsafe("hotspot.created", record)
        dispatch = dispatch_service.auto_dispatch(record)
        if dispatch is not None:
            alert_bus.publish_threadsafe("dispatch.created", dispatch)
    return HotspotIngestResponse(
        hotspot_id=record["hotspot_id"],
        is_inside_geofence=record["is_inside_geofence"],
        conservation_area=record["conservation_area"],
        risk_level=RiskLevel(record["risk_level"]),
        action_required=record["action_required"],
        alert_dispatched=record["alert_dispatched"],
    )


@router.get("/{hotspot_id}", response_model=HotspotRecord)
def get_hotspot(
    hotspot_id: str,
    ranger: dict = Depends(auth.get_current_ranger),
) -> HotspotRecord:
    record = hotspot_store().find_one("hotspot_id", hotspot_id)
    if record is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Hotspot {hotspot_id} tidak ditemukan.",
        )
    return HotspotRecord(**record)
