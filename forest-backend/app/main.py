"""The Forest Watch — Mock Core Backend Service.

RESTful API mirroring the PRD Section 5 contracts for mobile & dashboard
development while the real backend is under construction.

Fase 2 (Robust Operations) adds WebSocket realtime alerts and dispatching;
Fase 3 (Smart Predictive) adds IoT tower ingestion and fire spread prediction.

Run (from forest-backend/):
    .venv\\Scripts\\python -m uvicorn app.main:app --host 0.0.0.0 --port 8081
"""

import asyncio
from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles

from app.config import SERVICE_NAME, SERVICE_VERSION, UPLOADS_DIR
from app.routers import (
    accounts,
    alerts,
    auth,
    dashboard,
    directory,
    dispatch,
    hotspots,
    predictions,
    reports,
    sensors,
    simulate,
)
from app.schemas import HealthResponse
from app.services import sensors as sensor_service
from app.services.alert_bus import alert_bus
from app.services.store import init_stores, utcnow_iso

init_stores()
sensor_service.ensure_runtime_seed()
UPLOADS_DIR.mkdir(parents=True, exist_ok=True)


@asynccontextmanager
async def lifespan(_: FastAPI):
    # Sync endpoints publish from worker threads; bind the loop for fan-out.
    alert_bus.bind_loop(asyncio.get_running_loop())
    yield


app = FastAPI(
    title=SERVICE_NAME,
    version=SERVICE_VERSION,
    description="Mock API for The Forest Watch mobile & dashboard development.",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.mount("/uploads", StaticFiles(directory=str(UPLOADS_DIR)), name="uploads")


@app.get("/", response_model=HealthResponse, tags=["health"])
def health() -> HealthResponse:
    """Health check — verifies server operation and storage connectivity (PRD)."""
    return HealthResponse(
        status="ok",
        service=SERVICE_NAME,
        version=SERVICE_VERSION,
        storage="connected",
        time=utcnow_iso(),
    )


@app.get(f"/api/v1/health", response_model=HealthResponse, tags=["health"])
def api_health() -> HealthResponse:
    """Health check untuk aplikasi mobile (tanpa auth)."""
    return health()


app.include_router(auth.router)
app.include_router(accounts.router)
app.include_router(hotspots.router)
app.include_router(reports.router)
app.include_router(dashboard.router)
app.include_router(simulate.router)
app.include_router(alerts.router)
app.include_router(dispatch.router)
app.include_router(directory.router)
app.include_router(sensors.router)
app.include_router(predictions.router)
