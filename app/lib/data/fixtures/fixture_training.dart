import 'package:shuttlesense/domain/training.dart';

/// Drill library, Improve plan and beginner path from the Stitch mock-ups
/// (strength_skill_training, beginner_guided_home).
abstract final class FixtureTraining {
  static const drills = <Drill>[
    Drill(
      id: 'shadow-overhead-pronation',
      name: 'Shadow Overhead Pronation',
      category: DrillCategory.skill,
      focus: DrillFocus.smash,
      durationMin: 10,
      prescription: '3 × 12 swings',
      description:
          'Snap forearm through full elbow extension at highest contact '
          'point without dropping the non-racket shoulder.',
      liveTrackable: true,
    ),
    Drill(
      id: 'six-corner-split-step',
      name: '6-Corner Split-Step Shadow',
      category: DrillCategory.skill,
      focus: DrillFocus.footwork,
      durationMin: 12,
      prescription: '4 × 45s',
      description:
          'Time your split-step landing before pushing off to rear forehand '
          'and backhand corners.',
    ),
    Drill(
      id: 'tight-spinning-net',
      name: 'Tight Spinning Net Tumbling',
      category: DrillCategory.skill,
      focus: DrillFocus.netPlay,
      durationMin: 8,
      prescription: '3 × 15 shuttles',
      description:
          'Relax grip pressure until contact, slicing across the cork for '
          'low tape clearance.',
    ),
    Drill(
      id: 'rotational-med-ball',
      name: 'Rotational Med-Ball Throw',
      category: DrillCategory.strength,
      focus: DrillFocus.corePower,
      prescription: '3 × 10 reps · 3 kg',
      description:
          'Builds hip-to-shoulder kinetic chain torque for faster overhead '
          'smash acceleration.',
    ),
    Drill(
      id: 'explosive-lunge-split-squat',
      name: 'Explosive Lunge Split Squat',
      category: DrillCategory.strength,
      focus: DrillFocus.legStrength,
      prescription: '3 × 8 / leg · Bodyweight',
      description:
          'Improves braking stability on deep net lunges and speeds up '
          'recovery push-off.',
    ),
    Drill(
      id: 'forearm-pronation-band',
      name: 'Forearm Pronation Band',
      category: DrillCategory.strength,
      focus: DrillFocus.wristArm,
      prescription: '3 × 15 reps · Light Band',
      description:
          'Strengthens rotator cuff and forearm snap for crisp late-game '
          'drives and clears.',
    ),
  ];

  static const planSummary =
      'Smash elbow extension dropped 11° in late rallies and recovery '
      'split averaged 0.48s.';

  static const weakPoints = <WeakPoint>[
    WeakPoint(label: 'Impact elbow', value: '162°', target: '173°'),
    WeakPoint(label: 'Split recovery', value: '0.48s avg', target: null),
  ];

  static const planTarget = '+12 km/h';

  static const schedule = <String>[
    'Mon · Overhead Pronation (10m) + Med-Ball Throw',
    'Wed · 6-Corner Split-Step (12m) + Split Squats',
    'Fri · Net Tumbling (8m) + Forearm Band',
  ];

  static const beginnerPath = BeginnerPath(
    week: 1,
    totalWeeks: 4,
    focusTitle: 'High Clear Fundamentals',
    focusDescription:
        'Reach up high and swing smoothly in front of your body. Aim for 15 '
        'clean clears today.',
    focusMinutes: 10,
    formScorePercent: 82,
    formScoreNote: 'Good contact height',
    sessionsDone: 2,
    sessionsGoal: 3,
    lessons: [
      StrokeLesson(name: 'Forehand Serve', status: StrokeLessonStatus.learned),
      StrokeLesson(
        name: 'Overhead Clear',
        status: StrokeLessonStatus.inProgress,
      ),
      StrokeLesson(name: 'Net Lift & Drop', status: StrokeLessonStatus.next),
      StrokeLesson(name: 'Smash', status: StrokeLessonStatus.locked),
    ],
  );
}
