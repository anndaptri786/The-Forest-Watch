"""Dashboard aggregation endpoints — PRD Section 4.3 / 5."""

from datetime import datetime, timedelta, timezone

from fastapi import APIRouter, Depends

from app.schemas import DashboardSummary, OpsSummary
from app.services import auth, dispatch as dispatch_service, sensors as sensor_service
from app.services.store import hotspot_store, report_store, utcnow_iso

router = APIRouter(prefix="/api/v1/dashboard", tags=["dashboard"])

_ISO_FORMAT = "%Y-%m-%dT%H:%M:%SZ"


@router.get("/summary", response_model=DashboardSummary)
def summary(ranger: dict = Depends(auth.get_current_ranger)) -> DashboardSummary:
    hotspots = hotspot_store().items
    reports = report_store().items

    now = datetime.now(timezone.utc)
    today = now.strftime("%Y-%m-%d")
    cutoff_24h = now - timedelta(hours=24)

    critical = sum(1 for item in hotspots if item.get("risk_level") == "CRITICAL")
    warning = sum(1 for item in hotspots if item.get("risk_level") == "WARNING")
    low = sum(1 for item in hotspots if item.get("risk_level") == "LOW")

    reported_hotspot_ids = {item.get("hotspot_id") for item in reports if item.get("hotspot_id")}
    pending_ground_checks = sum(
        1
        for item in hotspots
        if item.get("risk_level") == "CRITICAL" and item.get("hotspot_id") not in reported_hotspot_ids
    )

    reports_today = sum(1 for item in reports if str(item.get("synced_at", "")).startswith(today))

    active_rangers: set[str] = set()
    for item in reports:
        try:
            parsed = datetime.strptime(str(item.get("synced_at", "")), _ISO_FORMAT).replace(
                tzinfo=timezone.utc
            )
        except ValueError:
            continue
        if parsed >= cutoff_24h:
            active_rangers.add(str(item.get("ranger_id")))

    return DashboardSummary(
        total_hotspots=len(hotspots),
        critical_alerts=critical,
        warning_alerts=warning,
        low_monitoring=low,
        total_reports=len(reports),
        reports_today=reports_today,
        active_rangers=len(active_rangers),
        pending_ground_checks=pending_ground_checks,
        last_updated=utcnow_iso(),
    )


@router.get("/ops", response_model=OpsSummary)
def ops_summary(
    ranger: dict = Depends(auth.require_role("admin", "operator")),
) -> OpsSummary:
    """Fase 2/3 operations counters (dispatch + IoT sensors)."""
    reports = report_store().items
    today = datetime.now(timezone.utc).strftime("%Y-%m-%d")
    dispatch_counts = dispatch_service.ops_counts()
    sensor_counts = sensor_service.ops_counts()
    return OpsSummary(
        active_dispatches=dispatch_counts["active_dispatches"],
        pending_dispatches=dispatch_counts["pending_dispatches"],
        sensors_total=sensor_counts["sensors_total"],
        sensors_online=sensor_counts["sensors_online"],
        sensors_alert=sensor_counts["sensors_alert"],
        reports_today=sum(
            1 for item in reports if str(item.get("synced_at", "")).startswith(today)
        ),
        last_updated=utcnow_iso(),
    )
