"""Configuration for the mock Core Backend Service.

Mirrors the Tech Stack defined in PRD Section 3 (Python + FastAPI + Shapely).
"""

from pathlib import Path

# forest-backend/
BASE_DIR = Path(__file__).resolve().parent.parent
SEED_DIR = Path(__file__).resolve().parent / "seed"
DATA_DIR = BASE_DIR / "data"
UPLOADS_DIR = BASE_DIR / "uploads"

# Dev-only JWT settings.
# NFR (PRD Section 6): replace with proper secret management in production.
JWT_SECRET = "forest-watch-dev-secret-change-me"
JWT_ALGORITHM = "HS256"
JWT_EXPIRE_HOURS = 12

# Ground-check report photo constraints (PRD Section 4.2)
MIN_PHOTOS_PER_REPORT = 1
MAX_PHOTOS_PER_REPORT = 5
MAX_PHOTO_SIZE_MB = 10
ALLOWED_PHOTO_TYPES = {"image/jpeg", "image/jpg", "image/png"}

# --- Fase 2: dispatching ---------------------------------------------------
# Deadline ground-check otomatis per tingkat prioritas (menit).
DISPATCH_DEADLINE_MINUTES = {"CRITICAL": 30, "WARNING": 120, "LOW": 240}

# --- Fase 3: IoT sensor towers --------------------------------------------
# Nilai ambang yang memicu alert sensor (PRD Fase 3 — integrasi sensor IoT).
SENSOR_TEMP_ALERT_C = 60.0
SENSOR_PM25_ALERT_UGM3 = 150.0
SENSOR_SMOKE_ALERT_INDEX = 80.0
SENSOR_OFFLINE_AFTER_MINUTES = 120

# Dev-only shared key for tower ingest (POST /api/v1/sensors/readings).
SENSOR_INGEST_KEY = "forest-watch-iot-dev-key"

SERVICE_NAME = "The Forest Watch — Mock Core Backend"
SERVICE_VERSION = "1.1.0"
