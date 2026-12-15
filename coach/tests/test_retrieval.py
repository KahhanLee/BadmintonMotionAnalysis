from pathlib import Path

import numpy as np
import pytest

from coach.ingest import build_store
from coach.models import Chunk
from coach.retrieval import Retriever, fuse
from coach.store import LocalStore
from conftest import WordEmbedder, make_chunk


def keys(chunks: list[Chunk]) -> list[str]:
    return [chunk.chunk_key for chunk in chunks]


def test_fusion_prefers_a_chunk_found_by_both_searches() -> None:
    a, b, c = (make_chunk(key, key) for key in "abc")
    assert keys(fuse([[a, b], [c, b]])) == ["b", "a", "c"]


def test_keyword_search_ranks_rare_words_higher(store: LocalStore) -> None:
    assert keys(store.keyword_search("elbow smash", "general", 5)) == [
        "elbow",
        "fatigue",
    ]
    assert store.keyword_search("tennis", "general", 5) == []


def test_stroke_filter_keeps_that_stroke_and_general(retriever: Retriever) -> None:
    found = keys(retriever.search("smash speed lunge serve", "smash"))
    assert "serve" not in found
    assert {"elbow", "fatigue", "lunge"} == set(found)


def test_each_method_finds_the_obvious_chunk(retriever: Retriever) -> None:
    assert keys(retriever.search("fatigue match", method="vector"))[0] == "fatigue"
    assert keys(retriever.search("fatigue match", method="keyword"))[0] == "fatigue"
    assert keys(retriever.search("fatigue match", method="hybrid"))[0] == "fatigue"


def test_index_survives_saving_and_loading(store: LocalStore, tmp_path: Path) -> None:
    store.save(tmp_path)
    loaded = LocalStore.load(tmp_path)
    assert loaded.chunks == store.chunks
    np.testing.assert_array_equal(loaded.vectors, store.vectors)


def test_missing_index_says_how_to_build_it(tmp_path: Path) -> None:
    with pytest.raises(FileNotFoundError, match=r"coach\.ingest"):
        LocalStore.load(tmp_path)


def test_second_ingest_embeds_only_changed_chunks(
    chunks: list[Chunk], embedder: WordEmbedder
) -> None:
    first, embedded = build_store(chunks, embedder, previous=None)
    assert embedded == len(chunks)
    changed = [*chunks[:-1], make_chunk("lunge", "New text about the lunge.")]
    second, embedded = build_store(changed, embedder, previous=first)
    assert embedded == 1
    np.testing.assert_array_equal(second.vectors[:-1], first.vectors[:-1])


def test_general_question_searches_every_stroke(retriever: Retriever) -> None:
    assert keys(retriever.search("serve imagery", "general"))[0] == "serve"
