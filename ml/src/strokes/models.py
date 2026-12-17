"""The stroke model (a small 1D-CNN) and the Random Forest it's compared with."""

from typing import Protocol

import numpy as np
import torch
from sklearn.ensemble import RandomForestClassifier
from torch import Tensor, nn

from strokes.augment import augmented_window
from strokes.dataset import Clips, Floats
from strokes.features import CHANNELS, OFFSETS, to_input, window
from strokes.labels import CLASSES

EPOCHS = 40
_BATCH = 128
_LEARNING_RATE = 4e-3


class Classifier(Protocol):
    def probabilities(self, points: Floats) -> Floats:
        """(clip, class) for windows from `features.window`."""
        ...


class StrokeCnn(nn.Module):
    """Convolutions over time, then two dense layers. Small enough to run in
    plain Dart."""

    def __init__(self) -> None:
        super().__init__()
        self.layers = nn.Sequential(
            *_convolution(CHANNELS, 64),
            nn.Dropout(0.3),
            *_convolution(64, 64),
            nn.MaxPool1d(2),
            *_convolution(64, 96),
            nn.Dropout(0.3),
            nn.Flatten(),
            nn.Linear(96 * (len(OFFSETS) // 2), 64),
            nn.ReLU(),
            nn.Dropout(0.4),
            nn.Linear(64, len(CLASSES)),
        )

    def forward(self, batch: Tensor) -> Tensor:
        scores: Tensor = self.layers(batch)
        return scores

    @torch.no_grad()
    def scores(self, points: Floats) -> Floats:
        self.eval()
        output: Floats = self(torch.from_numpy(to_input(points))).numpy()
        return output

    def probabilities(self, points: Floats) -> Floats:
        return softmax(self.scores(points))


def _convolution(inputs: int, outputs: int) -> tuple[nn.Module, ...]:
    return (
        nn.Conv1d(inputs, outputs, kernel_size=3, padding=1),
        nn.BatchNorm1d(outputs),
        nn.ReLU(),
    )


class Forest:
    """Baseline: a Random Forest on the same input, flattened. It learns from
    the clips as they are plus `copies` changed ones, so it has seen the app's
    conditions too and the comparison is fair."""

    def __init__(self, clips: Clips, seed: int = 0, copies: int = 4) -> None:
        rng = np.random.default_rng(seed)
        views = [window(clips), *(augmented_window(clips, rng) for _ in range(copies))]
        self._forest = RandomForestClassifier(
            200, min_samples_leaf=2, n_jobs=-1, random_state=seed
        )
        self._forest.set_params(class_weight="balanced_subsample")
        self._forest.fit(
            np.concatenate([_flat(view) for view in views]),
            np.tile(clips.labels, len(views)),
        )

    def probabilities(self, points: Floats) -> Floats:
        result: Floats = self._forest.predict_proba(_flat(points)).astype(np.float32)
        return result


def train_cnn(
    clips: Clips, seed: int = 0, epochs: int = EPOCHS, augment: bool = True
) -> StrokeCnn:
    torch.manual_seed(seed)
    rng = np.random.default_rng(seed)
    model = StrokeCnn()
    # Rare strokes count more; the square root keeps them from dominating.
    counts = np.bincount(clips.labels, minlength=len(CLASSES))
    weights = np.sqrt(len(clips) / len(CLASSES) / np.maximum(counts, 1))
    loss_of = nn.CrossEntropyLoss(
        torch.tensor(weights, dtype=torch.float32), label_smoothing=0.05
    )
    labels = torch.from_numpy(clips.labels)
    batches = len(clips) // _BATCH
    optimiser = torch.optim.AdamW(model.parameters(), weight_decay=1e-2)
    schedule = torch.optim.lr_scheduler.OneCycleLR(
        optimiser, _LEARNING_RATE, total_steps=epochs * batches
    )
    plain = window(clips)
    for _ in range(epochs):
        points = augmented_window(clips, rng) if augment else plain
        inputs = torch.from_numpy(to_input(points))
        model.train()
        order = torch.randperm(len(clips))[: batches * _BATCH]
        for batch in order.view(batches, _BATCH):
            loss = loss_of(model(inputs[batch]), labels[batch])
            optimiser.zero_grad()
            loss.backward()
            optimiser.step()
            schedule.step()
    model.eval()
    return model


def softmax(scores: Floats) -> Floats:
    shifted: Floats = np.exp(scores - scores.max(axis=1, keepdims=True))
    result: Floats = shifted / shifted.sum(axis=1, keepdims=True)
    return result


def _flat(points: Floats) -> Floats:
    return to_input(points).reshape(len(points), -1)
