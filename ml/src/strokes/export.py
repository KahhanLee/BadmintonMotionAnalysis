"""Write the trained model for the Flutter app, and a golden file that lets the
Dart tests check they get the same answers.

Run: uv run python -m strokes.export
"""

import base64
import json
from pathlib import Path
from typing import Any

import numpy as np
import torch
from torch import Tensor, nn

from strokes.dataset import Clips, Floats
from strokes.features import COCO_JOINTS, to_input, window
from strokes.labels import CLASSES
from strokes.models import StrokeCnn
from strokes.train import CHECKPOINT

_REPO = Path(__file__).parents[3]
MODEL_FILE = _REPO / "app/assets/models/stroke_cnn.json"
GOLDEN_FILE = _REPO / "fixtures/golden/stroke_cnn.json"


def to_json(model: StrokeCnn, min_confidence: float) -> dict[str, Any]:
    """The layers in order, and all weights as one block of little-endian
    float32 numbers. ReLU belongs to the layer before it; dropout is only used
    in training."""
    layers: list[dict[str, Any]] = []
    weights: list[Tensor] = []
    modules = list(model.layers)
    channels = 0
    for i, module in enumerate(modules):
        match module:
            case nn.Conv1d():
                norm = modules[i + 1]
                assert isinstance(norm, nn.BatchNorm1d)  # noqa: S101
                weights += _merge(module, norm)
                channels = module.out_channels
                layers.append(
                    {"type": "conv", "in": module.in_channels, "out": channels}
                )
            case nn.MaxPool1d():
                layers.append({"type": "pool", "channels": channels})
            case nn.Linear():
                weights += [module.weight, module.bias]
                layers.append(
                    {
                        "type": "dense",
                        "in": module.in_features,
                        "out": module.out_features,
                        "relu": module is not modules[-1],
                    }
                )
    block = torch.cat([w.detach().flatten() for w in weights]).numpy().astype("<f4")
    return {
        "classes": list(CLASSES),
        "minConfidence": min_confidence,
        "layers": layers,
        "weights": base64.b64encode(block.tobytes()).decode(),
    }


def _merge(conv: nn.Conv1d, norm: nn.BatchNorm1d) -> list[Tensor]:
    """Folds batch normalisation into the convolution before it: at inference
    it only scales and shifts each channel."""
    assert conv.bias is not None  # noqa: S101
    assert norm.running_var is not None and norm.running_mean is not None  # noqa: S101
    scale = norm.weight / torch.sqrt(norm.running_var + norm.eps)
    bias = (conv.bias - norm.running_mean) * scale + norm.bias
    return [conv.weight * scale[:, None, None], bias]


def golden(model: StrokeCnn) -> dict[str, Any]:
    """Made-up clips (no dataset content) with the expected input and output."""
    rng = np.random.default_rng(0)
    cases = []
    for length, fps in ((30, 30), (25, 25)):
        rest = rng.random((17, 2))
        sway = rng.normal(0, 0.02, (length, 17, 2)).cumsum(axis=0)
        joints = (rest + sway).astype(np.float32)
        clip = Clips(
            joints[None], np.array([length]), np.zeros(1, np.int64), np.array(["x"])
        )
        points: Floats = window(clip)
        cases.append(
            {
                "fps": fps,
                "hitFrame": length // 2,
                "joints": _rounded(joints[:, COCO_JOINTS]),
                "input": _rounded(to_input(points)[0]),
                "probabilities": _rounded(model.probabilities(points)[0]),
            }
        )
    return {"cases": cases}


def _rounded(values: Floats) -> list[Any]:
    result: list[Any] = np.round(values.astype(np.float64), 6).tolist()
    return result


def main() -> None:
    saved = torch.load(CHECKPOINT, weights_only=True)
    model = StrokeCnn()
    model.load_state_dict(saved["model"])
    model.eval()
    for path, content in (
        (MODEL_FILE, to_json(model, saved["min_confidence"])),
        (GOLDEN_FILE, golden(model)),
    ):
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(json.dumps(content) + "\n", encoding="utf-8", newline="\n")
        print(f"{path.relative_to(_REPO)}: {path.stat().st_size / 1024:.0f} KB")


if __name__ == "__main__":
    main()
