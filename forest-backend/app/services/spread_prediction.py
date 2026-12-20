"""Fire spread prediction (Fase 3 — "AI Fire Spread Prediction").

The mock backend ships a transparent **elliptical heuristic model** rather
than a trained ML model: it blends satellite brightness/confidence with wind,
humidity and rainfall into a head/back/flank spread rate, then draws time
stepped ellipses with Shapely around the ignition point. The output is a
GeoJSON polygon per horizon, ready to overlay on the mobile map.

This keeps the API contract stable: a real prediction service can replace
:func:`predict` without touching routers or the Flutter client.
"""

import math
from datetime import datetime, timezone

from shapely import affinity
from shapely.geometry import Point

from app.services.weather import direction_label, get_weather

MODEL_NAME = "Elliptical Heuristic Spread"
MODEL_VERSION = "1.0.0"

HORIZONS_MINUTES = (30, 60, 120, 180, 360)
_METERS_PER_DEGREE_LAT = 111_320.0


def _spread_rates(hotspot: dict, weather: dict) -> tuple[float, float, float]:
    """Head/back/flank rates in metres per minute."""
    brightness = float(hotspot.get("brightness", 330.0))
    confidence = float(hotspot.get("confidence", 70.0))

    base_rate = 0.6 + max(0.0, brightness - 300.0) * 0.03 + (confidence / 100.0) * 1.2
    humidity_factor = max(0.35, 1.35 - float(weather["humidity_pct"]) / 100.0)
    wind_factor = 1.0 + (float(weather["wind_speed_kmh"]) / 18.0) * 1.6
    rain_factor = 0.25 if float(weather["rainfall_mm"]) > 1.0 else 1.0

    head = base_rate * humidity_factor * wind_factor * rain_factor
    return head, head * 0.25, head * 0.55


def _confidence(hotspot: dict, weather: dict) -> float:
    confidence = 0.55 + 0.35 * (float(hotspot.get("confidence", 70.0)) / 100.0)
    confidence -= max(0.0, float(weather["humidity_pct"]) - 40.0) / 400.0
    if float(weather["rainfall_mm"]) > 1.0:
        confidence -= 0.15
    return round(max(0.35, min(0.92, confidence)), 2)


def _ellipse_geojson(
    latitude: float,
    longitude: float,
    *,
    head_m: float,
    back_m: float,
    flank_m: float,
    spread_bearing_deg: float,
) -> dict:
    """Build a GeoJSON polygon whose back edge touches the ignition point."""
    major = (head_m + back_m) / 2.0
    offset = (head_m - back_m) / 2.0

    unit = Point(0.0, 0.0).buffer(1.0, quad_segs=48)
    ellipse = affinity.scale(unit, xfact=major, yfact=flank_m, origin=(0.0, 0.0))
    ellipse = affinity.translate(ellipse, xoff=offset)
    # Shapely rotates counter-clockwise; bearings grow clockwise from north.
    ellipse = affinity.rotate(ellipse, -spread_bearing_deg, origin=(0.0, 0.0))

    lon_scale = _METERS_PER_DEGREE_LAT * math.cos(math.radians(latitude))
    coordinates = [
        [round(longitude + x / lon_scale, 6), round(latitude + y / _METERS_PER_DEGREE_LAT, 6)]
        for x, y in ellipse.exterior.coords
    ]
    return {"type": "Polygon", "coordinates": [coordinates]}


def _label(minutes: int) -> str:
    if minutes < 60:
        return f"{minutes} menit"
    hours = minutes // 60
    return f"{hours} jam"


def predict(hotspot: dict) -> dict:
    """Return the full prediction payload for a hotspot record."""
    latitude = float(hotspot["latitude"])
    longitude = float(hotspot["longitude"])
    weather = get_weather(latitude, longitude, seed=str(hotspot["hotspot_id"]))

    head_rate, back_rate, flank_rate = _spread_rates(hotspot, weather)
    # Wind direction is where the wind comes FROM; fire spreads the opposite way.
    spread_bearing = (float(weather["wind_direction_deg"]) + 180.0) % 360.0
    spread_abbr, spread_word = direction_label(spread_bearing)

    horizons: list[dict] = []
    for minutes in HORIZONS_MINUTES:
        head_m = head_rate * minutes
        back_m = back_rate * minutes
        flank_m = flank_rate * minutes
        geometry = _ellipse_geojson(
            latitude,
            longitude,
            head_m=head_m,
            back_m=back_m,
            flank_m=flank_m,
            spread_bearing_deg=spread_bearing,
        )
        area_ha = _ellipse_area_ha(head_m, back_m, flank_m)
        horizons.append(
            {
                "minutes": minutes,
                "label": _label(minutes),
                "area_ha": round(area_ha, 2),
                "head_distance_m": round(head_m, 1),
                "spread_rate_m_per_min": round(head_rate, 2),
                "polygon": geometry,
            }
        )

    reference = next(item for item in horizons if item["minutes"] == 120)
    summary = (
        f"Dalam 2 jam api diprediksi menyebar ke arah {spread_word} "
        f"sejauh ±{reference['head_distance_m']:.0f} m dari titik panas, "
        f"mencakup ±{reference['area_ha']:.1f} ha, dengan laju {head_rate:.1f} m/menit "
        f"(angin {weather['wind_speed_kmh']:.0f} km/jam dari {weather['wind_direction_label']}, "
        f"kelembapan {weather['humidity_pct']:.0f}%)."
    )
    if float(weather["rainfall_mm"]) > 1.0:
        summary += (
            f" Hujan {weather['rainfall_mm']:.1f} mm diperkirakan menahan laju sebaran."
        )

    return {
        "hotspot_id": hotspot["hotspot_id"],
        "generated_at": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "model_name": MODEL_NAME,
        "model_version": MODEL_VERSION,
        "confidence": _confidence(hotspot, weather),
        "weather": weather,
        "summary": summary,
        "horizons": horizons,
        "spread_bearing_deg": round(spread_bearing, 1),
        "spread_direction_label": spread_abbr,
    }


def _ellipse_area_ha(head_m: float, back_m: float, flank_m: float) -> float:
    major = (head_m + back_m) / 2.0
    return math.pi * major * flank_m / 10_000.0


__all__ = ["predict", "MODEL_NAME", "MODEL_VERSION", "HORIZONS_MINUTES"]
