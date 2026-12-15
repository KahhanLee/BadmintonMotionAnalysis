"""Where chunks live. `LocalStore` runs without a database, for development
and evaluation. `PgStore` (pg_store.py) has the same interface on Supabase."""

import json
import math
import re
from collections import Counter
from collections.abc import Sequence
from pathlib import Path
from typing import Protocol

import numpy as np

from coach.embeddings import Vector
from coach.models import Chunk, StrokeType

_WORD = re.compile(r"[a-z0-9]+")
_STOP_WORDS = {
    "a", "an", "and", "are", "as", "at", "be", "by", "do", "does", "for", "from",
    "how", "i", "in", "is", "it", "my", "of", "on", "or", "should", "that", "the",
    "their", "this", "to", "was", "were", "what", "when", "which", "while", "why",
    "with", "you", "your",
}  # fmt: skip
_BM25_K1 = 1.5
_BM25_B = 0.75


class ChunkStore(Protocol):
    """Searches return chunks best first. They cover the given stroke plus
    general chunks; asking for "general" searches everything."""

    def vector_search(
        self, query: Vector, stroke: StrokeType, limit: int
    ) -> list[Chunk]: ...

    def keyword_search(
        self, query: str, stroke: StrokeType, limit: int
    ) -> list[Chunk]: ...


def matches(chunk: Chunk, stroke: StrokeType) -> bool:
    return stroke == "general" or chunk.stroke_type in (stroke, "general")


def words(text: str) -> list[str]:
    """Lower-case words without stop words or plural endings."""
    found = _WORD.findall(text.lower())
    return [_singular(word) for word in found if word not in _STOP_WORDS]


def _singular(word: str) -> str:
    is_plural = len(word) > 3 and word.endswith("s") and not word.endswith("ss")
    return word[:-1] if is_plural else word


class LocalStore:
    """Exact cosine search and BM25 over an in-memory index."""

    def __init__(self, chunks: Sequence[Chunk], vectors: Vector) -> None:
        if len(chunks) != len(vectors):
            raise ValueError(f"{len(chunks)} chunks but {len(vectors)} vectors")
        self.chunks = tuple(chunks)
        self.vectors = vectors
        self._counts = [Counter(words(chunk.search_text)) for chunk in chunks]
        self._lengths = [sum(count.values()) for count in self._counts]
        self._mean_length = sum(self._lengths) / max(len(chunks), 1)
        self._document_counts = Counter(w for count in self._counts for w in count)

    def vector_search(
        self, query: Vector, stroke: StrokeType, limit: int
    ) -> list[Chunk]:
        if not self.chunks:
            return []
        order = np.argsort(-(self.vectors @ query), kind="stable")
        ranked = (self.chunks[i] for i in order)
        return [chunk for chunk in ranked if matches(chunk, stroke)][:limit]

    def keyword_search(self, query: str, stroke: StrokeType, limit: int) -> list[Chunk]:
        terms = set(words(query))
        scored = [
            (self._bm25(terms, i), i)
            for i, chunk in enumerate(self.chunks)
            if matches(chunk, stroke)
        ]
        best = sorted((pair for pair in scored if pair[0] > 0), key=lambda p: -p[0])
        return [self.chunks[i] for _, i in best[:limit]]

    def _bm25(self, terms: set[str], index: int) -> float:
        counts = self._counts[index]
        length_norm = 1 - _BM25_B + _BM25_B * self._lengths[index] / self._mean_length
        score = 0.0
        # Sorted, so float rounding doesn't depend on set order.
        for term in sorted(terms & counts.keys()):
            containing = self._document_counts[term]
            idf = math.log(
                1 + (len(self.chunks) - containing + 0.5) / (containing + 0.5)
            )
            frequency = counts[term]
            score += (
                idf * frequency * (_BM25_K1 + 1) / (frequency + _BM25_K1 * length_norm)
            )
        return score

    def save(self, folder: Path) -> None:
        folder.mkdir(parents=True, exist_ok=True)
        lines = [chunk.model_dump_json() for chunk in self.chunks]
        (folder / "chunks.jsonl").write_text("\n".join(lines), encoding="utf-8")
        np.save(folder / "vectors.npy", self.vectors)

    @classmethod
    def load(cls, folder: Path) -> "LocalStore":
        path = folder / "chunks.jsonl"
        if not path.exists():
            raise FileNotFoundError(
                f"No index in {folder}. Run: uv run python -m coach.ingest"
            )
        # Not splitlines(): chunk text may hold other Unicode line breaks.
        lines = path.read_text(encoding="utf-8").split("\n")
        chunks = [Chunk(**json.loads(line)) for line in lines if line]
        vectors = np.load(folder / "vectors.npy", allow_pickle=False)
        return cls(chunks, vectors)
