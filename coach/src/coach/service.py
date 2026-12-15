"""The whole online path: metrics -> search -> model -> checked answer."""

from collections.abc import Mapping

from coach.llm import CoachModel
from coach.models import (
    Chunk,
    CitedSource,
    CoachAnswer,
    CoachTip,
    DraftAnswer,
    SessionMetrics,
)
from coach.prompt import build_prompt
from coach.queries import build_queries, detect_fatigue
from coach.retrieval import Retriever, fuse

CONTEXT_CHUNKS = 5
_EXCERPT_CHARS = 280


def check_citations(
    draft: DraftAnswer, labels: Mapping[str, Chunk]
) -> tuple[list[CoachTip], int]:
    """Keeps a tip only if it cites something and every label was in the
    prompt. This proves the source exists, not that it supports the tip."""
    tips = [
        CoachTip(
            text=tip.text,
            stroke_type=tip.stroke_type,
            sources=[_cite(labels[label]) for label in dict.fromkeys(tip.cited)],
        )
        for tip in draft.tips
        if tip.cited and all(label in labels for label in tip.cited)
    ]
    return tips, len(draft.tips) - len(tips)


class CoachService:
    def __init__(self, retriever: Retriever, model: CoachModel) -> None:
        self._retriever = retriever
        self._model = model

    def advise(self, metrics: SessionMetrics) -> CoachAnswer:
        # The model sees the findings worked out here too, not only the app's.
        findings = list(dict.fromkeys([*detect_fatigue(metrics), *metrics.findings]))
        metrics = metrics.model_copy(update={"findings": findings})
        chunks = self._retrieve(metrics)
        if not chunks:
            return CoachAnswer(tips=[], model=self._model.name, dropped_tips=0)
        prompt = build_prompt(metrics, chunks)
        tips, dropped = check_citations(self._model.generate(prompt), prompt.labels)
        return CoachAnswer(tips=tips, model=self._model.name, dropped_tips=dropped)

    def _retrieve(self, metrics: SessionMetrics) -> list[Chunk]:
        rankings = [
            self._retriever.search(query.text, query.stroke_type)
            for query in build_queries(metrics)
        ]
        return fuse(rankings)[:CONTEXT_CHUNKS]


def _cite(chunk: Chunk) -> CitedSource:
    text = chunk.content
    if len(text) > _EXCERPT_CHARS:
        text = text[:_EXCERPT_CHARS].rsplit(" ", 1)[0] + "…"
    return CitedSource(
        chunk_key=chunk.chunk_key,
        title=chunk.title,
        heading_path=chunk.heading_path,
        url=chunk.url,
        license=chunk.license,
        attribution=chunk.attribution,
        excerpt=text,
    )
