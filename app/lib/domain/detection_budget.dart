/// How many people the web pose model looks for (S3 web FPS fix).
///
/// MediaPipe re-runs its slow person detector on every frame where it
/// tracks fewer people than its `numPoses` setting. With 3 (to pick the
/// nearest of several players) and one person in view, that's every frame:
/// about 65 ms instead of 35 ms per frame on the S2 test PC.
///
/// So: search with [searchPoses] until the same player has been followed
/// for [lockAfterFrames] frames, then track only that player (1 pose).
/// Go back to searching when the player is lost for [searchAfterMissed]
/// frames, or the tracker switched to someone else. Every [probeEvery], one
/// frame searches again, so a nearer player can still take over.
class DetectionBudget {
  DetectionBudget({
    this.searchPoses = defaultSearchPoses,
    this.lockAfterFrames = defaultLockAfterFrames,
    this.searchAfterMissed = defaultSearchAfterMissed,
    this.probeEvery = defaultProbeEvery,
  }) : assert(searchPoses >= trackPoses, 'searchPoses must be at least 1'),
       assert(lockAfterFrames >= 1, 'lockAfterFrames must be at least 1'),
       assert(searchAfterMissed >= 1, 'searchAfterMissed must be at least 1');

  static const trackPoses = 1;
  static const defaultSearchPoses = 3;
  static const defaultLockAfterFrames = 10;
  static const defaultSearchAfterMissed = 3;
  static const defaultProbeEvery = Duration(seconds: 5);

  final int searchPoses;
  final int lockAfterFrames;
  final int searchAfterMissed;
  final Duration probeEvery;

  _Mode _mode = _Mode.search;
  int _streak = 0;
  int _missed = 0;
  Duration? _lastProbe;

  /// The `numPoses` the model should use for the next frame.
  int get numPoses => _mode == _Mode.track ? trackPoses : searchPoses;

  /// Adds one result: [tracked] when a player was followed in this frame,
  /// [switched] when the tracker jumped to a different person. Returns the
  /// `numPoses` for the next frame.
  int update({
    required bool tracked,
    required bool switched,
    required Duration timestamp,
  }) {
    switch (_mode) {
      case _Mode.search:
        _streak = tracked && !switched ? _streak + 1 : 0;
        if (_streak >= lockAfterFrames) _lock(timestamp);
      case _Mode.probe:
        // A switch during the probe means a nearer player took over: keep
        // searching until the tracker settles on them, because the 1-pose
        // model picks its own person and may not follow the switch.
        if (tracked && !switched) {
          _lock(timestamp);
        } else {
          _search();
        }
      case _Mode.track:
        if (switched) {
          _search();
        } else if (!tracked) {
          if (++_missed >= searchAfterMissed) _search();
        } else {
          _missed = 0;
          final last = _lastProbe;
          if (last != null && timestamp - last >= probeEvery) {
            _mode = _Mode.probe;
          }
        }
    }
    return numPoses;
  }

  void reset() => _search();

  void _lock(Duration timestamp) {
    _mode = _Mode.track;
    _missed = 0;
    _lastProbe = timestamp;
  }

  void _search() {
    _mode = _Mode.search;
    _streak = 0;
    _missed = 0;
    _lastProbe = null;
  }
}

enum _Mode { search, track, probe }
