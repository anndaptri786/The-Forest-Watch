"""Satellite hotspot ingest pipeline: geofencing + risk matrix + persistence.

Implements the flow behind POST /api/v1/hotspots (PRD Section 4.1).
"""

from datetime import timezone

from app.schemas import HotspotIngest, RiskLevel
from app.services.geofencing import get_geofence
from app.services.risk import action_for, classify_risk
from app.services.store import hotspot_store, utcnow_iso


def ingest(payload: HotspotIngest) -> tuple[dict, bool]:
    """Run a satellite detection through spatial validation and risk classification.

    Returns:
        (record, created): created=False when the external_id was already ingested
        (idempotent replay).
    """
    store = hotspot_store()

    if payload.external_id:
        existing = store.find_one("external_id", payload.external_id)
        if existing:
            return existing, False

    geofence = get_geofence()
    is_inside, area_name = geofence.check(payload.latitude, payload.longitude)
    risk = classify_risk(payload.brightness, payload.confidence, is_inside)

    record = {
        "hotspot_id": store.next_daily_sequence_id("HS", "hotspot_id"),
        "latitude": payload.latitude,
        "longitude": payload.longitude,
        "brightness": payload.brightness,
        "confidence": payload.confidence,
        "satellite_source": payload.satellite_source,
        "acquired_at": payload.acquired_at.astimezone(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "is_inside_geofence": is_inside,
        "conservation_area": area_name,
        "risk_level": risk.value,
        "action_required": action_for(risk),
        "alert_dispatched": risk == RiskLevel.CRITICAL,
        "created_at": utcnow_iso(),
        "external_id": payload.external_id,
    }
    store.add(record)
    return record, True
