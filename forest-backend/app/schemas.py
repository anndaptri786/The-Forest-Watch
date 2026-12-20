"""Pydantic schemas mirroring the API contracts in PRD Section 5."""

from datetime import datetime
from enum import Enum
from typing import Optional

from pydantic import BaseModel, Field


class RiskLevel(str, Enum):
    """Risk classification — PRD Section 4.1B."""

    CRITICAL = "CRITICAL"
    WARNING = "WARNING"
    LOW = "LOW"


class UrgencyStatus(str, Enum):
    """Field urgency classified by the ranger — PRD Section 4.2."""

    TERKENDALI = "TERKENDALI"
    BUTUH_BANTUAN = "BUTUH_BANTUAN"
    DARURAT_EVAKUASI = "DARURAT_EVAKUASI"


class WaterAccess(str, Enum):
    """Water source proximity (PRD Section 4.2: akses sumber air)."""

    NEAR = "NEAR"  # < 100 m
    MEDIUM = "MEDIUM"  # 100 - 500 m
    FAR = "FAR"  # > 500 m


class LoginRequest(BaseModel):
    badge_id: str = Field(..., min_length=3)
    pin: str = Field(..., min_length=4)


class RangerProfile(BaseModel):
    ranger_id: str
    badge_id: str
    full_name: str
    squad_number: str
    base_camp: str
    role: str


class TokenResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"
    expires_in: int
    ranger: RangerProfile


class RegisterRequest(BaseModel):
    """Pendaftaran mandiri (operator/ranger) — akun masuk antrean pending."""

    badge_id: str = Field(..., min_length=3, max_length=40)
    full_name: str = Field(..., min_length=2, max_length=80)
    role: str = Field(..., examples=["ranger", "operator"])
    pin: str = Field(..., min_length=4, max_length=8)
    squad_number: Optional[str] = Field(None, max_length=60)
    base_camp: Optional[str] = Field(None, max_length=80)


class AccountCreateRequest(RegisterRequest):
    """Admin membuat akun langsung aktif."""


class AccountUpdateRequest(BaseModel):
    role: str = Field(..., examples=["operator", "ranger"])


class ResetPinRequest(BaseModel):
    pin: str = Field(..., min_length=4, max_length=8)


class AccountResponse(BaseModel):
    account_id: str
    badge_id: str
    full_name: str
    squad_number: str
    base_camp: str
    role: str
    status: str
    base_location: Optional[dict] = None
    created_at: Optional[str] = None
    created_by: Optional[str] = None
    approved_at: Optional[str] = None
    approved_by: Optional[str] = None
    last_login_at: Optional[str] = None


class MessageResponse(BaseModel):
    message: str


class HealthResponse(BaseModel):
    status: str
    service: str
    version: str
    storage: str
    time: datetime


class HotspotIngest(BaseModel):
    """Payload for POST /api/v1/hotspots (satellite ingest pipeline)."""

    latitude: float = Field(..., ge=-90, le=90)
    longitude: float = Field(..., ge=-180, le=180)
    brightness: float = Field(..., description="Brightness temperature in Kelvin")
    confidence: int = Field(..., ge=0, le=100, description="Sensor confidence (%)")
    satellite_source: str = Field(..., examples=["VIIRS-SNPP", "MODIS-AQUA"])
    acquired_at: datetime
    external_id: Optional[str] = Field(
        None, description="Idempotency key from the satellite ingest pipeline"
    )


class HotspotRecord(BaseModel):
    hotspot_id: str
    latitude: float
    longitude: float
    brightness: float
    confidence: int
    satellite_source: str
    acquired_at: datetime
    is_inside_geofence: bool
    conservation_area: Optional[str] = None
    risk_level: RiskLevel
    action_required: str
    alert_dispatched: bool
    created_at: datetime
    external_id: Optional[str] = None


class HotspotIngestResponse(BaseModel):
    """Response for POST /api/v1/hotspots (PRD Section 5.1)."""

    hotspot_id: str
    is_inside_geofence: bool
    conservation_area: Optional[str]
    risk_level: RiskLevel
    action_required: str
    alert_dispatched: bool


class ReportResponse(BaseModel):
    """Response for POST /api/v1/reports (PRD Section 5.1)."""

    report_id: str
    status: str
    synced_at: datetime
    dashboard_broadcast: bool


class DashboardSummary(BaseModel):
    total_hotspots: int
    critical_alerts: int
    warning_alerts: int
    low_monitoring: int
    total_reports: int
    reports_today: int
    active_rangers: int
    pending_ground_checks: int
    last_updated: datetime


class SimulateHotspotRequest(BaseModel):
    """Dev tool: generate a synthetic hotspot reading for testing."""

    inside_geofence: Optional[bool] = Field(
        None, description="Force inside/outside conservation area; random when omitted"
    )
    brightness: Optional[float] = None
    confidence: Optional[int] = Field(None, ge=0, le=100)
    satellite_source: Optional[str] = "VIIRS-SNPP"


# ---------------------------------------------------------------------------
# Fase 2 — Dispatching (PRD roadmap: Modul Dispatching)
# ---------------------------------------------------------------------------


class DispatchStatus(str, Enum):
    PENDING = "PENDING"
    ACCEPTED = "ACCEPTED"
    EN_ROUTE = "EN_ROUTE"
    COMPLETED = "COMPLETED"
    DECLINED = "DECLINED"
    CANCELLED = "CANCELLED"


class DispatchCreateRequest(BaseModel):
    """Manual dispatch created by Pusdalops (admin)."""

    hotspot_id: str
    ranger_id: Optional[str] = Field(
        None, description="Target ranger; auto-picked when omitted"
    )
    priority: Optional[RiskLevel] = None
    notes: Optional[str] = None
    deadline_minutes: Optional[int] = Field(None, ge=5, le=1440)


class DispatchActionRequest(BaseModel):
    """Body for accept/complete/decline/cancel actions."""

    notes: Optional[str] = None
    report_id: Optional[str] = None
    # ID dari antrean offline; membuat retry aman (idempotent).
    client_action_id: Optional[str] = Field(None, min_length=8, max_length=64)


class DispatchRecord(BaseModel):
    dispatch_id: str
    hotspot_id: str
    hotspot_latitude: float
    hotspot_longitude: float
    conservation_area: Optional[str] = None
    priority: RiskLevel
    ranger_id: str
    ranger_name: str
    squad_number: str
    status: DispatchStatus
    assigned_at: datetime
    accepted_at: Optional[datetime] = None
    started_at: Optional[datetime] = None
    completed_at: Optional[datetime] = None
    closed_at: Optional[datetime] = None
    deadline_at: Optional[datetime] = None
    distance_from_base_km: Optional[float] = None
    report_id: Optional[str] = None
    notes: Optional[str] = None
    source: str = "MANUAL"
    created_at: datetime


# ---------------------------------------------------------------------------
# Fase 3 — IoT sensor towers
# ---------------------------------------------------------------------------


class SensorStatus(str, Enum):
    ONLINE = "ONLINE"
    OFFLINE = "OFFLINE"
    ALERT = "ALERT"


class SensorReadingIn(BaseModel):
    """Payload sent by a tower firmware (POST /api/v1/sensors/readings)."""

    sensor_id: str
    temperature_c: float
    humidity_pct: float = Field(..., ge=0, le=100)
    pm25_ugm3: float = Field(..., ge=0)
    wind_speed_kmh: float = Field(..., ge=0)
    smoke_index: Optional[float] = Field(None, ge=0)
    battery_pct: float = Field(..., ge=0, le=100)
    recorded_at: Optional[datetime] = None


class SensorReading(BaseModel):
    sensor_id: str
    recorded_at: datetime
    received_at: datetime
    temperature_c: float
    humidity_pct: float
    pm25_ugm3: float
    wind_speed_kmh: float
    smoke_index: Optional[float] = None
    battery_pct: float


class SensorDevice(BaseModel):
    sensor_id: str
    name: str
    latitude: float
    longitude: float
    conservation_area: str
    status: SensorStatus
    battery_pct: Optional[float] = None
    last_seen: Optional[datetime] = None
    firmware: Optional[str] = None
    latest_reading: Optional[SensorReading] = None


class SensorReadingResponse(BaseModel):
    reading: SensorReading
    sensor_status: SensorStatus
    alert_triggered: bool
    alert_reasons: list[str] = Field(default_factory=list)


class SimulateSensorAlertRequest(BaseModel):
    """Dev tool: push an alert-level reading from a registered tower."""

    sensor_id: Optional[str] = Field(None, description="Defaults to the first tower")
    temperature_c: Optional[float] = None
    pm25_ugm3: Optional[float] = None
    smoke_index: Optional[float] = None


# ---------------------------------------------------------------------------
# Fase 3 — Fire spread prediction
# ---------------------------------------------------------------------------


class WeatherSnapshot(BaseModel):
    wind_speed_kmh: float
    wind_direction_deg: float
    wind_direction_label: str
    humidity_pct: float
    temperature_c: float
    rainfall_mm: float


class SpreadHorizon(BaseModel):
    minutes: int
    label: str
    area_ha: float
    head_distance_m: float
    spread_rate_m_per_min: float
    polygon: dict


class SpreadPrediction(BaseModel):
    hotspot_id: str
    generated_at: datetime
    model_name: str
    model_version: str
    confidence: float
    weather: WeatherSnapshot
    summary: str
    horizons: list[SpreadHorizon]
    spread_bearing_deg: float
    spread_direction_label: str


# ---------------------------------------------------------------------------
# Realtime alert envelope + operations summary
# ---------------------------------------------------------------------------


class AlertEnvelope(BaseModel):
    event: str
    emitted_at: datetime
    data: dict


class OpsSummary(BaseModel):
    active_dispatches: int
    pending_dispatches: int
    sensors_total: int
    sensors_online: int
    sensors_alert: int
    reports_today: int
    last_updated: datetime
