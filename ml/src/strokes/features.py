"""Turn a clip into the model's input.

The app repeats `window` and `normalise` in Dart
(app/lib/domain/stroke_features.dart). Golden tests keep the two equal.
"""

import numpy as np

from strokes.dataset import Clips, Floats

# COCO joints: nose, then shoulders, elbows, wrists, hips, knees, ankles
# (left before right). Eyes and ears are left out: they're hidden from behind.
COCO_JOINTS = (0, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16)
# Positions in COCO_JOINTS.
RIGHT_WRIST, LEFT_HIP, RIGHT_HIP = 6, 7, 8

# Seconds before and after the hit at which the body is looked at.
OFFSETS = np.linspace(-0.4, 0.4, 17)

# The model gets x and y of every joint, and how fast each of them changes.
CHANNELS = len(COCO_JOINTS) * 4
# Makes speeds about as large as positions.
_SPEED_SCALE = 5

_PEAK_TIMES = np.arange(-0.3, 0.301, 0.04)


def window(
    clips: Clips, fps: float | None = None, hit: np.ndarray | float = 0
) -> Floats:
    """Joint positions at OFFSETS around the hit: (clip, time, joint, xy).

    `fps` imitates a slower camera. `hit` is where to put the middle, in
    seconds from the labelled hit."""
    times = OFFSETS + np.broadcast_to(hit, len(clips))[:, None]
    if fps is None:
        return positions_at(clips, times)
    return slow_camera(clips, times, np.full(len(clips), fps), np.zeros(len(clips)))


def positions_at(clips: Clips, times: np.ndarray) -> Floats:
    """Positions at `times` (clip, n) in seconds from the hit, interpolated
    between frames. Times outside the clip get its first or last frame."""
    clip_fps = np.where(clips.lengths >= 30, 30, 25)[:, None]
    last = (clips.lengths - 1)[:, None]
    frame = np.clip(times * clip_fps + (clips.lengths // 2)[:, None], 0, last)
    before = np.floor(frame).astype(np.int64)
    after = np.minimum(before + 1, last)
    weight = (frame - before)[:, :, None, None].astype(np.float32)
    rows = np.arange(len(clips))[:, None]
    joints = clips.joints[:, :, COCO_JOINTS]
    blend: Floats = joints[rows, before] * (1 - weight) + joints[rows, after] * weight
    return blend


def slow_camera(
    clips: Clips, times: np.ndarray, fps: np.ndarray, phase: np.ndarray
) -> Floats:
    """`positions_at` for a camera that only took `fps` pictures a second, the
    first one `phase` (0 to 1) of a frame after the hit."""
    gap = 1 / fps[:, None]
    start = phase[:, None] * gap
    steps = (times - start) / gap
    before = np.floor(steps)
    weight = (steps - before)[:, :, None, None].astype(np.float32)
    first = positions_at(clips, before * gap + start)
    second = positions_at(clips, (before + 1) * gap + start)
    blend: Floats = first * (1 - weight) + second * weight
    return blend


def wrist_peaks(clips: Clips) -> np.ndarray:
    """When the racket wrist is fastest, in seconds from the labelled hit. The
    app has no labels, so this is the moment it takes as the hit."""
    times = np.broadcast_to(_PEAK_TIMES, (len(clips), len(_PEAK_TIMES)))
    points = normalise(positions_at(clips, times))
    moved = np.diff(points[:, :, RIGHT_WRIST], axis=1)
    fastest = np.linalg.norm(moved, axis=-1).argmax(axis=1)
    middles: np.ndarray = (_PEAK_TIMES[1:] + _PEAK_TIMES[:-1]) / 2
    return middles[fastest]


def normalise(points: Floats) -> Floats:
    """Centres every frame between the hips and divides by the size of the
    skeleton, so distance to the camera doesn't matter."""
    hips = points[:, :, [LEFT_HIP, RIGHT_HIP]].mean(axis=2, keepdims=True)
    extent = points.max(axis=2) - points.min(axis=2)
    size = np.linalg.norm(extent, axis=-1)[:, :, None, None]
    normalised: Floats = (points - hips) / np.maximum(size, 1e-6)
    return normalised


def to_input(points: Floats) -> Floats:
    """(clip, time, joint, xy) -> (clip, channel, time): positions, then
    speeds."""
    positions = normalise(points).reshape(len(points), len(OFFSETS), -1)
    speeds = np.gradient(positions, axis=1) * _SPEED_SCALE
    both: Floats = np.concatenate([positions, speeds], axis=2).astype(np.float32)
    return both.transpose(0, 2, 1)
