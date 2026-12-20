"""Spatial geofencing — Point-in-Polygon validation.

PRD Section 4.1A: conservation-area boundaries stored as GeoJSON polygons and
validated with Shapely's efficient PIP operations.
"""

import json
import random
from pathlib import Path

from shapely.geometry import Point, shape

from app.config import SEED_DIR


class GeofenceService:
    """Validates coordinates against conservation-area polygons (GeoJSON)."""

    def __init__(self, geojson_path: Path):
        with open(geojson_path, encoding="utf-8") as fh:
            data = json.load(fh)
        self._areas: list[tuple[str, object]] = []
        for feature in data.get("features", []):
            geometry = shape(feature["geometry"])
            name = feature.get("properties", {}).get("name", "Unknown Area")
            self._areas.append((name, geometry))

    @property
    def area_names(self) -> list[str]:
        return [name for name, _ in self._areas]

    def check(self, latitude: float, longitude: float) -> tuple[bool, str | None]:
        """Point-in-Polygon test.

        Returns:
            (is_inside, conservation_area_name). Area name is None when outside.
        """
        point = Point(longitude, latitude)  # GeoJSON coordinate order: lon, lat
        for name, geometry in self._areas:
            if geometry.contains(point) or geometry.touches(point):
                return True, name
        return False, None

    def sample_point(self, inside: bool) -> tuple[float, float]:
        """Sample a random (lat, lon) inside or outside the conservation areas.

        Used by the /simulate endpoint for testing mobile alerts.
        """
        if not self._areas:
            raise RuntimeError("No conservation areas loaded")
        if inside:
            for _ in range(500):
                _, geometry = random.choice(self._areas)
                minx, miny, maxx, maxy = geometry.bounds
                lon = random.uniform(minx, maxx)
                lat = random.uniform(miny, maxy)
                if geometry.contains(Point(lon, lat)):
                    return lat, lon
            centroid = self._areas[0][1].centroid  # fallback (practically unreachable)
            return centroid.y, centroid.x

        margin = 0.25
        minx = min(g.bounds[0] for _, g in self._areas) - margin
        miny = min(g.bounds[1] for _, g in self._areas) - margin
        maxx = max(g.bounds[2] for _, g in self._areas) + margin
        maxy = max(g.bounds[3] for _, g in self._areas) + margin
        for _ in range(500):
            lon = random.uniform(minx, maxx)
            lat = random.uniform(miny, maxy)
            if not self.check(lat, lon)[0]:
                return lat, lon
        return miny, minx  # fallback (practically unreachable)


_geofence: GeofenceService | None = None


def get_geofence() -> GeofenceService:
    """Lazy singleton for the geofence service."""
    global _geofence
    if _geofence is None:
        _geofence = GeofenceService(SEED_DIR / "conservation_areas.geojson")
    return _geofence
