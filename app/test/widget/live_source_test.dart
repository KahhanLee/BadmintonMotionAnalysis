import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shuttlesense/domain/user_role.dart';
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
}
