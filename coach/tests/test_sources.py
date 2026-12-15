import pytest

from coach.config import SOURCES_FILE
from coach.models import Source
from coach.sources import SourceError, load_sources, read_paper

LONG = "This sentence is long enough to be kept as a real paragraph of text."
SOURCE = Source(id="paper", pmcid="PMC1")


def paper_xml(licence: str = "by/4.0") -> str:
    return f"""<pmc-articleset><article><front><article-meta>
<title-group><article-title>The <italic>smash</italic></article-title></title-group>
<contrib-group><contrib contrib-type="editor"><name><surname>Editor</surname></name>
</contrib><contrib contrib-type="author"><name><surname>Lee</surname></name></contrib>
</contrib-group>
<pub-date><year>2024</year></pub-date>
<permissions><license><p>http://creativecommons.org/licenses/{licence}/</p></license>
</permissions><abstract><p>{LONG}</p></abstract></article-meta></front><body>
<sec><title>Results</title><sec><title>Elbow</title>
<p>{LONG} It was faster [<xref ref-type="bibr">12</xref>].
<table-wrap><p>table text</p></table-wrap></p></sec></sec>
<sec><title>2. Materials and Methods</title><p>{LONG}</p></sec>
<sec><title>Funding</title><p>{LONG}</p></sec></body></article></pmc-articleset>"""


def test_paper_is_read_without_citations_tables_and_methods() -> None:
    paper = read_paper(SOURCE, paper_xml())
    assert (paper.title, paper.attribution) == ("The smash", "Lee et al., 2024")
    assert [s.heading_path for s in paper.sections] == ["Abstract", "Results > Elbow"]
    assert paper.sections[1].paragraphs == (f"{LONG} It was faster.",)


@pytest.mark.parametrize("licence", ["by-nc/4.0", "by-nc-nd/4.0", "other"])
def test_paper_under_another_licence_is_refused(licence: str) -> None:
    with pytest.raises(SourceError, match="CC BY"):
        read_paper(SOURCE, paper_xml(licence))


def test_source_list_is_valid_and_has_no_duplicates() -> None:
    sources = load_sources(SOURCES_FILE)
    assert len({s.id for s in sources}) == len(sources)
    assert len({s.pmcid for s in sources}) == len(sources)
