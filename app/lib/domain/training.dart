/// Drill library and beginner path models (plan §8 `drills`,
/// `beginner_progress`).
enum DrillCategory { skill, strength }

enum DrillFocus {
  smash('Smash'),
  footwork('Footwork'),
  netPlay('Net Play'),
  corePower('Core Power'),
  legStrength('Leg Strength'),
  wristArm('Wrist & Arm');

  const DrillFocus(this.label);

  final String label;
}

class Drill {
  const Drill({
    required this.id,
    required this.name,
    required this.category,
    required this.focus,
    required this.prescription,
    required this.description,
    this.durationMin,
    this.liveTrackable = false,
  });

  final String id;
  final String name;
  final DrillCategory category;
  final DrillFocus focus;

  /// e.g. "3 × 12 swings", "3 × 10 reps · 3 kg".
  final String prescription;
  final String description;
  final int? durationMin;

  /// Can be counted with "Track with Live Cam".
  final bool liveTrackable;
}

/// A measured weak point from the latest session (Improve tab).
class WeakPoint {
  const WeakPoint({
    required this.label,
    required this.value,
    required this.target,
  });

  final String label;

  /// Display strings, e.g. "162°" and "173°".
  final String value;
  final String? target;
}

enum StrokeLessonStatus {
  learned('Learned'),
  inProgress('In Progress'),
  next('Next'),
  locked('Locked');

  const StrokeLessonStatus(this.label);

  final String label;
}

class StrokeLesson {
  const StrokeLesson({required this.name, required this.status});

  final String name;
  final StrokeLessonStatus status;
}

/// Beginner Guided Home content for the current week.
class BeginnerPath {
  const BeginnerPath({
    required this.week,
    required this.totalWeeks,
    required this.focusTitle,
    required this.focusDescription,
    required this.focusMinutes,
    required this.formScorePercent,
    required this.formScoreNote,
    required this.sessionsDone,
    required this.sessionsGoal,
    required this.lessons,
  });

  final int week;
  final int totalWeeks;
  final String focusTitle;
  final String focusDescription;
  final int focusMinutes;
  final int formScorePercent;
  final String formScoreNote;
  final int sessionsDone;
  final int sessionsGoal;
  final List<StrokeLesson> lessons;
}
