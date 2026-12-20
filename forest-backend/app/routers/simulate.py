"""Simulation helpers — dev tools for testing mobile alerts and geofencing.

Not part of the PRD contract; used to generate synthetic satellite detections
without a real satellite feed.
"""

from datetime import datetime, timezone

from fastapi import APIRouter, Depends, HTTPException, status

from app.schemas import (
    HotspotIngest,
    HotspotIngestResponse,
    RiskLevel,
    SensorReadingIn,
    SensorReadingResponse,
    SensorStatus,
    SimulateHotspotRequest,
    SimulateSensorAlertRequest,
)
from app.services import auth, dispatch as dispatch_service
from app.services import sensors as sensor_service
from app.services.alert_bus import alert_bus
from app.services.geofencing import get_geofence
from app.services.hotspot_service import ingest

router = APIRouter(prefix="/api/v1/simulate", tags=["simulate"])


@router.post("/hotspot", response_model=HotspotIngestResponse, status_code=status.HTTP_201_CREATED)
def simulate_hotspot(
    payload: SimulateHotspotRequest,
    _admin: dict = Depends(auth.require_role("admin")),
) -> HotspotIngestResponse:
    geofence = get_geofence()
    inside = payload.inside_geofence if payload.inside_geofence is not None else True
    latitude, longitude = geofence.sample_point(inside=inside)

    ingest_payload = HotspotIngest(
        latitude=round(latitude, 5),
        longitude=round(longitude, 5),
        brightness=payload.brightness if payload.brightness is not None else 358.4,
        confidence=payload.confidence if payload.confidence is not None else 85,
        satellite_source=payload.satellite_source or "VIIRS-SNPP",
        acquired_at=datetime.now(timezone.utc),
        external_id=None,
    )
    record, _ = ingest(ingest_payload)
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


@router.post(
    "/sensor-alert",
    response_model=SensorReadingResponse,
    status_code=status.HTTP_201_CREATED,
)
def simulate_sensor_alert(
    payload: SimulateSensorAlertRequest,
    _admin: dict = Depends(auth.require_role("admin")),
) -> SensorReadingResponse:
    """Push an alert-level reading so the mobile alert path can be demoed."""
    devices = sensor_service.list_sensors()
    if not devices:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Belum ada sensor terdaftar.",
        )
    sensor_id = payload.sensor_id or devices[0]["sensor_id"]
    if all(item["sensor_id"] != sensor_id for item in devices):
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Sensor {sensor_id} tidak terdaftar.",
        )

    reading_in = SensorReadingIn(
        sensor_id=sensor_id,
        temperature_c=(
            payload.temperature_c if payload.temperature_c is not None else 68.0
        ),
        humidity_pct=48.0,
        pm25_ugm3=payload.pm25_ugm3 if payload.pm25_ugm3 is not None else 190.0,
        wind_speed_kmh=9.0,
        smoke_index=payload.smoke_index if payload.smoke_index is not None else 120.0,
        battery_pct=74.0,
    )
    sensor, reading, reasons = sensor_service.ingest_reading(reading_in)
    alert_bus.publish_threadsafe(
        "sensor.alert",
        {"sensor": sensor, "reading": reading, "reasons": reasons},
    )
    return SensorReadingResponse(
        reading=reading,
        sensor_status=SensorStatus(sensor["status"]),
        alert_triggered=bool(reasons),
        alert_reasons=reasons,
    )
