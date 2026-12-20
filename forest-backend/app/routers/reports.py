"""Ground-check report endpoints.

PRD Section 4.2 / 5: POST /api/v1/reports (Multipart Form: JSON fields + photo evidence).
"""

from fastapi import (
    APIRouter,
    Depends,
    File,
    Form,
    HTTPException,
    Query,
    Response,
    UploadFile,
    status,
)

from app.config import (
    ALLOWED_PHOTO_TYPES,
    MAX_PHOTO_SIZE_MB,
    MAX_PHOTOS_PER_REPORT,
    MIN_PHOTOS_PER_REPORT,
    UPLOADS_DIR,
)
from app.schemas import ReportResponse, UrgencyStatus
from app.services import auth, dispatch as dispatch_service
from app.services.alert_bus import alert_bus
from app.services.store import report_store, utcnow_iso

router = APIRouter(prefix="/api/v1/reports", tags=["reports"])

_STATUS_BY_URGENCY = {
    UrgencyStatus.DARURAT_EVAKUASI: "VERIFIED_ACTIVE_FIRE",
    UrgencyStatus.BUTUH_BANTUAN: "VERIFIED_NEEDS_ASSISTANCE",
    UrgencyStatus.TERKENDALI: "VERIFIED_UNDER_CONTROL",
}


@router.post("", response_model=ReportResponse, status_code=status.HTTP_201_CREATED)
async def create_report(
    response: Response,
    client_id: str = Form(..., description="Client-generated UUID (offline idempotency key)"),
    latitude: float = Form(..., ge=-90, le=90),
    longitude: float = Form(..., ge=-180, le=180),
    urgency_status: UrgencyStatus = Form(...),
    description: str = Form(..., min_length=1),
    hotspot_id: str | None = Form(None),
    gps_accuracy_m: float | None = Form(None),
    estimated_area_m2: float | None = Form(None),
    vegetation_type: str | None = Form(None),
    wind_direction: str | None = Form(None),
    water_access: str | None = Form(None),
    photo_evidence: list[UploadFile] = File(...),
    ranger: dict = Depends(auth.require_role("admin", "ranger")),
) -> ReportResponse:
    store = report_store()

    # --- Idempotency: offline sync workers may re-send the same client_id ---
    existing = store.find_one("client_id", client_id)
    if existing:
        response.status_code = status.HTTP_200_OK
        return ReportResponse(
            report_id=existing["report_id"],
            status=existing["status"],
            synced_at=existing["synced_at"],
            dashboard_broadcast=True,
        )

    # --- Validate photo evidence (PRD: bukti visual wajib dari kamera in-app) ---
    if len(photo_evidence) < MIN_PHOTOS_PER_REPORT:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail="Minimal 1 foto bukti wajib dilampirkan.",
        )
    if len(photo_evidence) > MAX_PHOTOS_PER_REPORT:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail=f"Maksimal {MAX_PHOTOS_PER_REPORT} foto per laporan.",
        )

    report_id = store.next_daily_sequence_id("REP", "report_id")
    saved_paths: list[str] = []
    for index, upload in enumerate(photo_evidence, start=1):
        content_type = (upload.content_type or "").lower()
        if content_type not in ALLOWED_PHOTO_TYPES:
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                detail=f"Tipe file foto tidak didukung: {content_type or 'unknown'}",
            )
        data = await upload.read()
        if len(data) == 0:
            raise HTTPException(
                status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
                detail=f"File foto #{index} kosong.",
            )
        if len(data) > MAX_PHOTO_SIZE_MB * 1024 * 1024:
            raise HTTPException(
                status_code=status.HTTP_413_REQUEST_ENTITY_TOO_LARGE,
                detail=f"Ukuran foto #{index} melebihi batas {MAX_PHOTO_SIZE_MB} MB.",
            )
        extension = ".png" if content_type == "image/png" else ".jpg"
        target_dir = UPLOADS_DIR / report_id
        target_dir.mkdir(parents=True, exist_ok=True)
        target = target_dir / f"photo_{index:02d}{extension}"
        target.write_bytes(data)
        saved_paths.append(f"uploads/{report_id}/{target.name}")

    synced_at = utcnow_iso()
    record = {
        "report_id": report_id,
        "client_id": client_id,
        "ranger_id": ranger["ranger_id"],
        "ranger_name": ranger["full_name"],
        "badge_id": ranger["badge_id"],
        "squad_number": ranger["squad_number"],
        "base_camp": ranger["base_camp"],
        "hotspot_id": hotspot_id,
        "latitude": latitude,
        "longitude": longitude,
        "gps_accuracy_m": gps_accuracy_m,
        "urgency_status": urgency_status.value,
        "description": description,
        "estimated_area_m2": estimated_area_m2,
        "vegetation_type": vegetation_type,
        "wind_direction": wind_direction,
        "water_access": water_access,
        "photos": saved_paths,
        "status": _STATUS_BY_URGENCY[urgency_status],
        "synced_at": synced_at,
        "server_received_at": synced_at,
    }
    store.add(record)
    alert_bus.publish_threadsafe("report.created", record)

    # A ground-check report closes the ranger's matching dispatch task.
    completed = dispatch_service.complete_for_report(
        ranger["ranger_id"], hotspot_id, report_id
    )
    if completed is not None:
        alert_bus.publish_threadsafe("dispatch.updated", completed)

    return ReportResponse(
        report_id=report_id,
        status=record["status"],
        synced_at=synced_at,
        dashboard_broadcast=True,
    )


@router.get("")
def list_reports(
    ranger_id: str | None = Query(None),
    status_filter: str | None = Query(None, alias="status"),
    limit: int = Query(50, ge=1, le=500),
    ranger: dict = Depends(auth.get_current_ranger),
) -> list[dict]:
    """Extension endpoint (not in PRD table) — useful for QA and the dashboard."""
    # Ranger hanya boleh melihat laporannya sendiri; admin/operator melihat semua.
    if ranger.get("role") == "ranger":
        ranger_id = ranger["ranger_id"]
    items = report_store().items
    if ranger_id:
        items = [item for item in items if item.get("ranger_id") == ranger_id]
    if status_filter:
        items = [item for item in items if item.get("status") == status_filter]
    items = sorted(items, key=lambda item: str(item.get("synced_at", "")), reverse=True)
    return items[:limit]
