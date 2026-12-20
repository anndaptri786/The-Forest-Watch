"""Fire spread prediction endpoints (Fase 3)."""

from fastapi import APIRouter, Depends, HTTPException, status

from app.schemas import SpreadPrediction
from app.services import auth
from app.services.spread_prediction import predict
from app.services.store import hotspot_store

router = APIRouter(prefix="/api/v1/predictions", tags=["predictions"])


@router.get("/{hotspot_id}", response_model=SpreadPrediction)
def predict_spread(
    hotspot_id: str,
    ranger: dict = Depends(auth.get_current_ranger),
) -> SpreadPrediction:
    hotspot = hotspot_store().find_one("hotspot_id", hotspot_id)
    if hotspot is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Hotspot {hotspot_id} tidak ditemukan.",
        )
    return SpreadPrediction(**predict(hotspot))
