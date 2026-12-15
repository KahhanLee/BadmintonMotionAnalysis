"""Turn the XML of a research paper (JATS format) into sections of text."""

import re
import xml.etree.ElementTree as ET
from collections.abc import Iterator

from coach.models import Section

MIN_PARAGRAPH_CHARS = 60

# Sections without badminton advice: lab methods and formal statements.
_SKIPPED_SECTIONS = re.compile(
    r"method|statistic|funding|acknowledg|conflict|competing|author|publisher"
    r"|data availab|ethic|review board|consent|supplement|abbreviation|generative ai",
    re.IGNORECASE,
)
_SKIPPED_TAGS = {"table-wrap", "fig", "disp-formula", "inline-formula", "fn"}

_SPACES = re.compile(r"\s+")
_EMPTY_BRACKETS = re.compile(r"\s*[(\[][\s,;–-]*[)\]]")  # noqa: RUF001
_SPACE_BEFORE_PUNCTUATION = re.compile(r"\s+([,.;:)])")


def parse_sections(article: ET.Element) -> tuple[Section, ...]:
    """The abstract and body, with headings joined like "Results > Elbow"."""
    paragraphs: dict[str, list[str]] = {}

    def collect(node: ET.Element, headings: tuple[str, ...]) -> None:
        for child in node:
            if child.tag == "p":
                text = text_of(child)
                if headings and len(text) >= MIN_PARAGRAPH_CHARS:
                    paragraphs.setdefault(" > ".join(headings), []).append(text)
            elif child.tag == "sec":
                heading = text_of(child.find("title"))
                if not _SKIPPED_SECTIONS.search(heading):
                    collect(child, (*headings, heading) if heading else headings)

    abstract = article.find(".//article-meta/abstract")
    body = article.find("./body")
    if abstract is not None:
        collect(abstract, ("Abstract",))
    if body is not None:
        collect(body, ())
    return tuple(
        Section(heading_path=heading, paragraphs=tuple(texts))
        for heading, texts in paragraphs.items()
    )


def text_of(node: ET.Element | None) -> str:
    """Plain text of a node, without tables, figures and citation numbers."""
    if node is None:
        return ""
    text = _SPACES.sub(" ", "".join(_pieces(node)))
    text = _EMPTY_BRACKETS.sub("", text)  # left behind by citation numbers
    return _SPACE_BEFORE_PUNCTUATION.sub(r"\1", text).strip()


def _pieces(node: ET.Element) -> Iterator[str]:
    yield node.text or ""
    for child in node:
        is_citation = child.tag == "xref" and child.get("ref-type") == "bibr"
        if child.tag not in _SKIPPED_TAGS and not is_citation:
            yield from _pieces(child)
        yield child.tail or ""
