"""Shared helpers: a tiny knowledge base and an embedder without PyTorch."""

import numpy as np
import pytest

from coach.embeddings import EMBEDDING_DIM, Vector
from coach.models import Chunk, StrokeType
from coach.retrieval import Retriever
from coach.store import LocalStore, words


class WordEmbedder:
    """Puts each word in a fixed slot, so texts sharing words are close."""

    def __init__(self) -> None:
        self.slots: dict[str, int] = {}
        self.embedded = 0

    def embed_passages(self, texts: list[str]) -> Vector:
        self.embedded += len(texts)
        return np.array([self._embed(text) for text in texts], dtype=np.float32)

    def embed_query(self, text: str) -> Vector:
        return self._embed(text)

    def _embed(self, text: str) -> Vector:
        vector = np.zeros(EMBEDDING_DIM, dtype=np.float32)
        for word in words(text):
            vector[self.slots.setdefault(word, len(self.slots))] += 1
        return vector / max(float(np.linalg.norm(vector)), 1e-9)


def make_chunk(key: str, content: str, stroke: StrokeType = "general") -> Chunk:
    return Chunk(
        chunk_key=key,
        source_id="paper",
        title="Paper",
        url="https://example.org/paper",
        license="CC BY",
        attribution="Lee et al., 2024",
        heading_path="Results",
        content=content,
        stroke_type=stroke,
    )


@pytest.fixture
def embedder() -> WordEmbedder:
    return WordEmbedder()


@pytest.fixture
def chunks() -> list[Chunk]:
    return [
        make_chunk("elbow", "Elbow extension speeds up the smash.", "smash"),
        make_chunk("fatigue", "Fatigue lowers smash speed late in a match.", "smash"),
        make_chunk("serve", "Imagery training improves the long serve.", "serve"),
        make_chunk("lunge", "A stable lunge protects the knee."),
    ]


@pytest.fixture
def store(chunks: list[Chunk], embedder: WordEmbedder) -> LocalStore:
    return LocalStore(chunks, embedder.embed_passages([c.search_text for c in chunks]))


@pytest.fixture
def retriever(store: LocalStore, embedder: WordEmbedder) -> Retriever:
    return Retriever(store, embedder)
