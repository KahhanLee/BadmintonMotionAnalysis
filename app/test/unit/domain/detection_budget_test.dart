import 'package:flutter_test/flutter_test.dart';
import 'package:shuttlesense/domain/detection_budget.dart';
import 'package:shuttlesense/domain/pose.dart';
import 'package:shuttlesense/domain/pose_metrics.dart';

Duration _ms(int ms) => Duration(milliseconds: ms);

/// A pose with every landmark at ([x], [y]) ± [size] / 2.
List<PoseLandmark> _person(double x, double y, double size) => [
  for (var i = 0; i < PoseIndex.count; i++)
    PoseLandmark(
      x + (i.isEven ? size / 2 : -size / 2),
      y + (i % 3 == 0 ? size / 2 : -size / 2),
    ),
];

void main() {
  group('DetectionBudget', () {
    DetectionBudget locked() {
      final budget = DetectionBudget();
      for (var i = 0; i < DetectionBudget.defaultLockAfterFrames; i++) {
        budget.update(tracked: true, switched: false, timestamp: _ms(i * 50));
      }
      return budget;
    }

    test('searches for several people at first', () {
      expect(DetectionBudget().numPoses, DetectionBudget.defaultSearchPoses);
    });

    test('tracks one person once the same player is followed', () {
      final budget = DetectionBudget();
      for (var i = 0; i < DetectionBudget.defaultLockAfterFrames - 1; i++) {
        expect(
          budget.update(tracked: true, switched: false, timestamp: _ms(i)),
          DetectionBudget.defaultSearchPoses,
        );
      }
      expect(
        budget.update(tracked: true, switched: false, timestamp: _ms(9)),
        DetectionBudget.trackPoses,
      );
    });

    test('a switch while searching starts the count again', () {
      final budget = DetectionBudget(lockAfterFrames: 3)
        ..update(tracked: true, switched: false, timestamp: _ms(0))
        ..update(tracked: true, switched: false, timestamp: _ms(1))
        ..update(tracked: true, switched: true, timestamp: _ms(2));
      expect(budget.numPoses, DetectionBudget.defaultSearchPoses);
    });

    test('searches again after the player is lost for a few frames', () {
      final budget = locked()
        ..update(tracked: false, switched: false, timestamp: _ms(600))
        ..update(tracked: false, switched: false, timestamp: _ms(650));
      expect(budget.numPoses, DetectionBudget.trackPoses);
      budget.update(tracked: false, switched: false, timestamp: _ms(700));
      expect(budget.numPoses, DetectionBudget.defaultSearchPoses);
    });

    test('one missed frame does not drop the lock', () {
      final budget = locked()
        ..update(tracked: false, switched: false, timestamp: _ms(600))
        ..update(tracked: true, switched: false, timestamp: _ms(650))
        ..update(tracked: false, switched: false, timestamp: _ms(700))
        ..update(tracked: false, switched: false, timestamp: _ms(750));
      expect(budget.numPoses, DetectionBudget.trackPoses);
    });

    test('searches again when the tracker switches person', () {
      final budget = locked()
        ..update(tracked: true, switched: true, timestamp: _ms(600));
      expect(budget.numPoses, DetectionBudget.defaultSearchPoses);
    });

    test('probes for a nearer player every few seconds', () {
      final budget = locked();
      final lockedAt = _ms((DetectionBudget.defaultLockAfterFrames - 1) * 50);
      final probeAt = lockedAt + DetectionBudget.defaultProbeEvery;
      expect(
        budget.update(tracked: true, switched: false, timestamp: probeAt),
        DetectionBudget.defaultSearchPoses,
      );
      expect(
        budget.update(
          tracked: true,
          switched: false,
          timestamp: probeAt + _ms(50),
        ),
        DetectionBudget.trackPoses,
      );
    });

    test('a probe that switches to a nearer player keeps searching', () {
      final budget = locked();
      final probeAt = _ms(450) + DetectionBudget.defaultProbeEvery;
      budget.update(tracked: true, switched: false, timestamp: probeAt);
      expect(
        budget.update(
          tracked: true,
          switched: true,
          timestamp: probeAt + _ms(50),
        ),
        DetectionBudget.defaultSearchPoses,
      );
    });

    test('a probe that finds nobody goes back to searching', () {
      final budget = locked();
      budget.update(
        tracked: true,
        switched: false,
        timestamp: _ms(450) + DetectionBudget.defaultProbeEvery,
      );
      expect(
        budget.update(tracked: false, switched: false, timestamp: _ms(9000)),
        DetectionBudget.defaultSearchPoses,
      );
    });

    test('reset goes back to searching', () {
      final budget = locked()..reset();
      expect(budget.numPoses, DetectionBudget.defaultSearchPoses);
    });
  });

  group('PoseTracker.lastSelectionSwitched', () {
    test('is false for the first pick and while following', () {
      final tracker = PoseTracker();
      tracker.select([_person(0.3, 0.5, 0.4)]);
      expect(tracker.lastSelectionSwitched, isFalse);
      tracker.select([_person(0.32, 0.5, 0.4)]);
      expect(tracker.lastSelectionSwitched, isFalse);
    });

    test('is true when the only person is somewhere else', () {
      final tracker = PoseTracker()..select([_person(0.2, 0.5, 0.4)]);
      tracker.select([_person(0.8, 0.5, 0.4)]);
      expect(tracker.lastSelectionSwitched, isTrue);
    });

    test('is true when a much larger person takes over', () {
      final tracker = PoseTracker()..select([_person(0.3, 0.5, 0.2)]);
      tracker.select([_person(0.3, 0.5, 0.2), _person(0.7, 0.5, 0.6)]);
      expect(tracker.lastSelectionSwitched, isTrue);
    });

    test('is false again after reset', () {
      final tracker = PoseTracker()
        ..select([_person(0.2, 0.5, 0.4)])
        ..select([_person(0.8, 0.5, 0.4)])
        ..reset();
      expect(tracker.lastSelectionSwitched, isFalse);
    });
  });
}
