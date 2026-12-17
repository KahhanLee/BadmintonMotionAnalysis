"""The app's stroke classes and how ShuttleSet's 18 shot types map to them."""

from collections.abc import Mapping

# Same names as `StrokeType` in app/lib/domain/stroke.dart, plus idle.
CLASSES = ("smash", "clear", "drop", "netShot", "lift", "drive", "serve", "idle")
IDLE = "idle"

# ShuttleSet publishes its labels in Chinese; its README gives the English.
SHOT_TYPES: Mapping[str, str] = {
    "殺球": "smash",
    "點扣": "smash",  # wrist smash
    "撲球": "smash",  # rush: a kill at the net
    "長球": "clear",
    "切球": "drop",
    "過渡切球": "drop",  # passive drop
    "放小球": "netShot",
    "擋小球": "netShot",  # return net
    "勾球": "netShot",  # cross-court net shot
    "挑球": "lift",  # lob
    "防守回挑": "lift",  # defensive return lob
    "推球": "lift",  # push: the same movement as a lift, played flatter
    "平球": "drive",
    "小平球": "drive",  # driven flight
    "後場抽平球": "drive",  # back-court drive
    "防守回抽": "drive",  # defensive return drive
    "發短球": "serve",
    "發長球": "serve",
}
