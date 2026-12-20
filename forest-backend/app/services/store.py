"""JSON-file backed storage for the mock backend (zero external dependencies).

The real backend will use a proper database; this store keeps the mock
inspectable and trivially resettable (delete the data/ folder).
"""

import json
import os
import threading
from datetime import datetime, timezone
from pathlib import Path

from app.config import DATA_DIR, SEED_DIR


def utcnow_iso() -> str:
    """Current UTC time as ISO-8601 with Z suffix (e.g. 2026-10-20T10:15:00Z)."""
    return datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


class JsonListStore:
    """Thread-safe JSON list persisted to disk with atomic writes."""

    def __init__(self, path: Path, seed_path: Path | None = None):
        self._path = path
        self._lock = threading.RLock()
        path.parent.mkdir(parents=True, exist_ok=True)
        if not path.exists():
            initial = []
            if seed_path is not None and seed_path.exists():
                initial = json.loads(seed_path.read_text(encoding="utf-8"))
            path.write_text(json.dumps(initial, indent=2, ensure_ascii=False), encoding="utf-8")
        self._items: list[dict] = json.loads(path.read_text(encoding="utf-8"))

    @property
    def items(self) -> list[dict]:
        with self._lock:
            return list(self._items)

    def add(self, item: dict) -> dict:
        with self._lock:
            self._items.append(item)
            self._persist()
            return item

    def find_one(self, field: str, value) -> dict | None:
        with self._lock:
            for item in self._items:
                if item.get(field) == value:
                    return dict(item)
        return None

    def find_many(self, field: str, value) -> list[dict]:
        with self._lock:
            return [dict(item) for item in self._items if item.get(field) == value]

    def update_one(self, field: str, value, updates: dict) -> dict | None:
        """Update the first item matching ``field == value``; returns a copy."""
        with self._lock:
            for item in self._items:
                if item.get(field) == value:
                    item.update(updates)
                    self._persist()
                    return dict(item)
        return None

    def count(self) -> int:
        with self._lock:
            return len(self._items)

    def next_daily_sequence_id(self, prefix: str, id_field: str) -> str:
        """Sequential IDs like HS-20261020-0090 / REP-20261020-0015."""
        with self._lock:
            date_part = datetime.now(timezone.utc).strftime("%Y%m%d")
            full_prefix = f"{prefix}-{date_part}-"
            seqs: list[int] = []
            for item in self._items:
                value = str(item.get(id_field, ""))
                if value.startswith(full_prefix):
                    tail = value.rsplit("-", 1)[-1]
                    if tail.isdigit():
                        seqs.append(int(tail))
            next_seq = max(seqs) + 1 if seqs else 1
            return f"{full_prefix}{next_seq:04d}"

    def _persist(self) -> None:
        tmp = self._path.with_suffix(".tmp")
        tmp.write_text(json.dumps(self._items, indent=2, ensure_ascii=False), encoding="utf-8")
        os.replace(tmp, self._path)


_hotspot_store: JsonListStore | None = None
_report_store: JsonListStore | None = None
_dispatch_store: JsonListStore | None = None
_sensor_store: JsonListStore | None = None
_sensor_reading_store: JsonListStore | None = None


def init_stores() -> None:
    """Create runtime data files (seeded on first boot)."""
    global _hotspot_store, _report_store, _dispatch_store, _sensor_store, _sensor_reading_store
    if _hotspot_store is None:
        _hotspot_store = JsonListStore(DATA_DIR / "hotspots.json", SEED_DIR / "hotspots.json")
    if _report_store is None:
        _report_store = JsonListStore(DATA_DIR / "reports.json", SEED_DIR / "reports.json")
    if _dispatch_store is None:
        _dispatch_store = JsonListStore(
            DATA_DIR / "dispatches.json", SEED_DIR / "dispatches.json"
        )
    if _sensor_store is None:
        _sensor_store = JsonListStore(DATA_DIR / "sensors.json", SEED_DIR / "sensors.json")
    if _sensor_reading_store is None:
        _sensor_reading_store = JsonListStore(DATA_DIR / "sensor_readings.json")


def hotspot_store() -> JsonListStore:
    init_stores()
    assert _hotspot_store is not None
    return _hotspot_store


def report_store() -> JsonListStore:
    init_stores()
    assert _report_store is not None
    return _report_store


def dispatch_store() -> JsonListStore:
    init_stores()
    assert _dispatch_store is not None
    return _dispatch_store


def sensor_store() -> JsonListStore:
    init_stores()
    assert _sensor_store is not None
    return _sensor_store


def sensor_reading_store() -> JsonListStore:
    init_stores()
    assert _sensor_reading_store is not None
    return _sensor_reading_store
