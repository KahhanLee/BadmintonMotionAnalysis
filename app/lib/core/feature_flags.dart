/// Features that exist in the data model but are hidden in the UI.
abstract final class FeatureFlags {
  /// Shuttle speed (plan v1.4, §0.5a). It can't be measured honestly from
  /// a phone behind the baseline at 30 FPS, so the UI shows the estimated
  /// swing speed instead. It returns as a stretch goal after S8, measured
  /// from flight time on ≥ 120 FPS uploads. The nullable shuttle fields in
  /// `Session` and `StrokeEvent` stay so nothing has to be migrated then.
  static const showShuttleSpeed = false;
}
