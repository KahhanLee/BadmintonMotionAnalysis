import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shuttlesense/app.dart';
import 'package:shuttlesense/core/router/app_router.dart';
import 'package:shuttlesense/core/theme/app_theme.dart';
import 'package:shuttlesense/domain/user_role.dart';

import '../helpers/pump_app.dart';

Finder _navLabel(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

String _visibleTitle(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const ValueKey('tab-title'))).data ?? '';

List<String> _navLabels(WidgetTester tester) => tester
    .widgetList<NavigationDestination>(find.byType(NavigationDestination))
    .map((d) => d.label)
    .toList();

void main() {
  testWidgets('beginner sees Learn tab and starts on it', (tester) async {
    await pumpApp(tester, role: UserRole.beginner);

    expect(_navLabels(tester), [
      'Live',
      'Upload',
      'Report',
      'Learn',
      'History',
    ]);
    expect(_visibleTitle(tester), 'Learn');
  });

  testWidgets('club sees Improve tab and starts on Report', (tester) async {
    await pumpApp(tester, role: UserRole.club);

    expect(_navLabels(tester), [
      'Live',
      'Upload',
      'Report',
      'Improve',
      'History',
    ]);
    expect(_visibleTitle(tester), 'Report');
  });

  testWidgets('coach sees 4 tabs and starts on Roster', (tester) async {
    await pumpApp(tester, role: UserRole.coach);

    expect(_navLabels(tester), ['Roster', 'Live', 'Upload', 'History']);
    expect(_visibleTitle(tester), 'Roster');
  });

  testWidgets('tapping a tab shows that tab', (tester) async {
    await pumpApp(tester, role: UserRole.club);

    await tester.tap(_navLabel('History'));
    await tester.pumpAndSettle();

    expect(_visibleTitle(tester), 'History');
  });

  testWidgets('a path with no matching route lands on the start tab', (
    tester,
  ) async {
    await pumpApp(tester, role: UserRole.club);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(ShuttleSenseApp)),
    );

    container.read(routerProvider).go('/report/does-not-exist');
    await tester.pumpAndSettle();

    expect(find.text('Page Not Found'), findsNothing);
    expect(_visibleTitle(tester), 'Report');
  });

  testWidgets('switching role twice keeps navigation working', (tester) async {
    await pumpApp(tester, role: UserRole.club);

    await tester.tap(find.text('Coach'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Beginner'));
    await tester.pumpAndSettle();
    await tester.tap(_navLabel('History'));
    await tester.pumpAndSettle();

    expect(_navLabels(tester), [
      'Live',
      'Upload',
      'Report',
      'Learn',
      'History',
    ]);
    expect(_visibleTitle(tester), 'History');
    expect(tester.takeException(), isNull);
  });

  testWidgets('theme extension getters fail loudly when missing', (
    tester,
  ) async {
    Object? error;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            try {
              context.extraColors;
            } on StateError catch (e) {
              error = e;
            }
            return const SizedBox();
          },
        ),
      ),
    );

    expect(error, isA<StateError>());
  });

  testWidgets('switching role rebuilds the tab bar', (tester) async {
    await pumpApp(tester, role: UserRole.club);

    await tester.tap(find.text('Coach'));
    await tester.pumpAndSettle();

    expect(_navLabels(tester), ['Roster', 'Live', 'Upload', 'History']);
    expect(_visibleTitle(tester), 'Roster');
    expect(tester.takeException(), isNull);
  });
}
