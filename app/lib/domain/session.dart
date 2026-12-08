import 'package:shuttlesense/domain/match_score.dart';
import 'package:shuttlesense/domain/stroke.dart';

enum SessionSource { live, upload }

enum MatchType {
  singles('Singles'),
  doubles('Doubles'),
  drill('Drill');

  const MatchType(this.label);

  final String label;
}

/// One live recording or one uploaded video (plan §8 `sessions`).
class Session {
  const Session({
    required this.id,
    required this.name,
    required this.source,
    required this.matchType,
    required this.fps,
    required this.duration,
    required this.recordedAt,
    required this.strokes,
    this.courtLabel,
    this.score,
  });

  final String id;
  final String name;
  final SessionSource source;
  final MatchType matchType;
  final int fps;
  final Duration duration;
  final DateTime recordedAt;
  final List<StrokeEvent> strokes;
  final String? courtLabel;
  final MatchScore? score;

  /// 120+ FPS uploads give reliable shuttle speeds (plan §3.3).
  bool get isHighFps => fps >= 120;

  int get totalStrokes => strokes.length;

  /// Distinct stroke classes seen in this session.
  int get strokeClassCount => strokes.map((s) => s.type).toSet().length;

  /// Number of strokes per type, most frequent first. Types with no strokes
  /// are left out.
  List<MapEntry<StrokeType, int>> get strokeCounts {
    final counts = <StrokeType, int>{};
    for (final s in strokes) {
      counts[s.type] = (counts[s.type] ?? 0) + 1;
    }
    final entries = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return List.unmodifiable(entries);
  }

  /// Fastest measured smash shuttle speed, or null if none was measured.
  double? get maxSmashKmh {
    final speeds = strokes
        .where((s) => s.type == StrokeType.smash && s.shuttleKmh != null)
        .map((s) => s.shuttleKmh ?? 0);
    if (speeds.isEmpty) return null;
    return speeds.reduce((a, b) => a > b ? a : b);
  }

  /// Fastest swing of any stroke. Used when no shuttle speed exists.
  double? get maxSwingKmh {
    if (strokes.isEmpty) return null;
    return strokes.map((s) => s.swingKmh).reduce((a, b) => a > b ? a : b);
  }

  double? get avgSwingKmh {
    if (strokes.isEmpty) return null;
    final total = strokes.fold<double>(0, (sum, s) => sum + s.swingKmh);
    return total / strokes.length;
  }
}
