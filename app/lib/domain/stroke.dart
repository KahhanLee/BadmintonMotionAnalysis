/// Stroke classes recognised by the classifier (plan §0.4; `drive` is
/// post-MVP but kept so stored data never has to be migrated).
enum StrokeType {
  smash('Smash'),
  clear('Clear'),
  drop('Drop'),
  netShot('Net'),
  lift('Lift'),
  serve('Serve'),
  drive('Drive');

  const StrokeType(this.label);

  final String label;
}

/// One detected shot in a session.
class StrokeEvent {
  const StrokeEvent({
    required this.type,
    required this.variant,
    required this.impactAt,
    required this.swingKmh,
    required this.confidence,
    this.shuttleKmh,
    this.shuttleIsEstimate = true,
  });

  final StrokeType type;

  /// Display name, e.g. "Jump Smash", "Fast Drop".
  final String variant;

  /// Time of impact from the start of the video.
  final Duration impactAt;

  /// Estimated 3D wrist speed at impact, not racket-head speed (plan §0.5).
  final double swingKmh;

  /// Shuttle speed, or null when it couldn't be measured (live mode in the
  /// MVP, or uploads below 120 FPS).
  final double? shuttleKmh;

  final bool shuttleIsEstimate;

  /// Classifier confidence, 0..1.
  final double confidence;
}
