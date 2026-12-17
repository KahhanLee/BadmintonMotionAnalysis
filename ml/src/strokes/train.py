"""Train the stroke model and write the report.

Run: uv run python -m strokes.train
"""

import numpy as np
import torch
from sklearn.model_selection import StratifiedGroupKFold

from strokes.dataset import DATA_DIR, Clips, Floats, load_clips
from strokes.evaluate import (
    AT_15,
    REPORT_DIR,
    choose_min_confidence,
    class_table,
    confidence_summary,
    draw_confusion_matrix,
    results_table,
)
from strokes.labels import CLASSES
from strokes.models import Classifier, Forest, train_cnn

CHECKPOINT = DATA_DIR / "stroke_cnn.pt"
_FOLDS = 5


def unseen_player_probabilities(clips: Clips) -> Floats:
    """Every clip scored, at 15 FPS, by a model trained without its player."""
    probabilities = np.zeros((len(clips), len(CLASSES)), np.float32)
    folds = StratifiedGroupKFold(_FOLDS, shuffle=True, random_state=0)
    for train, held_out in folds.split(clips.lengths, clips.labels, clips.players):
        model = train_cnn(clips.pick(train))
        probabilities[held_out] = model.probabilities(AT_15.view(clips.pick(held_out)))
    return probabilities


def main() -> None:
    development, test = load_clips().split_test()
    print(f"{len(development)} clips to learn from, {len(test)} to test on")

    # The confidence limit is chosen without looking at the test players.
    threshold = choose_min_confidence(
        development.labels, unseen_player_probabilities(development)
    )
    cnn = train_cnn(development)
    torch.save({"model": cnn.state_dict(), "min_confidence": threshold}, CHECKPOINT)

    REPORT_DIR.mkdir(exist_ok=True)
    live = cnn.probabilities(AT_15.view(test))
    draw_confusion_matrix(test.labels, live, REPORT_DIR / "confusion_matrix.png")
    models: dict[str, Classifier] = {
        "Random Forest": Forest(development),
        "1D-CNN": cnn,
    }
    report = f"""# Stroke classifier results

Written by `python -m strokes.train`. {len(test)} clips of
{len(set(test.players))} players the model never saw.

Macro-F1 (the average over the {len(CLASSES)} classes):

{results_table(models, test)}

1D-CNN at 15 FPS with the hit found from the wrist, which is how the app works:

{class_table(test.labels, live)}

{confidence_summary(test.labels, live, threshold)}

![Confusion matrix](confusion_matrix.png)
"""
    (REPORT_DIR / "results.md").write_text(report, encoding="utf-8", newline="\n")
    print(report)


if __name__ == "__main__":
    main()
