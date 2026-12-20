"""IoT tower endpoints (Fase 3 — integrasi sensor IoT menara)."""

from fastapi import APIRouter, Depends, Header, HTTPException, Query, status

from app.config import SENSOR_INGEST_KEY
from app.schemas import (
    SensorDevice,
    SensorReading,
    SensorReadingIn,
    SensorReadingResponse,
    SensorStatus,
)
from app.services import auth, sensors as sensor_service
from app.services.alert_bus import alert_bus

router = APIRouter(prefix="/api/v1/sensors", tags=["sensors"])


@router.get("", response_model=list[SensorDevice])
def list_sensors(
    status_filter: SensorStatus | None = Query(None, alias="status"),
    ranger: dict = Depends(auth.get_current_ranger),
) -> list[SensorDevice]:
    items = sensor_service.list_sensors(
        status=status_filter.value if status_filter else None
    )
    return [SensorDevice(**item) for item in items]


@router.get("/{sensor_id}", response_model=SensorDevice)
def get_sensor(
    sensor_id: str,
    ranger: dict = Depends(auth.get_current_ranger),
) -> SensorDevice:
    record = sensor_service.get_sensor(sensor_id)
    if record is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Sensor {sensor_id} tidak terdaftar.",
        )
    return SensorDevice(**record)


@router.get("/{sensor_id}/readings", response_model=list[SensorReading])
def list_readings(
    sensor_id: str,
    limit: int = Query(50, ge=1, le=500),
    ranger: dict = Depends(auth.get_current_ranger),
) -> list[SensorReading]:
    if sensor_service.get_sensor(sensor_id) is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Sensor {sensor_id} tidak terdaftar.",
        )
    return [
        SensorReading(**item)
        for item in sensor_service.readings_for(sensor_id, limit=limit)
    ]


@router.post(
    "/readings",
    response_model=SensorReadingResponse,
    status_code=status.HTTP_201_CREATED,
)
def ingest_reading(
    payload: SensorReadingIn,
    x_sensor_key: str = Header(..., alias="X-Sensor-Key"),
) -> SensorReadingResponse:
    """Tower firmware endpoint (shared dev key, not a ranger JWT)."""
    if x_sensor_key != SENSOR_INGEST_KEY:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Kunci perangkat sensor tidak valid.",
        )
    try:
        sensor, reading, reasons = sensor_service.ingest_reading(payload)
    except KeyError as error:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Sensor {payload.sensor_id} tidak terdaftar.",
        ) from error

    alert_triggered = bool(reasons)
    if alert_triggered:
        alert_bus.publish_threadsafe(
            "sensor.alert",
            {"sensor": sensor, "reading": reading, "reasons": reasons},
        )

    return SensorReadingResponse(
        reading=SensorReading(**reading),
        sensor_status=SensorStatus(sensor["status"]),
        alert_triggered=alert_triggered,
        alert_reasons=reasons,
    )
