import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

typedef FontApplier = TextStyle Function(TextStyle style);

/// Applies the three ShuttleSense font families to a [TextStyle].
///
/// [google] loads Mona Sans, Commissioner and Source Code Pro through
/// google_fonts. [system] uses platform fonts, for widget tests (which have
/// no network) and as a fallback.
class AppFonts {
  const AppFonts({
    required this.heading,
    required this.body,
    required this.mono,
  });

  /// Headings and titles.
  final FontApplier heading;

  /// Body text, labels and buttons.
  final FontApplier body;

  /// Numbers that change live: speeds, timers, FPS, angles.
  final FontApplier mono;

  static const google = AppFonts(
    heading: _monaSans,
    body: _commissioner,
    mono: _sourceCodePro,
  );

  static const system = AppFonts(
    heading: _unchanged,
    body: _unchanged,
    mono: _monospace,
  );

  static TextStyle _monaSans(TextStyle s) => GoogleFonts.monaSans(textStyle: s);

  static TextStyle _commissioner(TextStyle s) =>
      GoogleFonts.commissioner(textStyle: s);

  static TextStyle _sourceCodePro(TextStyle s) =>
      GoogleFonts.sourceCodePro(textStyle: s);

  static TextStyle _unchanged(TextStyle s) => s;

  static TextStyle _monospace(TextStyle s) =>
      s.copyWith(fontFamily: 'monospace');
}

/// Which fonts the app uses. Tests override this with [AppFonts.system].
final appFontsProvider = Provider<AppFonts>((ref) => AppFonts.google);
