"""A tiny made-up dataset, so tests need no download."""

import numpy as np
import pytest

from strokes.dataset import MAX_FRAMES, Clips
from strokes.labels import CLASSES

PLAYERS = ("Ann", "Bo", "Carolina Marin")


@pytest.fixture
def clips() -> Clips:
    """Each class holds a different joint out of place."""
    rng = np.random.default_rng(0)
    n = 160
    labels = np.arange(n) % len(CLASSES)
    body = rng.random((17, 2))
    joints = np.broadcast_to(body, (n, MAX_FRAMES, 17, 2)).copy()
    joints[np.arange(n), :, 5 + labels] += 0.6
    joints += rng.normal(0, 0.005, joints.shape)
    return Clips(
        joints.astype(np.float32),
        np.full(n, 30, np.int64),
        labels.astype(np.int64),
        np.array(PLAYERS)[np.arange(n) % len(PLAYERS)],
    )


def ramp(length: int) -> Clips:
    """One clip in which every coordinate equals the frame number."""
    frames = np.minimum(np.arange(MAX_FRAMES), length - 1).astype(np.float32)
    joints = np.broadcast_to(frames[:, None, None], (MAX_FRAMES, 17, 2))
    return Clips(
        joints[None], np.array([length]), np.zeros(1, np.int64), np.array(["Ann"])
    )
