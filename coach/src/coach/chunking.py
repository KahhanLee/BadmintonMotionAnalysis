"""Split documents into chunks that can be searched and cited."""

import re
from hashlib import sha256

from coach.models import Chunk, Document
from coach.tagging import tag_stroke

DEFAULT_MAX_TOKENS = 300
MIN_TOKENS = 40

_TOKEN = re.compile(r"\w+|[^\w\s]")
_SENTENCE_END = re.compile(r"(?<=[.!?])\s+(?=[A-Z0-9(\"'])")
_ABBREVIATION = re.compile(
    r"(?:\b(?:al|e\.g|i\.e|vs|Fig|Figs|Eq|approx|Dr|No|cf|etc|[A-Z])\.)$"
)


def count_tokens(text: str) -> int:
    """Words and punctuation: close enough to size chunks without a model."""
    return len(_TOKEN.findall(text))


def split_sentences(text: str) -> list[str]:
    sentences: list[str] = []
    for part in _SENTENCE_END.split(text):
        if sentences and _ABBREVIATION.search(sentences[-1]):
            sentences[-1] = f"{sentences[-1]} {part}"
        elif part:
            sentences.append(part)
    return sentences


def pack(sentences: list[str], max_tokens: int) -> list[str]:
    """Joins whole sentences into chunks of at most `max_tokens`.

    Each chunk repeats the last sentence of the one before, so an idea that
    runs across the border can still be found.
    """
    chunks: list[str] = []
    current: list[str] = []
    for sentence in sentences:
        if current and not _fits([*current, sentence], max_tokens):
            chunks.append(" ".join(current))
            overlap = current[-1:]
            current = overlap if _fits([*overlap, sentence], max_tokens) else []
        current = [*current, sentence]
    if current:
        chunks.append(" ".join(current))
    return chunks


def chunk_document(
    document: Document, max_tokens: int = DEFAULT_MAX_TOKENS
) -> list[Chunk]:
    chunks: list[Chunk] = []
    for section in document.sections:
        sentences = [s for p in section.paragraphs for s in split_sentences(p)]
        for index, content in enumerate(pack(sentences, max_tokens)):
            if count_tokens(content) < MIN_TOKENS:
                continue
            address = f"{document.source_id}|{section.heading_path}|{index}"
            chunks.append(
                Chunk(
                    chunk_key=sha256(address.encode()).hexdigest()[:16],
                    source_id=document.source_id,
                    title=document.title,
                    url=document.url,
                    license=document.license,
                    attribution=document.attribution,
                    heading_path=section.heading_path,
                    content=content,
                    stroke_type=tag_stroke(
                        content, document.title, section.heading_path
                    ),
                )
            )
    return chunks


def _fits(sentences: list[str], max_tokens: int) -> bool:
    return sum(map(count_tokens, sentences)) <= max_tokens
