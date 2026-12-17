"""Random changes to training clips that imitate the app's conditions."""

import numpy as np

from strokes.dataset import Clips, Floats
from strokes.features import OFFSETS, slow_camera, wrist_peaks

_FPS = (10, 30)  # webcams and slow laptops
_SHIFT_SECONDS = 0.05
_SPEED = (0.8, 1.15)  # amateurs swing slower than professionals
_STRETCH_Y = (0.85, 1.2)  # a tripod is lower than a broadcast camera
_SHEAR = 0.15
_TILT_RADIANS = 0.1
_NOISE = 0.01  # of the body's size


def augmented_window(clips: Clips, rng: np.random.Generator) -> Floats:
    n = len(clips)
    # Half of the clips are centred like in the app, on the wrist's peak.
    centre = np.where(rng.random(n) < 0.5, wrist_peaks(clips), 0)
    centre = centre + rng.uniform(-_SHIFT_SECONDS, _SHIFT_SECONDS, n)
    times = OFFSETS * rng.uniform(*_SPEED, (n, 1)) + centre[:, None]
    points = slow_camera(clips, times, rng.uniform(*_FPS, n), rng.random(n))

    tilt = rng.uniform(-_TILT_RADIANS, _TILT_RADIANS, n)
    stretch, shear = rng.uniform(*_STRETCH_Y, n), rng.uniform(-_SHEAR, _SHEAR, n)
    cos, sin = np.cos(tilt), np.sin(tilt)
    rotate = np.array([[cos, sin], [-sin, cos]]).transpose(2, 0, 1)
    view = np.zeros((n, 2, 2))
    view[:, 0, 0], view[:, 1, 1], view[:, 1, 0] = 1, stretch, shear
    changed = np.einsum("ntjc,ncd->ntjd", points, view @ rotate, optimize=True)
    noisy: Floats = (changed + rng.normal(0, _NOISE, changed.shape)).astype(np.float32)
    return noisy
