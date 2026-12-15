"""Try the whole pipeline on a made-up session: uv run python -m coach.demo

Uses Gemini if COACH_GEMINI_API_KEY is set, otherwise quotes the sources.
"""

import sys

from coach.config import INDEX_DIR, Settings
from coach.embeddings import BgeEmbedder
from coach.llm import CoachModel, CoachModelError, ExtractiveCoach, GeminiCoach
from coach.models import Finding, SessionMetrics, StrokeSummary
from coach.retrieval import Retriever
from coach.service import CoachService
from coach.store import LocalStore

# A player whose smash slows down and who lands badly.
SESSION = SessionMetrics(
    strokes=[
        StrokeSummary(
            stroke_type="smash",
            count=12,
            swing_kmh=[43, 42, 44, 43, 41, 40, 39, 38, 37, 36, 35, 34],
        )
    ],
    findings=[Finding(stroke_type="smash", issue="unstable_landing")],
)


def main() -> None:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")  # Windows terminals
    settings = Settings()
    api_key = settings.gemini_api_key.get_secret_value()
    model: CoachModel = (
        GeminiCoach(api_key, settings.gemini_model) if api_key else ExtractiveCoach()
    )
    retriever = Retriever(LocalStore.load(INDEX_DIR), BgeEmbedder())
    try:
        answer = CoachService(retriever, model).advise(SESSION)
    except CoachModelError as error:
        sys.exit(f"{error}. Reason: {error.__cause__}")

    print(f"Model: {answer.model}, dropped tips: {answer.dropped_tips}\n")
    for tip in answer.tips:
        print(f"- {tip.text}")
        # Two excerpts of the same paper are shown as one source.
        sources = [f"{s.attribution}, {s.title} ({s.url})" for s in tip.sources]
        for source in dict.fromkeys(sources):
            print(f"    Source: {source}")


if __name__ == "__main__":
    main()
