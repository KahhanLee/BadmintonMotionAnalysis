"""Load the ShuttleSet skeletons published with BST.

Every clip is about one second long with the hit in the middle. It holds both
players; only the near-court one is used, because the app films from behind.
"""

import csv
from dataclasses import dataclass
from pathlib import Path

import numpy as np
from numpy.typing import NDArray

from strokes.labels import CLASSES, IDLE, SHOT_TYPES

type Floats = NDArray[np.float32]
type Ints = NDArray[np.int64]

DATA_DIR = Path(__file__).parents[2] / "data"
SKELETONS = DATA_DIR / "raw/bst/joints.npz"
LABELS_DIR = DATA_DIR / "raw/shuttleset/repo/ShuttleSet/set"

MAX_FRAMES = 31
_NEAR = 1  # BST stores the far player first
_MIN_DETECTED = 0.7
_IDLE_SHARE = 0.15  # of the opponent's strokes, so idle isn't the largest class
_MIRROR = np.array([0, 2, 1, 4, 3, 6, 5, 8, 7, 10, 9, 12, 11, 14, 13, 16, 15])

# Fixed before any tuning and used once, for the final score: a mix of men and
# women, and one left-hander. About a fifth of all strokes.
TEST_PLAYERS = frozenset(
    {
        "Anthony Sinisuka Ginting",
        "Carolina Marin",
        "Kidambi Srikanth",
        "Lee Cheuk Yiu",
        "Pornpawee Chochuwong",
        "Ratchanok Intanon",
    }
)
# Found from the data: their left wrist moves more than the right one.
LEFT_HANDED = frozenset({"Carolina Marin", "Kento Momota", "Supanida Katethong"})


@dataclass(frozen=True)
class Clips:
    joints: Floats  # (clip, MAX_FRAMES, 17, 2), padded with the last frame
    lengths: Ints
    labels: Ints  # index into CLASSES
    players: NDArray[np.str_]

    def __len__(self) -> int:
        return len(self.labels)

    def pick(self, rows: NDArray[np.bool_] | Ints) -> "Clips":
        return Clips(
            self.joints[rows],
            self.lengths[rows],
            self.labels[rows],
            self.players[rows],
        )

    def split_test(self) -> tuple["Clips", "Clips"]:
        """(development, test), with no player in both."""
        is_test = np.isin(self.players, list(TEST_PLAYERS))
        return self.pick(~is_test), self.pick(is_test)


def load_clips(
    skeletons: Path = SKELETONS, labels_dir: Path = LABELS_DIR, seed: int = 0
) -> Clips:
    with np.load(skeletons, allow_pickle=False) as file:
        names, folders = file["names"], file["labels"]
        lengths, frames = file["lengths"], file["joints"]
    starts = np.concatenate([[0], np.cumsum(lengths)])
    hitters = _read_hitters(labels_dir)
    keep_idle = np.random.default_rng(seed).random(len(names)) < _IDLE_SHARE

    joints, kept_lengths, labels, players = [], [], [], []
    for i, (name, folder) in enumerate(zip(names, folders, strict=True)):
        side, _, shot_type = str(folder).partition("_")
        hitter, opponent = hitters[str(name)]
        if side == "Bottom":
            label, player = SHOT_TYPES[shot_type], hitter
        elif side == "Top" and keep_idle[i]:
            # While the far player hits, the near one is between strokes.
            label, player = IDLE, opponent
        else:
            continue
        clip = fill_gaps(frames[starts[i] : starts[i + 1], _NEAR])
        if clip is None:
            continue
        if player in LEFT_HANDED:
            clip = mirror(clip)
        padding = ((0, MAX_FRAMES - len(clip)), (0, 0), (0, 0))
        joints.append(np.pad(clip, padding, mode="edge"))
        kept_lengths.append(len(clip))
        labels.append(CLASSES.index(label))
        players.append(player)
    return Clips(
        np.stack(joints).astype(np.float32),
        np.array(kept_lengths, np.int64),
        np.array(labels, np.int64),
        np.array(players),
    )


def fill_gaps(clip: Floats) -> Floats | None:
    """Interpolates frames where detection failed (stored as zeros). None when
    too many failed."""
    found = np.abs(clip).sum(axis=(1, 2)) > 0
    if found.mean() < _MIN_DETECTED:
        return None
    frames = np.arange(len(clip))
    columns = clip.reshape(len(clip), -1)
    filled = [np.interp(frames, frames[found], column[found]) for column in columns.T]
    return np.stack(filled, axis=1).reshape(clip.shape).astype(np.float32)


def mirror(clip: Floats) -> Floats:
    """Turns a left-hander into a right-hander."""
    mirrored: Floats = clip[:, _MIRROR] * np.array([-1, 1], np.float32)
    return mirrored


def _read_hitters(labels_dir: Path) -> dict[str, tuple[str, str]]:
    """Clip name (match_set_rally_stroke) -> (hitter, opponent)."""
    hitters = {}
    for match in _read_csv(labels_dir / "match.csv"):
        winner, loser = (match[key].strip().title() for key in ("winner", "loser"))
        for path in (labels_dir / match["video"]).glob("set*.csv"):
            game = path.stem.removeprefix("set")
            for row in _read_csv(path):
                stroke = int(float(row["ball_round"]))
                name = f"{match['id']}_{game}_{row['rally']}_{stroke}"
                a_hits = row["player"] == "A"  # ShuttleSet: A is the winner
                hitters[name] = (winner, loser) if a_hits else (loser, winner)
    return hitters


def _read_csv(path: Path) -> list[dict[str, str]]:
    with path.open(encoding="utf-8-sig", newline="") as file:
        return list(csv.DictReader(file))
