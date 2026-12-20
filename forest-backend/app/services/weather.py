"""Deterministic mock weather provider for the spread prediction model.

No external weather API is called in the mock backend. Values are derived
from a seeded RNG keyed by hotspot + UTC date, so repeated requests within a
day return the same forecast (stable UI, reproducible demos).
"""

import random
from datetime import datetime, timezone

_COMPASS = [
    ("U", "utara"),
    ("TL", "timur laut"),
    ("T", "timur"),
    ("TG", "tenggara"),
    ("S", "selatan"),
    ("BD", "barat daya"),
    ("B", "barat"),
    ("BL", "barat laut"),
]


def direction_label(degrees: float) -> tuple[str, str]:
    """Return ``(abbreviation, full Indonesian word)`` for a bearing."""
    index = int(((degrees % 360) + 22.5) // 45) % 8
    return _COMPASS[index]


def get_weather(latitude: float, longitude: float, seed: str) -> dict:
    """Return a stable weather snapshot for the given point & day."""
    day = datetime.now(timezone.utc).strftime("%Y-%m-%d")
    rng = random.Random(f"{seed}|{day}|{latitude:.2f}|{longitude:.2f}")

    wind_speed = round(rng.uniform(4.0, 22.0), 1)
    wind_direction = round(rng.uniform(0.0, 360.0), 0)
    humidity = round(rng.uniform(45.0, 85.0), 1)
    temperature = round(rng.uniform(28.0, 36.0), 1)
    rainfall = 0.0
    if rng.random() < 0.18:
        rainfall = round(rng.uniform(0.5, 4.0), 1)

    return {
        "wind_speed_kmh": wind_speed,
        "wind_direction_deg": wind_direction,
        "wind_direction_label": direction_label(wind_direction)[0],
        "humidity_pct": humidity,
        "temperature_c": temperature,
        "rainfall_mm": rainfall,
    }
