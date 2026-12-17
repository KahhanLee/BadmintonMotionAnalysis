# Stroke recognition

Trains the model that names a badminton stroke from the player's body joints, and
writes it to a file the app can run.

```
Offline:  ShuttleSet labels + BST skeletons -> clips -> features -> 1D-CNN -> JSON file
In the app:  camera -> MediaPipe joints -> wrist-speed peak -> same features -> same CNN, in Dart
```

## Run it

```bash
uv sync
uv run python -m strokes.pack <extracted dataset_npy folder>   # once
uv run python -m strokes.train     # about 13 minutes on a laptop CPU
uv run python -m strokes.export    # writes the model into the app
uv run pytest
```

The data isn't in this repository; [data_sources.md](../docs/data_sources.md) lists it.
Put it under `ml/data/raw/` (paths at the top of `dataset.py`).

## How it works

| Step | File |
|---|---|
| Map ShuttleSet's 18 shot types to 7 strokes plus "idle" | `labels.py` |
| Load the near player's clips, mirror left-handers, split by player | `dataset.py` |
| 13 joints, ±0.4 s around the hit: position and speed, without the player's place or size | `features.py` |
| Imitate slow webcams, other camera angles and slower swings | `augment.py` |
| 1D-CNN, and a Random Forest to compare with | `models.py` |
| Cross-validation, test scores, confidence limit | `train.py`, `evaluate.py` |
| Weights to JSON, and a golden file that checks Python and Dart agree | `export.py` |

In the app: `stroke_features.dart`, `stroke_cnn.dart` and `stroke_recogniser.dart` in
[`app/lib/domain/`](../app/lib/domain/).

## Results

3,604 clips of six players the model never saw. Macro-F1 is the average over the eight
classes.

| Condition | Random Forest | 1D-CNN |
|---|---|---|
| Labelled hit | 0.73 | 0.81 |
| As in the app: hit found from the wrist, 15 FPS | 0.66 | 0.77 |

Below 55% confidence the app says "not sure". Above it, the model names 87% of the clips
and is right in 86% of those. Details and the confusion matrix: [reports/results.md](reports/results.md).

## Limits

- Trained on professional singles, filmed by broadcast cameras. Not measured yet on
  amateurs, doubles or a phone on a tripod.
- The test clips use joints from another pose model (RTMPose), not the app's MediaPipe.
- Drive is the weakest stroke (F1 0.50). Clear, drop and smash are sometimes confused,
  because the body moves alike and the shuttle isn't tracked.
- The app looks for strokes at wrist-speed peaks, so it misses soft ones such as many
  serves and net shots.
