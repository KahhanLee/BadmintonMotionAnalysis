import itertools

from coach.chunking import chunk_document, count_tokens, pack, split_sentences
from coach.models import Document, Section
from coach.tagging import tag_stroke


def document(*paragraphs: str, heading: str = "Results") -> Document:
    return Document(
        source_id="paper",
        title="Badminton",
        url="https://example.org",
        license="CC BY",
        attribution="Lee et al., 2024",
        sections=(Section(heading_path=heading, paragraphs=paragraphs),),
    )


def sentences(count: int) -> list[str]:
    return [f"Sentence number {i} has exactly nine tokens here." for i in range(count)]


def test_abbreviations_do_not_end_a_sentence() -> None:
    text = "Lee et al. Found a gain (Fig. 2). It was small."
    assert split_sentences(text) == [
        "Lee et al. Found a gain (Fig. 2).",
        "It was small.",
    ]


def test_chunks_stay_under_the_limit_and_overlap_by_one_sentence() -> None:
    texts = pack(sentences(10), max_tokens=30)
    assert all(count_tokens(text) <= 30 for text in texts)
    for before, after in itertools.pairwise(texts):
        assert after.startswith(split_sentences(before)[-1])


def test_every_sentence_is_kept_even_when_one_is_too_long() -> None:
    long = "Word " * 50 + "end."
    joined = " ".join(pack(["Short one.", long, "Last one."], max_tokens=20))
    assert all(part in joined for part in ("Short one.", long, "Last one."))


def test_keys_are_stable_and_unique() -> None:
    doc = document(" ".join(sentences(60)))
    keys = [chunk.chunk_key for chunk in chunk_document(doc)]
    assert len(keys) > 1
    assert len(keys) == len(set(keys))
    assert keys == [chunk.chunk_key for chunk in chunk_document(doc)]


def test_tiny_sections_are_skipped() -> None:
    assert chunk_document(document("Too short to be useful.")) == []


def test_stroke_tag_needs_a_clear_majority() -> None:
    assert tag_stroke("The smash is fast. A jump smash is faster.") == "smash"
    assert tag_stroke("One smash, then a long text.") == "general"
    assert tag_stroke("A smash, a smash, a serve and a serve.") == "general"
    # "clear" and "drive" are also everyday words.
    assert tag_stroke("It is clear that this drives a clear result.") == "general"
