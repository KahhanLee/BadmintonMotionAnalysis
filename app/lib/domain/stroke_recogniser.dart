import 'package:shuttlesense/domain/impact_detector.dart';
import 'package:shuttlesense/domain/pose.dart';
import 'package:shuttlesense/domain/stroke.dart';
import 'package:shuttlesense/domain/stroke_cnn.dart';
import 'package:shuttlesense/domain/stroke_features.dart';

/// A stroke the model recognised in the live picture.
class RecognisedStroke {
  const RecognisedStroke({
    required this.at,
    required this.type,
    required this.confidence,
  });

  final Duration at;

  /// Null when the model saw a stroke but isn't sure which.
  final StrokeType? type;

  /// The model's probability for its best guess, 0..1.
  final double confidence;
}

/// Finds strokes in the live pose stream and names them (S4).
///
/// A wrist-speed peak marks a possible hit. Once the follow-through has been
/// seen ([StrokeWindow.reach] later), the model looks at the movement around
/// it. It drops peaks that weren't strokes, such as walking arm swing.
class StrokeRecogniser {
  StrokeRecogniser(this._model, {required this.rightHanded});

  /// Lower than the swing-speed trigger: the wrist is slow in net shots and
  /// serves. In the training data 15 km/h misses about half of the net
  /// shots, 8 km/h about one in eight. The model sorts out the extra peaks.
  static const triggerKmh = 8.0;

  /// Peaks closer together than this belong to one stroke (the backswing,
  /// the hit, the follow-through) and the fastest one is the hit. In
  /// ShuttleSet, 99% of a player's own strokes are further apart.
  static const sameStroke = Duration(milliseconds: 700);

  static const _keep = Duration(milliseconds: 1500);

  final StrokeCnn _model;
  final bool rightHanded;

  final _peaks = ImpactDetector(
    thresholdKmh: triggerKmh,
    refractory: Duration.zero,
  );
  List<StrokePose> _poses = const [];

  /// The peak waiting for its follow-through, and the last recognised one.
  SwingEvent? _pending;
  SwingEvent? _lastHit;
  int _count = 0;
  RecognisedStroke? _last;

  /// The latest stroke, or null before the first one.
  RecognisedStroke? get last => _last;

  /// Strokes seen so far, including the ones the model wasn't sure about.
  int get count => _count;

  /// Adds a frame with the racket wrist's speed in it. Call [reset] instead
  /// when nobody is in view.
  void add(PoseFrame frame, {required double? kmh, double aspectRatio = 1}) {
    final now = frame.timestamp;
    if (_poses.isNotEmpty && now <= _poses.last.timestamp) reset();
    final pose = StrokePose.of(
      frame,
      rightHanded: rightHanded,
      aspectRatio: aspectRatio,
    );
    _poses = [
      for (final p in _poses)
        if (now - p.timestamp <= _keep) p,
      pose,
    ];
    if (_peaks.add(now, kmh) case final peak?) _addPeak(peak);
    if (_pending case final hit? when now - hit.at >= StrokeWindow.reach) {
      _pending = null;
      _classify(hit);
    }
  }

  /// Forgets the movement so far (player lost, video looped), but keeps the
  /// strokes already found.
  void reset() {
    _poses = const [];
    _pending = null;
    _peaks.reset();
  }

  void _addPeak(SwingEvent peak) {
    final rival = _pending ?? _lastHit;
    if (_isSameStroke(peak, rival) && peak.peakKmh <= rival!.peakKmh) return;
    _pending = peak;
  }

  void _classify(SwingEvent hit) {
    final input = StrokeWindow.around(hit.at, _poses);
    if (input == null) return;
    final (:type, :confidence) = _model.classify(input);
    if (type == null) return;
    // A faster peak right after a recognised one corrects it.
    if (!_isSameStroke(hit, _lastHit)) _count++;
    _lastHit = hit;
    _last = RecognisedStroke(
      at: hit.at,
      type: confidence >= _model.minConfidence ? type : null,
      confidence: confidence,
    );
  }

  static bool _isSameStroke(SwingEvent a, SwingEvent? b) =>
      b != null && (a.at - b.at).abs() < sameStroke;
}
