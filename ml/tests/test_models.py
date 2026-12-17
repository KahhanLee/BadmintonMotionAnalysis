import json
from pathlib import Path

import numpy as np
import pytest

from strokes.dataset import Clips
from strokes.evaluate import (
    choose_min_confidence,
    class_table,
    draw_confusion_matrix,
    macro_f1,
    results_table,
)
from strokes.export import golden, to_json
from strokes.features import window
from strokes.labels import CLASSES
from strokes.models import Forest, StrokeCnn, train_cnn


@pytest.fixture
def trained(clips: Clips) -> StrokeCnn:
    return train_cnn(clips, epochs=60, augment=False)


def test_cnn_learns_an_easy_pattern(clips: Clips, trained: StrokeCnn) -> None:
    probabilities = trained.probabilities(window(clips))
    np.testing.assert_allclose(probabilities.sum(axis=1), 1, rtol=1e-5)
    assert macro_f1(clips.labels, probabilities) > 0.9


def test_report_tables_cover_models_and_classes(
    clips: Clips, trained: StrokeCnn, tmp_path: Path
) -> None:
    table = results_table({"Forest": Forest(clips), "CNN": trained}, clips)
    assert "| Forest | CNN |" in table
    probabilities = trained.probabilities(window(clips))
    assert all(name in class_table(clips.labels, probabilities) for name in CLASSES)
    draw_confusion_matrix(clips.labels, probabilities, tmp_path / "matrix.png")
    assert (tmp_path / "matrix.png").stat().st_size > 0


def test_min_confidence_is_where_the_model_becomes_reliable() -> None:
    # Right when it's 90% sure, wrong when it's 60% sure.
    sure, unsure = np.array([0.9, 0.1]), np.array([0.6, 0.4])
    probabilities = np.array([sure] * 10 + [unsure] * 10, np.float32)
    labels = np.array([0] * 10 + [1] * 10)
    assert choose_min_confidence(labels, probabilities) == pytest.approx(0.65)


def test_export_holds_every_weight_and_valid_json(trained: StrokeCnn) -> None:
    content = json.loads(json.dumps(to_json(trained, 0.5)))
    assert content["classes"] == list(CLASSES)
    kinds = [layer["type"] for layer in content["layers"]]
    assert kinds == ["conv", "conv", "pool", "conv", "dense", "dense"]
    assert [layer.get("relu") for layer in content["layers"][-2:]] == [True, False]
    size = sum(
        layer["in"] * layer["out"] * (3 if layer["type"] == "conv" else 1)
        + layer["out"]
        for layer in content["layers"]
        if layer["type"] != "pool"
    )
    assert len(content["weights"]) == -(-size * 4 // 3) * 4
    assert len(golden(trained)["cases"]) == 2
