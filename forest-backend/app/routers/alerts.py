"""Realtime alert delivery — WebSocket + replay endpoint (Fase 2).

Clients authenticate the socket with ``?token=<JWT>`` because browsers cannot
set an Authorization header on WebSocket handshakes. Every event is also kept
in a bounded in-memory buffer, exposed via ``GET /api/v1/alerts`` so a client
that reconnected can catch up.
"""

from datetime import datetime

from fastapi import APIRouter, Depends, Query, WebSocket, WebSocketDisconnect

from app.schemas import AlertEnvelope
from app.services import auth
from app.services.alert_bus import alert_bus
from app.services.store import utcnow_iso

router = APIRouter(tags=["alerts"])


@router.get("/api/v1/alerts", response_model=list[AlertEnvelope])
def recent_alerts(
    limit: int = Query(50, ge=1, le=100),
    since: datetime | None = Query(
        None, description="Only envelopes emitted after this ISO-8601 timestamp"
    ),
    ranger: dict = Depends(auth.get_current_ranger),
) -> list[AlertEnvelope]:
    return [AlertEnvelope(**item) for item in alert_bus.recent(limit=limit, since=since)]


@router.websocket("/ws/alerts")
async def alerts_socket(websocket: WebSocket, token: str | None = Query(None)) -> None:
    ranger = auth.ranger_from_token(token) if token else None
    if ranger is None:
        await websocket.close(code=1008)
        return

    await websocket.accept()
    queue = alert_bus.subscribe()
    try:
        await websocket.send_json(
            {
                "event": "connection.ready",
                "emitted_at": utcnow_iso(),
                "data": {"ranger_id": ranger["ranger_id"]},
            }
        )
        while True:
            envelope = await queue.get()
            await websocket.send_json(envelope)
    except WebSocketDisconnect:
        pass
    except RuntimeError:
        # Socket already closed by the peer while we were sending.
        pass
    finally:
        alert_bus.unsubscribe(queue)
