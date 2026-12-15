"""Build the knowledge base: uv run python -m coach.ingest

download papers -> cut into chunks -> embed -> save the index in data/index

Papers are cached in data/raw, and unchanged chunks keep their embeddings.
If COACH_DATABASE_URL is set, the chunks also go to Postgres.
"""

import sys
import time

import numpy as np

from coach.chunking import chunk_document
from coach.config import INDEX_DIR, RAW_DIR, SOURCES_FILE, Settings
from coach.embeddings import EMBEDDING_DIM, BgeEmbedder, Embedder
from coach.models import Chunk, Document, Source
from coach.pg_store import PgStore
from coach.sources import SourceError, download, load_sources
from coach.store import LocalStore

# NCBI allows 3 requests per second.
_PAUSE_SECONDS = 0.5


def load_paper(source: Source) -> Document:
    """Reads the paper from the cache, or downloads it the first time."""
    cached = RAW_DIR / f"{source.id}.json"
    if cached.exists():
        return Document.model_validate_json(cached.read_text(encoding="utf-8"))
    document = download(source)
    time.sleep(_PAUSE_SECONDS)
    RAW_DIR.mkdir(parents=True, exist_ok=True)
    cached.write_text(document.model_dump_json(indent=1), encoding="utf-8")
    return document


def build_store(
    chunks: list[Chunk], embedder: Embedder, previous: LocalStore | None
) -> tuple[LocalStore, int]:
    """Returns the new store and how many chunks had to be embedded."""
    vectors = {}
    if previous:
        texts = [chunk.search_text for chunk in previous.chunks]
        vectors = dict(zip(texts, previous.vectors, strict=True))

    new_texts = [c.search_text for c in chunks if c.search_text not in vectors]
    if new_texts:
        new_vectors = embedder.embed_passages(new_texts)
        vectors.update(zip(new_texts, new_vectors, strict=True))

    matrix = np.array([vectors[c.search_text] for c in chunks], dtype=np.float32)
    return LocalStore(chunks, matrix.reshape(-1, EMBEDDING_DIM)), len(new_texts)


def main() -> int:
    try:
        papers = [load_paper(source) for source in load_sources(SOURCES_FILE)]
    except SourceError as error:
        print(f"Ingest stopped: {error}", file=sys.stderr)
        return 1
    chunks = [chunk for paper in papers for chunk in chunk_document(paper)]

    has_index = (INDEX_DIR / "chunks.jsonl").exists()
    previous = LocalStore.load(INDEX_DIR) if has_index else None
    store, embedded = build_store(chunks, BgeEmbedder(), previous)
    store.save(INDEX_DIR)
    print(f"{len(papers)} papers, {len(chunks)} chunks, {embedded} newly embedded")

    database_url = Settings().database_url.get_secret_value()
    if database_url:
        PgStore(database_url).replace_all(store.chunks, store.vectors)
        print("Postgres updated")
    return 0


if __name__ == "__main__":
    sys.exit(main())
