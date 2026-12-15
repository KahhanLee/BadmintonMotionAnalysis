import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shuttlesense/data/fixtures/fixture_sessions.dart';
import 'package:shuttlesense/domain/speed_unit.dart';
import 'package:shuttlesense/domain/user_role.dart';
import 'package:shuttlesense/widgets/pills.dart';
import 'package:shuttlesense/widgets/score_input.dart';

import '../helpers/pump_app.dart';

void main() {
  testWidgets('Report shows the latest session with its stroke filter', (
    tester,
  ) async {
    await pumpApp(tester, role: UserRole.club);

    expect(find.textContaining('Evening Club Sparring'), findsWidgets);
    expect(find.text('48'), findsOneWidget);
    // Shuttle speed is hidden (plan v1.4), so the tile shows the max swing.
    expect(find.text(_maxSwing(SpeedUnit.kmh)), findsOneWidget);
    expect(find.text('268'), findsNothing);

    await tester.tap(find.text('Smash (14)'));
    await tester.pumpAndSettle();
    expect(find.text('Jump Smash'), findsOneWidget);
    expect(find.text('Fast Drop'), findsNothing);

    await tester.tap(find.text('Speed Charts'));
    await tester.pumpAndSettle();
    expect(find.text('Stroke Distribution'), findsOneWidget);
  });

  testWidgets('tapping a stroke moves the video to that impact', (
    tester,
  ) async {
    await pumpApp(tester, role: UserRole.club);

    expect(find.textContaining('· Smash'), findsOneWidget);

    await tester.tap(find.text('Drop (9)'));
    await tester.pumpAndSettle();
    final row = find.text('Fast Drop');
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();
    // The video card may have been scrolled away (and recycled); go back up.
    await tester.scrollUntilVisible(
      find.textContaining('Impact #'),
      -300,
      scrollable: find.byType(Scrollable).first,
    );

    expect(find.textContaining('· Drop'), findsOneWidget);
  });

  testWidgets('History filters and opens a session report', (tester) async {
    await pumpApp(tester, role: UserRole.club);
    await tester.tap(navLabel('History'));
    await tester.pumpAndSettle();

    expect(find.text('Evening Club Sparring'), findsOneWidget);
    await tester.tap(find.widgetWithText(Pill, 'Live'));
    await tester.pumpAndSettle();
    expect(find.text('Evening Club Sparring'), findsNothing);
    expect(find.text('Singles Footwork & Clears'), findsOneWidget);

    await tester.tap(find.text('Singles Footwork & Clears'));
    await tester.pumpAndSettle();
    expect(find.text('Session Report'), findsOneWidget);
    expect(find.byTooltip('Back'), findsOneWidget);
  });

  testWidgets('switching to mph in Settings updates speeds', (tester) async {
    await pumpApp(tester, role: UserRole.club);
    await tester.tap(find.byTooltip('Settings').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('mph'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.text(_maxSwing(SpeedUnit.mph)), findsOneWidget);
    expect(find.text(_maxSwing(SpeedUnit.kmh)), findsNothing);
  });

  testWidgets('Upload blocks long videos and analyzes a clip', (tester) async {
    await pumpApp(tester, role: UserRole.club);
    await tester.tap(navLabel('Upload'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Choose video'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('club_game1_21pts_120fps.mp4'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Clips can be up to 3:00'), findsOneWidget);

    await tester.tap(find.text('Choose another video'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('evening_sparring_120fps.mp4'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Analyze Clip'));
    await tester.pumpAndSettle();

    expect(find.text('Analyzing Clip'), findsOneWidget);
    await tester.tap(find.text('Preview Partial Report'));
    await tester.pumpAndSettle();
    expect(find.text('Session Report'), findsOneWidget);
  });

  testWidgets('Upload rejects an impossible final score', (tester) async {
    await pumpApp(tester, role: UserRole.club);
    await tester.tap(navLabel('Upload'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Choose video'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('evening_sparring_120fps.mp4'));
    await tester.pumpAndSettle();
    final scoreBoxes = find.descendant(
      of: find.byType(ScoreInput),
      matching: find.byType(TextField),
    );
    await tester.enterText(scoreBoxes.at(0), '21');
    await tester.enterText(scoreBoxes.at(1), '20');
    await tester.tap(find.textContaining('Analyze Clip'));
    await tester.pumpAndSettle();

    expect(find.textContaining('must win by 2'), findsOneWidget);
    expect(find.text('Analyzing Clip'), findsNothing);
  });

  testWidgets('Live demo records and saves a session', (tester) async {
    await pumpApp(tester, role: UserRole.club);
    await tester.tap(navLabel('Live'));
    await tester.pumpAndSettle();

    expect(find.text('LIVE · DEMO'), findsOneWidget);
    expect(find.text('Framing Optimal'), findsOneWidget);

    await tester.tap(find.text('Start Recording'));
    await tester.pump(const Duration(seconds: 3));
    await tester.tap(find.textContaining('Stop & Save'));
    await tester.pumpAndSettle();

    expect(find.text('Save Recorded Session'), findsOneWidget);
    await tester.tap(find.text('Save & View Report'));
    await tester.pumpAndSettle();

    expect(find.text('Session Report'), findsOneWidget);
    expect(find.textContaining('Live Session'), findsWidgets);
  });

  testWidgets('Improve filters drills by category', (tester) async {
    await pumpApp(tester, role: UserRole.club);
    await tester.tap(navLabel('Improve'));
    await tester.pumpAndSettle();

    expect(find.text('Shadow Overhead Pronation'), findsOneWidget);
    await tester.tap(find.text('Strength'));
    await tester.pumpAndSettle();
    expect(find.text('Rotational Med-Ball Throw'), findsOneWidget);
    expect(find.text('Shadow Overhead Pronation'), findsNothing);
  });
}

/// The report's "Max swing" tile text for the latest fixture session.
String _maxSwing(SpeedUnit unit) =>
    unit.format(FixtureSessions.eveningClubSparring.maxSwingKmh ?? 0);
