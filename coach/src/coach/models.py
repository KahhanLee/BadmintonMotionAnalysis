"""Data types shared by the pipeline. Pydantic validates every boundary."""

from typing import Annotated, Literal

from pydantic import BaseModel, ConfigDict, Field

StrokeType = Literal[
    "smash", "clear", "drop", "net_shot", "lift", "drive", "serve", "general"
]
Issue = Literal[
    "slow_swing",
    "low_contact_point",
    "bent_elbow_at_contact",
    "little_trunk_rotation",
    "unstable_landing",
    "poor_lunge",
    "late_split_step",
    "speed_drops_when_tired",
]


Speed = Annotated[float, Field(ge=0, le=200)]


class Frozen(BaseModel):
    model_config = ConfigDict(frozen=True, extra="forbid")


class Source(Frozen):
    """One entry of `sources.toml`."""

    id: str = Field(pattern=r"^[a-z0-9-]+$")
    pmcid: str = Field(pattern=r"^PMC\d+$")


class Section(Frozen):
    heading_path: str
    paragraphs: tuple[str, ...]


class Document(Frozen):
    source_id: str
    title: str
    url: str
    license: str
    attribution: str
    sections: tuple[Section, ...]


class Chunk(Frozen):
    """A citable piece of one document."""

    chunk_key: str
    source_id: str
    title: str
    url: str
    license: str
    attribution: str
    heading_path: str
    content: str
    stroke_type: StrokeType = "general"

    @property
    def search_text(self) -> str:
        """Text to embed and index: headings add context to short chunks."""
        return f"{self.title} > {self.heading_path}\n{self.content}"


class StrokeSummary(Frozen):
    stroke_type: StrokeType
    count: int = Field(ge=1, le=5000)
    swing_kmh: list[Speed] = Field(default=[], max_length=5000)
    """Estimated wrist speed per stroke, in playing order."""


class Finding(Frozen):
    stroke_type: StrokeType
    issue: Issue


class SessionMetrics(Frozen):
    """What the app measured. Holds no name, email or user id."""

    strokes: list[StrokeSummary] = Field(min_length=1, max_length=8)
    findings: list[Finding] = Field(default=[], max_length=10)


class Tip(Frozen):
    text: str = Field(min_length=1, max_length=600)
    cited: list[str] = Field(max_length=5)
    """Labels such as "C2", valid only within one prompt."""
    stroke_type: StrokeType


class DraftAnswer(Frozen):
    """What a model returns, before its citations are checked."""

    tips: list[Tip] = Field(max_length=5)


class CitedSource(Frozen):
    chunk_key: str
    title: str
    heading_path: str
    url: str
    license: str
    attribution: str
    excerpt: str


class CoachTip(Frozen):
    text: str
    stroke_type: StrokeType
    sources: list[CitedSource] = Field(min_length=1)


class CoachAnswer(Frozen):
    tips: list[CoachTip]
    model: str
    dropped_tips: int
    """Tips removed because their citations were missing or invalid."""
