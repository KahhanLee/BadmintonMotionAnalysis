"""Download the papers listed in `sources.toml` from PubMed Central.

Only papers under the CC BY licence are accepted. Their text stays in `data/`,
which git ignores.
"""

import tomllib
import xml.etree.ElementTree as ET
from pathlib import Path

import httpx

from coach.models import Document, Source
from coach.parsing import parse_sections, text_of

PMC_API = "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi"
CC_BY_URL = "creativecommons.org/licenses/by/"


class SourceError(RuntimeError):
    """A paper couldn't be downloaded, or may not be used."""


def load_sources(path: Path) -> list[Source]:
    entries = tomllib.loads(path.read_text(encoding="utf-8"))["source"]
    return [Source(**entry) for entry in entries]


def download(source: Source) -> Document:
    try:
        response = httpx.get(
            PMC_API,
            params={"db": "pmc", "id": source.pmcid.removeprefix("PMC")},
            timeout=60,
        ).raise_for_status()
    except httpx.HTTPError as error:
        raise SourceError(f"{source.id}: {error}") from error
    return read_paper(source, response.text)


def read_paper(source: Source, xml: str) -> Document:
    # S314 warns about untrusted XML. This comes from NCBI over HTTPS, and the
    # parser (expat) limits entity expansion.
    article = ET.fromstring(xml).find("article")  # noqa: S314
    if article is None:
        raise SourceError(f"{source.id}: no article in the response")

    licence = article.find(".//article-meta/permissions/license")
    if licence is None or CC_BY_URL not in ET.tostring(licence, encoding="unicode"):
        raise SourceError(f"{source.id}: not under a CC BY licence")

    author = text_of(article.find(".//contrib[@contrib-type='author']//surname"))
    year = text_of(article.find(".//article-meta//pub-date/year"))
    return Document(
        source_id=source.id,
        title=text_of(article.find(".//article-meta//article-title")),
        url=f"https://pmc.ncbi.nlm.nih.gov/articles/{source.pmcid}/",
        license="CC BY",
        attribution=f"{author} et al., {year}",
        sections=parse_sections(article),
    )
