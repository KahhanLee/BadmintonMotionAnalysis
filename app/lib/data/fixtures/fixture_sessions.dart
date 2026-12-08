import 'dart:math';

import 'package:shuttlesense/domain/match_score.dart';
import 'package:shuttlesense/domain/session.dart';
import 'package:shuttlesense/domain/stroke.dart';

/// Mock sessions for S1 (plan §2.3). Stroke count (48), max smash (268 km/h)
/// and the three timeline highlights match the Stitch mock-ups. The average
/// swing comes out lower than the mock's 136 km/h because net shots and
/// serves are included; it's calculated, not hard-coded.
abstract final class FixtureSessions {
  static final today = DateTime(2026, 12, 8, 19, 30);

  static final eveningClubSparring = Session(
    id: 'evening-club-sparring',
    name: 'Evening Club Sparring',
    courtLabel: 'Court 3',
    source: SessionSource.upload,
    matchType: MatchType.singles,
    fps: 120,
    duration: const Duration(minutes: 2, seconds: 42),
    recordedAt: today,
    score: const MatchScore(player: 21, opponent: 17),
    strokes: _generate(
      seed: 1,
      length: const Duration(minutes: 2, seconds: 42),
      counts: const {
        StrokeType.smash: 14,
        StrokeType.clear: 12,
        StrokeType.drop: 9,
        StrokeType.netShot: 7,
        StrokeType.lift: 4,
        StrokeType.serve: 2,
      },
      highlights: const [
        StrokeEvent(
          type: StrokeType.smash,
          variant: 'Jump Smash',
          impactAt: Duration(minutes: 1, seconds: 14),
          swingKmh: 148,
          shuttleKmh: 268,
          shuttleIsEstimate: false,
          confidence: 0.96,
        ),
        StrokeEvent(
          type: StrokeType.drop,
          variant: 'Fast Drop',
          impactAt: Duration(minutes: 1, seconds: 8),
          swingKmh: 84,
          shuttleKmh: 118,
          shuttleIsEstimate: false,
          confidence: 0.91,
        ),
        StrokeEvent(
          type: StrokeType.clear,
          variant: 'High Clear',
          impactAt: Duration(seconds: 56),
          swingKmh: 129,
          shuttleKmh: 192,
          shuttleIsEstimate: false,
          confidence: 0.89,
        ),
      ],
      maxSmash: 268,
      shuttleMeasured: true,
    ),
  );

  static final coachSmashDrill = Session(
    id: 'coach-smash-drill',
    name: 'Coach Kenji — Smash Drill',
    source: SessionSource.upload,
    matchType: MatchType.drill,
    fps: 240,
    duration: const Duration(minutes: 2, seconds: 58),
    recordedAt: DateTime(2026, 12, 5, 18),
    strokes: _generate(
      seed: 2,
      length: const Duration(minutes: 2, seconds: 58),
      counts: const {
        StrokeType.smash: 40,
        StrokeType.clear: 14,
        StrokeType.lift: 8,
      },
      maxSmash: 261,
      shuttleMeasured: true,
    ),
  );

  static final singlesFootwork = Session(
    id: 'singles-footwork-clears',
    name: 'Singles Footwork & Clears',
    source: SessionSource.live,
    matchType: MatchType.drill,
    fps: 30,
    duration: const Duration(minutes: 1, seconds: 55),
    recordedAt: DateTime(2026, 12, 2, 20),
    strokes: _generate(
      seed: 3,
      length: const Duration(minutes: 1, seconds: 55),
      counts: const {
        StrokeType.clear: 18,
        StrokeType.smash: 8,
        StrokeType.drop: 6,
        StrokeType.lift: 4,
      },
      maxSmash: 244,
      shuttleMeasured: false,
    ),
  );

  /// Most recent first.
  static final all = List<Session>.unmodifiable([
    eveningClubSparring,
    coachSmashDrill,
    singlesFootwork,
  ]);

  /// Weekly peak smash for the History trend (W1..W6), km/h.
  static const weeklyPeakSmash = <double>[254, 257, 259, 262, 265, 268];

  /// Deterministic fake strokes: same seed, same data, so tests and
  /// screenshots stay stable.
  static List<StrokeEvent> _generate({
    required int seed,
    required Duration length,
    required Map<StrokeType, int> counts,
    required double maxSmash,
    required bool shuttleMeasured,
    List<StrokeEvent> highlights = const [],
  }) {
    final random = Random(seed);
    final strokes = <StrokeEvent>[...highlights];
    final remaining = Map.of(counts);
    for (final h in highlights) {
      remaining[h.type] = (remaining[h.type] ?? 1) - 1;
    }
    final seconds = length.inSeconds;
    // The session's peak smash: from a highlight if one is a smash,
    // otherwise the first generated smash is set to exactly [maxSmash].
    var peakPlaced = highlights.any((h) => h.type == StrokeType.smash);
    remaining.forEach((type, count) {
      for (var i = 0; i < count; i++) {
        final profile = _profiles[type] ?? _profiles[StrokeType.clear];
        final (swingBase, shuttleRatio) = profile ?? (110.0, 1.4);
        final swing = swingBase + random.nextDouble() * 20 - 10;
        final rawShuttle = swing * shuttleRatio;
        final isPeak = type == StrokeType.smash && !peakPlaced;
        if (isPeak) peakPlaced = true;
        final shuttle = switch (type) {
          _ when isPeak => maxSmash,
          StrokeType.smash => min(
            rawShuttle,
            maxSmash - 1 - random.nextInt(20),
          ),
          _ => rawShuttle,
        };
        strokes.add(
          StrokeEvent(
            type: type,
            variant: type.label,
            impactAt: Duration(seconds: 2 + random.nextInt(seconds - 4)),
            swingKmh: swing.roundToDouble(),
            shuttleKmh: shuttleMeasured ? shuttle.roundToDouble() : null,
            shuttleIsEstimate: !shuttleMeasured,
            confidence: 0.8 + random.nextDouble() * 0.18,
          ),
        );
      }
    });
    strokes.sort((a, b) => b.impactAt.compareTo(a.impactAt));
    return List.unmodifiable(strokes);
  }

  /// (typical swing km/h, shuttle/swing ratio) per stroke type.
  static const _profiles = <StrokeType, (double, double)>{
    StrokeType.smash: (145, 1.75),
    StrokeType.clear: (128, 1.5),
    StrokeType.drop: (88, 1.35),
    StrokeType.netShot: (55, 1.1),
    StrokeType.lift: (100, 1.4),
    StrokeType.serve: (60, 1.2),
    StrokeType.drive: (120, 1.45),
  };
}
