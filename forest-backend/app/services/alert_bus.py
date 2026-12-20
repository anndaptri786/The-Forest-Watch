"""In-process realtime alert bus (Fase 2 — websocket real-time alerting).

The mock backend has no message broker; a single uvicorn worker is enough for
demo purposes. Subscribers (WebSocket connections) receive every envelope,
and a small ring buffer allows late clients to catch up via
``GET /api/v1/alerts``.

Envelopes look like::

    {"event": "hotspot.created", "emitted_at": "...Z", "data": {...}}

Sync FastAPI endpoints run in a threadpool, so publishers use
:meth:`AlertBus.publish_threadsafe`, which hops back onto the event loop
bound during application startup.
"""

import asyncio
import threading
from collections import deque
from datetime import datetime, timezone
from typing import Any


def _utcnow_iso() -> str:
    return datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


class AlertBus:
    """Fan-out bus with a bounded replay buffer (single-process mock)."""

    def __init__(self, history: int = 100) -> None:
        self._subscribers: set[asyncio.Queue[dict[str, Any]]] = set()
        self._recent: deque[dict[str, Any]] = deque(maxlen=history)
        self._lock = threading.Lock()
        self._loop: asyncio.AbstractEventLoop | None = None

    # -- lifecycle ---------------------------------------------------------

    def bind_loop(self, loop: asyncio.AbstractEventLoop) -> None:
        """Called once from the application lifespan (main event loop)."""
        self._loop = loop

    # -- subscriptions -----------------------------------------------------

    def subscribe(self) -> asyncio.Queue[dict[str, Any]]:
        queue: asyncio.Queue[dict[str, Any]] = asyncio.Queue(maxsize=256)
        with self._lock:
            self._subscribers.add(queue)
        return queue

    def unsubscribe(self, queue: asyncio.Queue[dict[str, Any]]) -> None:
        with self._lock:
            self._subscribers.discard(queue)

    @property
    def subscriber_count(self) -> int:
        with self._lock:
            return len(self._subscribers)

    def recent(self, limit: int = 50, since: datetime | None = None) -> list[dict[str, Any]]:
        with self._lock:
            items = list(self._recent)
        if since is not None:
            if since.tzinfo is None:
                since = since.replace(tzinfo=timezone.utc)
            items = [
                item
                for item in items
                if datetime.fromisoformat(str(item["emitted_at"]).replace("Z", "+00:00")) > since
            ]
        return items[-limit:]

    # -- publishing --------------------------------------------------------

    def _envelope(self, event: str, data: dict[str, Any]) -> dict[str, Any]:
        return {"event": event, "emitted_at": _utcnow_iso(), "data": data}

    def _fanout(self, envelope: dict[str, Any]) -> None:
        with self._lock:
            subscribers = list(self._subscribers)
        for queue in subscribers:
            try:
                queue.put_nowait(envelope)
            except asyncio.QueueFull:
                # Slow client: drop the envelope for this subscriber only.
                pass

    def publish_threadsafe(self, event: str, data: dict[str, Any]) -> dict[str, Any]:
        """Publish from a worker thread (sync endpoints use this)."""
        envelope = self._envelope(event, data)
        with self._lock:
            self._recent.append(envelope)
            loop = self._loop
        if loop is not None and loop.is_running():
            loop.call_soon_threadsafe(self._fanout, envelope)
        else:
            self._fanout(envelope)
        return envelope

    async def publish(self, event: str, data: dict[str, Any]) -> dict[str, Any]:
        """Publish from async code (WebSocket routes / background tasks)."""
        envelope = self._envelope(event, data)
        with self._lock:
            self._recent.append(envelope)
        self._fanout(envelope)
        return envelope


alert_bus = AlertBus()
