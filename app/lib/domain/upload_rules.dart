/// Upload limits (plan §1 and §0.2). The solo MVP accepts clips only.
abstract final class UploadRules {
  static const maxClipLength = Duration(minutes: 3);

  /// Full matches (one game to 21) come after the MVP.
  static const maxFullMatchLength = Duration(minutes: 30);

  /// Below this, shuttle speed can only be estimated (plan §3.3).
  static const accurateShuttleFps = 120;
}

/// Why a picked video can't be uploaded, or a hint to show with it.
sealed class UploadCheck {
  const UploadCheck();
}

final class UploadOk extends UploadCheck {
  const UploadOk({required this.lowFpsHint});

  /// True when the video is below 120 FPS: shuttle speed will be estimated.
  final bool lowFpsHint;
}

final class UploadTooLong extends UploadCheck {
  const UploadTooLong(this.length);

  final Duration length;

  String get message =>
      'This video is ${formatClock(length)}. Clips can be up to 3:00 — '
      'please trim it in your gallery app first.';
}

final class UploadEmpty extends UploadCheck {
  const UploadEmpty();

  String get message => 'This video has no length. Pick another file.';
}

/// Checks a picked video against the MVP clip rules.
UploadCheck checkClip({required Duration length, required int fps}) {
  if (length <= Duration.zero) return const UploadEmpty();
  if (length > UploadRules.maxClipLength) return UploadTooLong(length);
  return UploadOk(lowFpsHint: fps < UploadRules.accurateShuttleFps);
}

/// "m:ss" for clips, "h:mm:ss" past an hour, e.g. 162 s → "2:42".
String formatClock(Duration d) {
  final totalSeconds = d.inSeconds.abs();
  final h = totalSeconds ~/ 3600;
  final m = (totalSeconds % 3600) ~/ 60;
  final s = (totalSeconds % 60).toString().padLeft(2, '0');
  if (h > 0) return '$h:${m.toString().padLeft(2, '0')}:$s';
  return '$m:$s';
}

/// Zero-padded "mm:ss" used on the video timeline, e.g. "01:14".
String formatTimestamp(Duration d) {
  final totalSeconds = d.inSeconds.abs();
  final m = (totalSeconds ~/ 60).toString().padLeft(2, '0');
  final s = (totalSeconds % 60).toString().padLeft(2, '0');
  return '$m:$s';
}
