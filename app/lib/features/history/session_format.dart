import 'package:shuttlesense/core/feature_flags.dart';
import 'package:shuttlesense/domain/session.dart';
import 'package:shuttlesense/domain/speed_unit.dart';

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// "Today", "Yesterday" or "Dec 5" relative to [now].
String relativeDay(DateTime date, DateTime now) {
  final d = DateTime(date.year, date.month, date.day);
  final n = DateTime(now.year, now.month, now.day);
  final days = n.difference(d).inDays;
  if (days == 0) return 'Today';
  if (days == 1) return 'Yesterday';
  return '${_months[date.month - 1]} ${date.day}';
}

/// "2m 42s", "45s".
String shortDuration(Duration d) {
  final m = d.inMinutes;
  final s = d.inSeconds % 60;
  return m == 0 ? '${s}s' : '${m}m ${s}s';
}

/// "Uploaded 120 FPS" or "Live 30 FPS".
String sourceLabel(Session s) =>
    '${s.source == SessionSource.live ? 'Live' : 'Uploaded'} ${s.fps} FPS';

/// History row subtitle, e.g. "Today · 48 strokes · 2m 42s · Uploaded 120 FPS".
String sessionSubtitle(Session s, DateTime now) => [
  relativeDay(s.recordedAt, now),
  '${s.totalStrokes} strokes',
  shortDuration(s.duration),
  sourceLabel(s),
].join(' · ');

/// The session's headline speed: max smash shuttle speed when measured and
/// shown ([FeatureFlags.showShuttleSpeed]), otherwise the fastest swing.
/// Null for an empty session.
({double kmh, bool isSwing})? headlineSpeed(
  Session s, {
  bool showShuttle = FeatureFlags.showShuttleSpeed,
}) {
  final smash = showShuttle ? s.maxSmashKmh : null;
  if (smash != null) return (kmh: smash, isSwing: false);
  final swing = s.maxSwingKmh;
  if (swing != null) return (kmh: swing, isSwing: true);
  return null;
}

/// "268 km/h" for a measured smash, "41 km/h swing" when only the swing
/// is known, so a swing speed is never mistaken for a shuttle speed.
String headlineSpeedText(
  Session s,
  SpeedUnit unit, {
  bool showShuttle = FeatureFlags.showShuttleSpeed,
}) {
  final speed = headlineSpeed(s, showShuttle: showShuttle);
  if (speed == null) return '—';
  final text = unit.formatWithUnit(speed.kmh);
  return speed.isSwing ? '$text swing' : text;
}

/// History filter chips (Stitch: All Sessions / Live / 120+ FPS).
enum HistoryFilter {
  all('All Sessions'),
  live('Live'),
  highFps('120+ FPS');

  const HistoryFilter(this.label);

  final String label;

  /// The chips to show. "120+ FPS" only matters for shuttle speed, so it is
  /// hidden with it.
  static List<HistoryFilter> visible({
    bool showShuttle = FeatureFlags.showShuttleSpeed,
  }) => [
    for (final f in values)
      if (f != HistoryFilter.highFps || showShuttle) f,
  ];

  bool matches(Session s) => switch (this) {
    HistoryFilter.all => true,
    HistoryFilter.live => s.source == SessionSource.live,
    HistoryFilter.highFps => s.isHighFps,
  };
}
