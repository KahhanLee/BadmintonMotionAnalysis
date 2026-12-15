"""Measure retrieval: uv run python -m coach.evaluate

Compares vector, keyword and hybrid search on the questions in
eval/gold.jsonl and writes the table to eval/results.md.
"""

import sys
import time
from collections.abc import Sequence
from statistics import mean
from typing import get_args

from coach.config import EVAL_DIR, INDEX_DIR
from coach.embeddings import BgeEmbedder
from coach.models import Frozen, StrokeType
from coach.retrieval import Method, Retriever
from coach.store import LocalStore

TOP_K = 5
_MRR_DEPTH = 10


class Question(Frozen):
    id: str
    query: str
    stroke_type: StrokeType
    relevant: list[str]
    """Keys of every chunk that helps answer the question."""


class Scores(Frozen):
    method: Method
    recall: float
    hit_rate: float
    mrr: float
    median_ms: float


def recall_at(found: Sequence[str], relevant: Sequence[str], k: int) -> float:
    """Share of the relevant chunks in the top k. With more than k relevant
    chunks, finding k of them counts as perfect."""
    hits = len(set(found[:k]) & set(relevant))
    return hits / min(len(relevant), k)


def reciprocal_rank(found: Sequence[str], relevant: Sequence[str]) -> float:
    """1 if the first result is relevant, 1/2 if the second is, and so on."""
    ranks = (1 / rank for rank, key in enumerate(found, start=1) if key in relevant)
    return next(ranks, 0.0)


def evaluate(
    retriever: Retriever, questions: Sequence[Question], method: Method
) -> Scores:
    recalls, ranks, times = [], [], []
    for question in questions:
        started = time.perf_counter()
        chunks = retriever.search(
            question.query, question.stroke_type, _MRR_DEPTH, method
        )
        times.append((time.perf_counter() - started) * 1000)
        found = [chunk.chunk_key for chunk in chunks]
        recalls.append(recall_at(found, question.relevant, TOP_K))
        ranks.append(reciprocal_rank(found, question.relevant))
    return Scores(
        method=method,
        recall=mean(recalls),
        hit_rate=mean(recall > 0 for recall in recalls),
        mrr=mean(ranks),
        median_ms=sorted(times)[len(times) // 2],
    )


def report(scores: Sequence[Scores], questions: int, chunks: int) -> str:
    rows = [
        f"| {s.method} | {s.recall:.2f} | {s.hit_rate:.2f} | {s.mrr:.2f} "
        f"| {s.median_ms:.0f} ms |"
        for s in scores
    ]
    return "\n".join(
        [
            f"{questions} questions, {chunks} chunks.",
            "",
            f"| Search | Recall@{TOP_K} | Hit rate@{TOP_K} | MRR@{_MRR_DEPTH} "
            "| Median time |",
            "|---|---|---|---|---|",
            *rows,
            "",
        ]
    )


def main() -> int:
    store = LocalStore.load(INDEX_DIR)
    lines = (EVAL_DIR / "gold.jsonl").read_text(encoding="utf-8").splitlines()
    questions = [Question.model_validate_json(line) for line in lines]

    missing = {key for q in questions for key in q.relevant} - {
        chunk.chunk_key for chunk in store.chunks
    }
    if missing:
        print(f"Labels point to unknown chunks: {sorted(missing)}", file=sys.stderr)
        return 1

    retriever = Retriever(store, BgeEmbedder())
    retriever.search("warm up")  # loads the model, so it isn't timed
    scores = [evaluate(retriever, questions, method) for method in get_args(Method)]
    table = report(scores, len(questions), len(store.chunks))
    (EVAL_DIR / "results.md").write_text(table, encoding="utf-8")
    print(table)
    return 0


if __name__ == "__main__":
    sys.exit(main())
