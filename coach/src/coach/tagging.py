"""Decide which stroke a chunk is about by counting words.

Search filters on this tag, so it is only set when one stroke clearly wins.
Everything else stays "general"."""

import re
from collections.abc import Mapping

from coach.models import StrokeType

_STROKES: Mapping[StrokeType, re.Pattern[str]] = {
    "smash": re.compile(r"\bsmash\w*", re.I),
    "clear": re.compile(r"\b(?:forehand|backhand|overhead|defensive) clears?\b"
                        r"|\bclear (?:shot|stroke)s?\b|\bclears\b", re.I),
    "drop": re.compile(r"\bdrop[- ]?shots?\b", re.I),
    "net_shot": re.compile(r"\bnet[- ]?shots?\b|\bnet kills?\b", re.I),
    "lift": re.compile(r"\b(?:net )?lifts\b|\blobs?\b", re.I),
    "drive": re.compile(r"\bdrives\b|\bdrive (?:shot|stroke)s?\b", re.I),
    "serve": re.compile(r"\bserv(?:e|es|ing|ice|ices|er)\b", re.I),
}  # fmt: skip
_MIN_HITS = 2
_HEADING_WEIGHT = 2


def tag_stroke(content: str, title: str = "", heading: str = "") -> StrokeType:
    headings = f"{title} {heading}"
    hits: dict[StrokeType, int] = {
        stroke: len(p.findall(content)) + _HEADING_WEIGHT * len(p.findall(headings))
        for stroke, p in _STROKES.items()
    }
    best = max(hits, key=lambda stroke: hits[stroke])
    is_dominant = hits[best] >= _MIN_HITS and hits[best] * 2 > sum(hits.values())
    return best if is_dominant else "general"
