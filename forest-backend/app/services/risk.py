"""Automated Risk Matrix — PRD Section 4.1B.

| Level    | Condition                                              | Indication                        |
|----------|--------------------------------------------------------|-----------------------------------|
| CRITICAL | brightness > 350 K AND confidence >= 80% (inside area) | Active, spreading fire            |
| WARNING  | brightness > 320 K OR confidence >= 60% (inside area)  | Pre-fire thermal anomaly          |
| LOW      | brightness <= 320 K OR outside conservation area       | Non-conservation anomaly / log    |
"""

from app.schemas import RiskLevel

CRITICAL_TEMP_K = 350.0
CRITICAL_CONFIDENCE = 80
WARNING_TEMP_K = 320.0
WARNING_CONFIDENCE = 60

_ACTION_BY_RISK = {
    RiskLevel.CRITICAL: "IMMEDIATE_GROUND_CHECK",
    RiskLevel.WARNING: "SCHEDULE_GROUND_CHECK_2H",
    RiskLevel.LOW: "LOG_ONLY",
}


def classify_risk(brightness: float, confidence: int, is_inside_geofence: bool) -> RiskLevel:
    """Classify hotspot threat level from thermal + sensor parameters."""
    if not is_inside_geofence:
        return RiskLevel.LOW
    if brightness > CRITICAL_TEMP_K and confidence >= CRITICAL_CONFIDENCE:
        return RiskLevel.CRITICAL
    if brightness > WARNING_TEMP_K or confidence >= WARNING_CONFIDENCE:
        return RiskLevel.WARNING
    return RiskLevel.LOW


def action_for(risk_level: RiskLevel) -> str:
    """Automatic action protocol for a given risk level."""
    return _ACTION_BY_RISK[risk_level]
