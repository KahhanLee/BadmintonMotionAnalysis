"""Join BST's 33,481 small skeleton files into one.

Run: uv run python -m strokes.pack <extracted dataset_npy folder>
"""

import sys
from pathlib import Path

import numpy as np

from strokes.dataset import SKELETONS

_SUFFIX = "_joints.npy"


def main() -> None:
    files = sorted(Path(sys.argv[1]).glob(f"*/*/*{_SUFFIX}"))
    clips = [np.load(file, allow_pickle=False).astype(np.float32) for file in files]
    np.savez(
        SKELETONS,
        names=np.array([file.name.removesuffix(_SUFFIX) for file in files]),
        labels=np.array([file.parent.name for file in files]),
        lengths=np.array([len(clip) for clip in clips]),
        joints=np.concatenate(clips),
    )
    print(f"{len(files)} clips -> {SKELETONS}")


if __name__ == "__main__":
    main()
