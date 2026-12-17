"""Score a model the way the app will use it, and write the report."""

from collections.abc import Mapping
from dataclasses import dataclass
from pathlib import Path

import matplotlib
import numpy as np
from sklearn.metrics import accuracy_score, confusion_matrix, f1_score

from strokes.dataset import Clips, Floats, Ints
from strokes.features import window, wrist_peaks
from strokes.labels import CLASSES
from strokes.models import Classifier

matplotlib.use("Agg")  # draws to a file, no window needed
from matplotlib import pyplot as plt

REPORT_DIR = Path(__file__).parents[2] / "reports"
# When the model isn't sure, the app says so. It should be right at least this
# often when it does name a stroke.
_WANTED_ACCURACY = 0.85


@dataclass(frozen=True)
class Condition:
    """How the clips are shown to the model."""

    name: str
    fps: float | None = None
    hit_from_wrist: bool = False

    def view(self, clips: Clips) -> Floats:
        return window(clips, self.fps, wrist_peaks(clips) if self.hit_from_wrist else 0)


LABELLED = Condition("Labelled hit, full frame rate")
AT_30 = Condition("Hit found from the wrist, full frame rate", hit_from_wrist=True)
AT_15 = Condition("Hit found from the wrist, 15 FPS", 15, hit_from_wrist=True)
AT_10 = Condition("Hit found from the wrist, 10 FPS", 10, hit_from_wrist=True)
CONDITIONS = (LABELLED, AT_30, AT_15, AT_10)


def macro_f1(labels: Ints, probabilities: Floats) -> float:
    return float(f1_score(labels, probabilities.argmax(axis=1), average="macro"))


def choose_min_confidence(labels: Ints, probabilities: Floats) -> float:
    """The lowest confidence above which the model is right often enough."""
    correct = probabilities.argmax(axis=1) == labels
    confidence = probabilities.max(axis=1)
    for threshold in np.arange(0.3, 0.95, 0.05):
        if correct[confidence >= threshold].mean() >= _WANTED_ACCURACY:
            return round(float(threshold), 2)
    return 0.95


def results_table(models: Mapping[str, Classifier], clips: Clips) -> str:
    lines = ["| Condition |" + "".join(f" {name} |" for name in models)]
    lines.append("|---|" + "---|" * len(models))
    for condition in CONDITIONS:
        points = condition.view(clips)
        scores = [
            macro_f1(clips.labels, m.probabilities(points)) for m in models.values()
        ]
        lines.append(f"| {condition.name} |" + "".join(f" {s:.2f} |" for s in scores))
    return "\n".join(lines)


def class_table(labels: Ints, probabilities: Floats) -> str:
    scores = f1_score(labels, probabilities.argmax(axis=1), average=None)
    counts = np.bincount(labels, minlength=len(CLASSES))
    rows = [
        f"| {name} | {score:.2f} | {count} |"
        for name, score, count in zip(CLASSES, scores, counts, strict=True)
    ]
    return "\n".join(["| Stroke | F1 | Clips |", "|---|---|---|", *rows])


def confidence_summary(labels: Ints, probabilities: Floats, threshold: float) -> str:
    sure = probabilities.max(axis=1) >= threshold
    accuracy = accuracy_score(labels[sure], probabilities[sure].argmax(axis=1))
    return (
        f"With a minimum confidence of {threshold:.2f} the app names "
        f"{sure.mean():.0%} of the clips and is right in {accuracy:.0%} of those."
    )


def draw_confusion_matrix(labels: Ints, probabilities: Floats, path: Path) -> None:
    matrix = confusion_matrix(labels, probabilities.argmax(axis=1), normalize="true")
    figure, axes = plt.subplots(figsize=(6.5, 5.5), layout="constrained")
    axes.imshow(matrix, cmap="Blues", vmin=0, vmax=1)
    ticks = range(len(CLASSES))
    axes.set_xticks(ticks, CLASSES, rotation=45, ha="right")
    axes.set_yticks(ticks, CLASSES)
    axes.set_xlabel("Model's answer")
    axes.set_ylabel("True stroke")
    axes.set_title("Players the model never saw (% of each true stroke)")
    for row in ticks:
        for column in ticks:
            share = matrix[row, column]
            colour = "white" if share > 0.5 else "black"
            axes.text(
                column, row, f"{share:.0%}", ha="center", va="center", color=colour
            )
    figure.savefig(path, dpi=150)
    plt.close(figure)
