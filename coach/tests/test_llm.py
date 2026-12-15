from types import SimpleNamespace
from typing import Any

import pytest

from coach.llm import CoachModelError, GeminiCoach
from coach.models import SessionMetrics, StrokeSummary
from coach.prompt import build_prompt
from conftest import make_chunk

PROMPT = build_prompt(
    SessionMetrics(strokes=[StrokeSummary(stroke_type="smash", count=1)]),
    [make_chunk("elbow", "Elbow extension speeds up the smash.")],
)


def coach_replying(reply: str | Exception | None) -> tuple[GeminiCoach, dict[str, Any]]:
    """A GeminiCoach whose network call is replaced, and what it was sent."""
    sent: dict[str, Any] = {}

    def generate_content(**arguments: Any) -> SimpleNamespace:  # noqa: ANN401
        sent.update(arguments)
        if isinstance(reply, Exception):
            raise reply
        return SimpleNamespace(text=reply)

    coach = GeminiCoach("fake-key", "gemini-test")
    fake = SimpleNamespace(models=SimpleNamespace(generate_content=generate_content))
    coach._client = fake  # type: ignore[assignment]
    return coach, sent


def test_reply_is_parsed_and_rules_are_sent_as_system_text() -> None:
    reply = '{"tips": [{"text": "Extend", "cited": ["C1"], "stroke_type": "smash"}]}'
    coach, sent = coach_replying(reply)
    assert coach.generate(PROMPT).tips[0].cited == ["C1"]
    assert sent["config"].system_instruction == PROMPT.system
    assert "Elbow extension" in sent["contents"]


@pytest.mark.parametrize(
    "reply",
    [None, "not json", '{"tips": [{"text": ""}]}', TimeoutError("slow")],
    ids=["blocked", "not-json", "wrong-shape", "network"],
)
def test_every_failure_becomes_one_error_type(reply: str | Exception | None) -> None:
    coach, _ = coach_replying(reply)
    with pytest.raises(CoachModelError):
        coach.generate(PROMPT)
