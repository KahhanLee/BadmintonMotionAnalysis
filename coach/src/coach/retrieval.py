"""Hybrid search: vector and keyword results merged by rank."""

from collections.abc import Sequence
from typing import Literal

from coach.embeddings import Embedder
from coach.models import Chunk, StrokeType
from coach.store import ChunkStore

Method = Literal["vector", "keyword", "hybrid"]

RRF_K = 60
CANDIDATES = 20


def fuse(rankings: Sequence[Sequence[Chunk]], k: int = RRF_K) -> list[Chunk]:
    """Reciprocal Rank Fusion (Cormack et al., 2009): score = sum 1/(k+rank).

    It uses ranks only, so cosine and BM25 scores needn't share a scale.
    """
    scores: dict[str, float] = {}
    by_key: dict[str, Chunk] = {}
    for ranking in rankings:
        for rank, chunk in enumerate(ranking, start=1):
            by_key[chunk.chunk_key] = chunk
            scores[chunk.chunk_key] = scores.get(chunk.chunk_key, 0) + 1 / (k + rank)
    return [by_key[key] for key in sorted(scores, key=scores.__getitem__, reverse=True)]


class Retriever:
    def __init__(self, store: ChunkStore, embedder: Embedder) -> None:
        self._store = store
        self._embedder = embedder

    def search(
        self,
        query: str,
        stroke: StrokeType = "general",
        limit: int = 5,
        method: Method = "hybrid",
    ) -> list[Chunk]:
        rankings: list[list[Chunk]] = []
        if method in ("vector", "hybrid"):
            vector = self._embedder.embed_query(query)
            rankings.append(self._store.vector_search(vector, stroke, CANDIDATES))
        if method in ("keyword", "hybrid"):
            rankings.append(self._store.keyword_search(query, stroke, CANDIDATES))
        return fuse(rankings)[:limit]
