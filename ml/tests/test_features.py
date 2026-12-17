import numpy as np
import pytest

from conftest import ramp
from strokes.augment import augmented_window
from strokes.dataset import Clips
from strokes.features import (
    CHANNELS,
    OFFSETS,
    normalise,
    positions_at,
    to_input,
    window,
    wrist_peaks,
)


@pytest.mark.parametrize(("length", "fps"), [(30, 30), (25, 25), (24, 25)])
def test_the_hit_is_the_middle_frame(length: int, fps: int) -> None:
    times = np.array([[0, 0.1, -0.02, 9]])
    found = positions_at(ramp(length), times)[0, :, 0, 0]
    middle = length // 2
    expected = [middle, middle + 0.1 * fps, middle - 0.02 * fps, length - 1]
    np.testing.assert_allclose(found, expected, rtol=1e-5)


def test_slow_camera_keeps_steady_movement() -> None:
    # A straight line looks the same at any frame rate.
    clip = ramp(31)
    inner = np.abs(OFFSETS) <= 0.3
    np.testing.assert_allclose(
        window(clip, fps=12)[0, inner], window(clip)[0, inner], rtol=1e-4
    )


def test_input_ignores_position_and_distance(clips: Clips) -> None:
    points = window(clips)
    np.testing.assert_allclose(normalise(points * 3 + 7), normalise(points), atol=1e-4)
    assert to_input(points).shape == (len(clips), CHANNELS, len(OFFSETS))


def test_second_half_of_the_input_is_speed(clips: Clips) -> None:
    positions, speeds = np.split(to_input(window(clips)), 2, axis=1)
    inner = (positions[:, :, 2:] - positions[:, :, :-2]) / 2 * 5
    np.testing.assert_allclose(speeds[:, :, 1:-1], inner, atol=1e-5)


def test_wrist_peak_is_found() -> None:
    clip = ramp(30)
    joints = np.random.default_rng(0).random((1, 1, 17, 2)) * np.ones((1, 31, 1, 1))
    joints[:, 18:, 10, 1] += 0.4  # jumps between frames 17 and 18; the hit is 15
    moving = Clips(joints.astype(np.float32), clip.lengths, clip.labels, clip.players)
    assert wrist_peaks(moving)[0] == pytest.approx(2.5 / 30, abs=0.04)


def test_augmentation_is_repeatable_and_changes_the_clips(clips: Clips) -> None:
    first = augmented_window(clips, np.random.default_rng(1))
    again = augmented_window(clips, np.random.default_rng(1))
    np.testing.assert_array_equal(first, again)
    assert first.shape == window(clips).shape
    assert not np.allclose(first, window(clips))
