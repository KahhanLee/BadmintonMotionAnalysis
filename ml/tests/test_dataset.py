from pathlib import Path

import numpy as np
import pytest

from strokes.dataset import Clips, fill_gaps, load_clips, mirror
from strokes.labels import CLASSES, SHOT_TYPES


def test_every_class_except_idle_has_a_shot_type() -> None:
    assert set(SHOT_TYPES.values()) == set(CLASSES) - {"idle"}


def test_no_player_is_in_both_splits(clips: Clips) -> None:
    development, test = clips.split_test()
    assert set(test.players) == {"Carolina Marin"}
    assert "Carolina Marin" not in development.players
    assert len(development) + len(test) == len(clips)


def test_missing_frames_are_interpolated() -> None:
    clip = np.ones((10, 17, 2), np.float32) * np.arange(1, 11)[:, None, None]
    broken = clip.astype(np.float32).copy()
    broken[4] = 0
    filled = fill_gaps(broken)
    assert filled is not None
    np.testing.assert_allclose(filled, clip)


def test_clip_with_too_few_detections_is_dropped() -> None:
    clip = np.ones((10, 17, 2), np.float32)
    clip[:4] = 0
    assert fill_gaps(clip) is None


def test_mirroring_swaps_the_wrists_and_is_its_own_inverse() -> None:
    clip = np.random.default_rng(0).random((5, 17, 2)).astype(np.float32)
    mirrored = mirror(clip)
    np.testing.assert_allclose(mirrored[:, 10, 0], -clip[:, 9, 0])
    np.testing.assert_allclose(mirrored[:, 10, 1], clip[:, 9, 1])
    np.testing.assert_allclose(mirror(mirrored), clip)


@pytest.fixture
def raw_files(tmp_path: Path) -> tuple[Path, Path]:
    """Two clips of one rally: the near player smashes, the far one clears."""
    match = tmp_path / "set" / "final"
    match.mkdir(parents=True)
    (tmp_path / "set/match.csv").write_text(
        "id,video,winner,loser\n7,final,Ann LEE,Bo TAN\n", encoding="utf-8"
    )
    (match / "set1.csv").write_text(
        "rally,ball_round,player\n1,1.0,B\n1,2.0,A\n", encoding="utf-8"
    )
    joints = np.ones((50, 2, 17, 2), np.float32)
    joints[:, 0] = 5  # the far player
    np.savez(
        tmp_path / "joints.npz",
        names=np.array(["7_1_1_1", "7_1_1_2"]),
        labels=np.array(["Bottom_殺球", "Top_長球"]),
        lengths=np.array([25, 25]),
        joints=joints,
    )
    return tmp_path / "joints.npz", tmp_path / "set"


def test_near_player_is_loaded_with_label_and_name(
    raw_files: tuple[Path, Path], monkeypatch: pytest.MonkeyPatch
) -> None:
    monkeypatch.setattr("strokes.dataset._IDLE_SHARE", 1.0)
    loaded = load_clips(*raw_files)
    assert [CLASSES[label] for label in loaded.labels] == ["smash", "idle"]
    # Bo hit the smash, and was waiting while Ann cleared from the far side.
    assert list(loaded.players) == ["Bo Tan", "Bo Tan"]
    assert (loaded.joints == 1).all()
