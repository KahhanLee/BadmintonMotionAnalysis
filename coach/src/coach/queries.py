"""Turn session measurements into search queries. The player types nothing."""

from collections.abc import Mapping

from coach.models import Finding, Frozen, Issue, SessionMetrics, StrokeType

MAX_QUERIES = 3
# Speed loss from the first to the last third of a stroke's swings.
FATIGUE_DROP = 0.10
_MIN_SWINGS_FOR_FATIGUE = 9

_ISSUE_TEXT: Mapping[Issue, str] = {
    "slow_swing": "increase racket head speed and power",
    "low_contact_point": "contact point height above the head at impact",
    "bent_elbow_at_contact": "elbow extension and forearm rotation at impact",
    "little_trunk_rotation": "trunk and shoulder rotation, kinetic chain",
    "unstable_landing": "landing balance and knee injury risk",
    "poor_lunge": "lunge technique, knee and ankle loading",
    "late_split_step": "split step timing and first step",
    "speed_drops_when_tired": "effect of fatigue on performance",
}


class Query(Frozen):
    text: str
    stroke_type: StrokeType


def detect_fatigue(metrics: SessionMetrics) -> list[Finding]:
    findings: list[Finding] = []
    for stroke in metrics.strokes:
        speeds = stroke.swing_kmh
        if len(speeds) < _MIN_SWINGS_FOR_FATIGUE:
            continue
        third = len(speeds) // 3
        first, last = sum(speeds[:third]) / third, sum(speeds[-third:]) / third
        if first > 0 and (first - last) / first >= FATIGUE_DROP:
            findings.append(
                Finding(stroke_type=stroke.stroke_type, issue="speed_drops_when_tired")
            )
    return findings


def build_queries(metrics: SessionMetrics) -> list[Query]:
    """One query per problem, or one for the most-played stroke if none."""
    findings = list(dict.fromkeys(metrics.findings))
    if findings:
        return [
            Query(
                text=f"{_name(finding.stroke_type)} {_ISSUE_TEXT[finding.issue]}",
                stroke_type=finding.stroke_type,
            )
            for finding in findings[:MAX_QUERIES]
        ]
    top = max(metrics.strokes, key=lambda stroke: stroke.count)
    return [
        Query(text=f"{_name(top.stroke_type)} technique", stroke_type=top.stroke_type)
    ]


def _name(stroke: StrokeType) -> str:
    if stroke == "general":
        return "badminton"
    return "badminton " + stroke.replace("_", " ")
