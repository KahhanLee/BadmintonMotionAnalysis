"""Language models behind one interface, so the provider can be swapped."""

from typing import Protocol

from google import genai
from google.genai import types
from pydantic import ValidationError

from coach.chunking import split_sentences
from coach.models import DraftAnswer, Tip
from coach.prompt import CoachPrompt

_TIMEOUT_MS = 60_000  # answers took about 25 s on the free tier
_MAX_TIPS = 3
_MAX_TIP_CHARS = 600


class CoachModelError(RuntimeError):
    """The model failed or returned something unusable."""


class CoachModel(Protocol):
    @property
    def name(self) -> str: ...

    def generate(self, prompt: CoachPrompt) -> DraftAnswer: ...


class GeminiCoach:
    """Google Gemini. The free tier may use prompts to improve Google's
    products, so send it demo sessions only (plan §0.7)."""

    def __init__(self, api_key: str, model: str) -> None:
        self._client = genai.Client(
            api_key=api_key, http_options=types.HttpOptions(timeout=_TIMEOUT_MS)
        )
        self._model = model

    @property
    def name(self) -> str:
        return self._model

    def generate(self, prompt: CoachPrompt) -> DraftAnswer:
        try:
            response = self._client.models.generate_content(
                model=self._model,
                contents=prompt.user,
                config=types.GenerateContentConfig(
                    system_instruction=prompt.system,
                    response_mime_type="application/json",
                    response_json_schema=DraftAnswer.model_json_schema(),
                    temperature=0.2,
                ),
            )
        except Exception as error:
            # Broad on purpose: besides its own errors, the SDK lets through
            # those of whichever HTTP library it found installed.
            raise CoachModelError(f"{self._model} call failed") from error
        try:
            return DraftAnswer.model_validate_json(response.text or "")
        except ValidationError as error:
            raise CoachModelError(f"{self._model} broke the format") from error


class ExtractiveCoach:
    """Quotes the first sentence of each top chunk. Needs no API key: used in
    tests, offline demos and as a baseline to compare a real model with."""

    @property
    def name(self) -> str:
        return "extractive-baseline"

    def generate(self, prompt: CoachPrompt) -> DraftAnswer:
        return DraftAnswer(
            tips=[
                Tip(
                    text=split_sentences(chunk.content)[0][:_MAX_TIP_CHARS],
                    cited=[label],
                    stroke_type=chunk.stroke_type,
                )
                for label, chunk in list(prompt.labels.items())[:_MAX_TIPS]
            ]
        )
