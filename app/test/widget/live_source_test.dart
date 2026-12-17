import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shuttlesense/domain/player_follower.dart';
import 'package:shuttlesense/domain/player_profile.dart';
import 'package:shuttlesense/domain/user_role.dart';
import 'package:shuttlesense/features/live/skeleton_painter.dart';
import 'package:shuttlesense/services/pose/live_pose_source.dart';

import '../helpers/fake_pose_source.dart';
import '../helpers/pump_app.dart';

void main() {
  const clip = PickedVideo(url: 'blob:clip', name: 'club_match_back.mp4');

  Future<FakePoseSource> openLive(WidgetTester tester) async {
    final source = FakePoseSource(supportsVideoFile: true, aspectRatio: 16 / 9);
    await pumpApp(tester, role: UserRole.club, poseSource: source);
    await tester.tap(navLabel('Live'));
    await tester.pumpAndSettle();
    return source;
  }

  testWidgets('picking a video file plays it and disables flip', (
    tester,
  ) async {
    final source = await openLive(tester);
    expect(find.text('Camera'), findsOneWidget);
    expect(source.lastInput, isA<CameraInput>());

    source.nextPick = clip;
    await tester.tap(find.text('Video file'));
    await tester.pumpAndSettle();

    expect(source.lastInput, const VideoFileInput(clip));
    expect(find.text('club_match_back.mp4'), findsOneWidget);
    final flip = tester.widget<IconButton>(
      find.ancestor(
        of: find.byTooltip('Flip camera'),
        matching: find.byType(IconButton),
      ),
    );
    expect(flip.onPressed, isNull);

    await tester.tap(find.text('Camera'));
    await tester.pumpAndSettle();
    expect(source.lastInput, isA<CameraInput>());
    expect(source.released, [clip]);
  });

  testWidgets('tapping the picture chooses the player to follow', (
    tester,
  ) async {
    final source = await openLive(tester);
    final picture = find.byWidgetPredicate(
      (w) => w is CustomPaint && w.painter is SkeletonPainter,
    );
    final box = tester.getRect(picture);

    await tester.tapAt(box.topLeft + Offset(box.width / 4, box.height / 2));

    expect(source.chosen.single.$1, closeTo(0.25, 0.01));
    expect(source.chosen.single.$2, closeTo(0.5, 0.01));
  });

  testWidgets('Choose player pauses the video until a player is tapped', (
    tester,
  ) async {
    final source = await openLive(tester);
    expect(find.text('Choose player'), findsNothing);
    source.nextPick = clip;
    await tester.tap(find.text('Video file'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Choose player'));
    await tester.tap(find.text('Choose player'));
    await tester.pump();
    expect(source.paused, isTrue);
    expect(find.text('Tap your player'), findsOneWidget);

    final picture = find.byWidgetPredicate(
      (w) => w is CustomPaint && w.painter is SkeletonPainter,
    );
    await tester.ensureVisible(picture);
    await tester.tap(picture);
    await tester.pump();

    expect(source.chosen, hasLength(1));
    expect(source.paused, isFalse);
    expect(find.text('Choose player'), findsOneWidget);
  });

  testWidgets('choosing a player can be cancelled', (tester) async {
    final source = await openLive(tester);
    source.nextPick = clip;
    await tester.tap(find.text('Video file'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Choose player'));
    await tester.tap(find.text('Choose player'));
    await tester.pump();

    await tester.tap(find.text('Cancel'));
    await tester.pump();

    expect(source.paused, isFalse);
    expect(source.chosen, isEmpty);
    expect(find.text('Tap your player'), findsNothing);
  });

  testWidgets('says so when the followed player is lost', (tester) async {
    final source = await openLive(tester);
    source
      ..followState = FollowState.lost
      ..emitEmpty(Duration.zero);
    await tester.pump();
    await tester.pump();

    expect(find.text('Finding your player…'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('cancelling the file dialog stays on the camera', (tester) async {
    final source = await openLive(tester);
    source.nextPick = null;

    await tester.tap(find.text('Video file'));
    await tester.pumpAndSettle();

    expect(source.lastInput, isA<CameraInput>());
    expect(find.text('Change video'), findsNothing);
  });

  testWidgets('the preview is fitted to the video aspect ratio', (
    tester,
  ) async {
    await openLive(tester);
    final ratios = tester
        .widgetList<AspectRatio>(find.byType(AspectRatio))
        .map((w) => w.aspectRatio);
    expect(ratios, contains(16 / 9));
  });

  testWidgets('without video-file support there is no source switch', (
    tester,
  ) async {
    await pumpApp(tester, role: UserRole.club, poseSource: FakePoseSource());
    await tester.tap(navLabel('Live'));
    await tester.pumpAndSettle();
    expect(find.text('Video file'), findsNothing);
  });

  testWidgets('Record is off in video mode and while the camera is down', (
    tester,
  ) async {
    final source = await openLive(tester);
    FilledButton record() => tester.widget<FilledButton>(
      find.ancestor(
        of: find.text('Start Recording'),
        matching: find.byWidgetPredicate((w) => w is FilledButton),
      ),
    );
    expect(record().onPressed, isNotNull);

    source.nextPick = clip;
    await tester.tap(find.text('Video file'));
    await tester.pumpAndSettle();
    expect(record().onPressed, isNull);
  });

  testWidgets('Try again restarts the camera after an error', (tester) async {
    final source = FakePoseSource(failWith: 'Camera permission is off.');
    await pumpApp(tester, role: UserRole.club, poseSource: source);
    await tester.tap(navLabel('Live'));
    await tester.pumpAndSettle();
    expect(find.text('Camera permission is off.'), findsOneWidget);
    expect(find.text('Stopped'), findsOneWidget);

    source.failWith = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(source.running, isTrue);
    expect(find.text('Camera permission is off.'), findsNothing);
    expect(find.text('Ready'), findsOneWidget);
  });

  testWidgets('Live shows the estimated swing speed and no shuttle tile', (
    tester,
  ) async {
    await openLive(tester);
    expect(find.text('Swing speed'), findsOneWidget);
    expect(find.text('Best swing'), findsOneWidget);
    expect(find.textContaining('Shuttle speed'), findsNothing);
    expect(find.textContaining('120+ FPS'), findsNothing);
    expect(find.text('Swing to measure'), findsNothing);
    expect(find.text('Measuring your body…'), findsOneWidget);
  });

  testWidgets('without a height Live asks for it, and saving it measures', (
    tester,
  ) async {
    const noHeight = PlayerProfile(
      id: 'no-height',
      email: 'no.height@example.com',
      displayName: 'No Height',
      role: UserRole.club,
    );
    await pumpApp(tester, account: noHeight, poseSource: FakePoseSource());
    await tester.tap(navLabel('Live'));
    await tester.pumpAndSettle();
    expect(
      find.text('Set your height to estimate swing speed.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Set height'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '172');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Set your height to estimate swing speed.'), findsNothing);
    expect(find.text('Swing speed'), findsOneWidget);
  });
}
