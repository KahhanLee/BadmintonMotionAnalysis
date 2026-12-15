"""Text embeddings from a local open-source model, so no text leaves the PC."""

from functools import cached_property
from typing import TYPE_CHECKING, Protocol

import numpy as np
from numpy.typing import NDArray

if TYPE_CHECKING:
    from sentence_transformers import SentenceTransformer

Vector = NDArray[np.float32]

EMBEDDING_DIM = 384


class Embedder(Protocol):
    def embed_passages(self, texts: list[str]) -> Vector: ...

    def embed_query(self, text: str) -> Vector: ...


class BgeEmbedder:
    """BAAI/bge-small-en-v1.5 (MIT, 384 dimensions, 512-token input)."""

    MODEL = "BAAI/bge-small-en-v1.5"
    REVISION = "5c38ec7c405ec4b44b94cc5a9bb96e735b38267a"
    # The model card recommends this prefix for short queries only.
    QUERY_PREFIX = "Represent this sentence for searching relevant passages: "

    @cached_property
    def _model(self) -> "SentenceTransformer":
        # Imported on first use: loading PyTorch takes seconds.
        from sentence_transformers import SentenceTransformer

        try:
            return SentenceTransformer(
                self.MODEL,
                revision=self.REVISION,
                device="cpu",
                local_files_only=True,
            )
        except OSError:  # first run: not downloaded yet
            return SentenceTransformer(self.MODEL, revision=self.REVISION, device="cpu")

    def embed_passages(self, texts: list[str]) -> Vector:
        return self._encode(texts)

    def embed_query(self, text: str) -> Vector:
        vector: Vector = self._encode([self.QUERY_PREFIX + text])[0]
        return vector

    def _encode(self, texts: list[str]) -> Vector:
        encoded = self._model.encode(
            texts, normalize_embeddings=True, show_progress_bar=False
        )
        return np.asarray(encoded, dtype=np.float32)
