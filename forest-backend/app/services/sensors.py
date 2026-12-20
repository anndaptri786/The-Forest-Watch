"""IoT sensor tower integration (Fase 3 — integrasi sensor IoT menara).

The mock backend keeps a static tower registry (``seed/sensors.json``) and a
readings log. On first boot it generates a small synthetic series per tower
so the mobile UI has something to render, including one tower in ALERT state
to exercise the realtime alert path.

Thresholds live in ``app/config.py`` and can be tuned without touching code.
"""

import random
from datetime import datetime, timedelta, timezone

from app.config import (
    SENSOR_OFFLINE_AFTER_MINUTES,
    SENSOR_PM25_ALERT_UGM3,
    SENSOR_SMOKE_ALERT_INDEX,
    SENSOR_TEMP_ALERT_C,
)
from app.schemas import SensorReadingIn, SensorStatus
from app.services.store import sensor_reading_store, sensor_store

_ALERT_SENSOR = "IOT-SBG-04"
_ALERT_TEMP_C = 63.5
_ALERT_PM25 = 182.0
_ALERT_SMOKE = 112.0


def _now() -> datetime:
    return datetime.now(timezone.utc)


def _iso(value: datetime) -> str:
    return value.astimezone(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def _parse(value: str | None) -> datetime | None:
    if not value:
        return None
    return datetime.fromisoformat(value.replace("Z", "+00:00"))


def _synthetic_series(sensor: dict, *, points: int = 12) -> list[dict]:
    """Deterministic 6-hour history so the chart is stable across restarts."""
    rng = random.Random(str(sensor.get("sensor_id")))
    is_alert_tower = sensor.get("sensor_id") == _ALERT_SENSOR
    now = _now()
    series: list[dict] = []
    for index in range(points):
        recorded = now - timedelta(minutes=30 * (points - 1 - index))
        alert_last = is_alert_tower and index >= points - 2
        series.append(
            {
                "sensor_id": sensor["sensor_id"],
                "recorded_at": _iso(recorded),
                "received_at": _iso(recorded),
                "temperature_c": round(
                    (_ALERT_TEMP_C if alert_last else 29.0 + rng.uniform(-1.5, 4.5)), 1
                ),
                "humidity_pct": round(52.0 + rng.uniform(0, 28), 1),
                "pm25_ugm3": round(
                    (_ALERT_PM25 if alert_last else 18.0 + rng.uniform(0, 32)), 1
                ),
                "wind_speed_kmh": round(3.0 + rng.uniform(0, 11), 1),
                "smoke_index": round(
                    (_ALERT_SMOKE if alert_last else 4.0 + rng.uniform(0, 18)), 1
                ),
                "battery_pct": round(96.0 - index * 0.4 - rng.uniform(0, 1.5), 1),
            }
        )
    return series


def ensure_runtime_seed() -> None:
    """Backfill timestamps/readings once so the mock dashboard looks alive."""
    sensors = sensor_store()
    readings = sensor_reading_store()
    now = _now()

    if readings.count() == 0:
        for sensor in sensors.items:
            for reading in _synthetic_series(sensor):
                readings.add(reading)

    for sensor in sensors.items:
        if sensor.get("last_seen"):
            continue
        latest = next(
            (
                item
                for item in reversed(readings.items)
                if item.get("sensor_id") == sensor.get("sensor_id")
            ),
            None,
        )
        updates = {
            "last_seen": _iso(now),
            "battery_pct": (latest or {}).get("battery_pct", sensor.get("battery_pct", 90)),
            "status": SensorStatus.ONLINE.value,
        }
        if sensor.get("sensor_id") == _ALERT_SENSOR:
            updates["status"] = SensorStatus.ALERT.value
        sensors.update_one("sensor_id", sensor.get("sensor_id"), updates)


def _latest_reading(sensor_id: str) -> dict | None:
    items = [
        item for item in sensor_reading_store().items if item.get("sensor_id") == sensor_id
    ]
    if not items:
        return None
    return max(items, key=lambda item: str(item.get("recorded_at", "")))


def _effective_status(record: dict) -> SensorStatus:
    last_seen = _parse(record.get("last_seen"))
    if last_seen is None:
        return SensorStatus.OFFLINE
    if _now() - last_seen > timedelta(minutes=SENSOR_OFFLINE_AFTER_MINUTES):
        return SensorStatus.OFFLINE
    try:
        return SensorStatus(record.get("status", SensorStatus.ONLINE.value))
    except ValueError:
        return SensorStatus.OFFLINE


def to_device(record: dict) -> dict:
    latest = _latest_reading(str(record.get("sensor_id")))
    return {
        **record,
        "status": _effective_status(record).value,
        "latest_reading": latest,
    }


def list_sensors(status: str | None = None) -> list[dict]:
    items = [to_device(item) for item in sensor_store().items]
    if status:
        items = [item for item in items if item.get("status") == status]
    # ALERT first, then OFFLINE, then ONLINE; alphabetical inside each group.
    order = {
        SensorStatus.ALERT.value: 0,
        SensorStatus.OFFLINE.value: 1,
        SensorStatus.ONLINE.value: 2,
    }
    return sorted(
        items,
        key=lambda item: (order.get(item.get("status"), 3), item.get("name", "")),
    )


def get_sensor(sensor_id: str) -> dict | None:
    record = sensor_store().find_one("sensor_id", sensor_id)
    if record is None:
        return None
    return to_device(record)


def readings_for(sensor_id: str, limit: int = 50) -> list[dict]:
    items = [
        item for item in sensor_reading_store().items if item.get("sensor_id") == sensor_id
    ]
    items.sort(key=lambda item: str(item.get("recorded_at", "")))
    return items[-limit:]


def _alert_reasons(payload: SensorReadingIn) -> list[str]:
    reasons: list[str] = []
    if payload.temperature_c >= SENSOR_TEMP_ALERT_C:
        reasons.append(
            f"Suhu {payload.temperature_c:.1f}°C melewati ambang {SENSOR_TEMP_ALERT_C:.0f}°C"
        )
    if payload.pm25_ugm3 >= SENSOR_PM25_ALERT_UGM3:
        reasons.append(
            f"PM2.5 {payload.pm25_ugm3:.0f} µg/m³ melewati ambang "
            f"{SENSOR_PM25_ALERT_UGM3:.0f} µg/m³"
        )
    if (
        payload.smoke_index is not None
        and payload.smoke_index >= SENSOR_SMOKE_ALERT_INDEX
    ):
        reasons.append(
            f"Indeks asap {payload.smoke_index:.0f} melewati ambang "
            f"{SENSOR_SMOKE_ALERT_INDEX:.0f}"
        )
    return reasons


def ingest_reading(payload: SensorReadingIn) -> tuple[dict, dict, list[str]]:
    """Persist a tower reading and update its registry entry.

    Returns ``(sensor, reading, alert_reasons)``; raises ``KeyError`` when
    the sensor is not registered.
    """
    record = sensor_store().find_one("sensor_id", payload.sensor_id)
    if record is None:
        raise KeyError(payload.sensor_id)

    now = _now()
    recorded = payload.recorded_at or now
    reading = {
        "sensor_id": payload.sensor_id,
        "recorded_at": _iso(recorded),
        "received_at": _iso(now),
        "temperature_c": payload.temperature_c,
        "humidity_pct": payload.humidity_pct,
        "pm25_ugm3": payload.pm25_ugm3,
        "wind_speed_kmh": payload.wind_speed_kmh,
        "smoke_index": payload.smoke_index,
        "battery_pct": payload.battery_pct,
    }
    sensor_reading_store().add(reading)

    reasons = _alert_reasons(payload)
    sensor_store().update_one(
        "sensor_id",
        payload.sensor_id,
        {
            "last_seen": _iso(now),
            "battery_pct": payload.battery_pct,
            "status": (
                SensorStatus.ALERT.value if reasons else SensorStatus.ONLINE.value
            ),
        },
    )
    updated = get_sensor(payload.sensor_id)
    assert updated is not None
    return updated, reading, reasons


def ops_counts() -> dict:
    devices = list_sensors()
    return {
        "sensors_total": len(devices),
        "sensors_online": sum(
            1 for item in devices if item.get("status") == SensorStatus.ONLINE.value
        ),
        "sensors_alert": sum(
            1 for item in devices if item.get("status") == SensorStatus.ALERT.value
        ),
    }
