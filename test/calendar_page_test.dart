import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zhuanleme/app_controller.dart';
import 'package:zhuanleme/core/services/platform_services.dart';
import 'package:zhuanleme/core/theme/app_theme.dart';
import 'package:zhuanleme/data/app_database.dart';
import 'package:zhuanleme/domain/models.dart';
import 'package:zhuanleme/ui/pages/calendar_page.dart';
import 'package:zhuanleme/ui/widgets/glass.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Windows calendar shows a six-row month without page scrolling', (
    tester,
  ) async {
    await _setSurfaceSize(tester, const Size(600, 520));
    final controller = _controllerAt(DateTime(2026, 8, 13, 10));
    addTearDown(controller.dispose);

    await tester.pumpWidget(_calendarApp(controller));
    await tester.pumpAndSettle();

    expect(find.byType(SingleChildScrollView), findsNothing);
    expect(
      find.byKey(const ValueKey('calendar-desktop-layout')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('calendar-day-2026-08-31')), findsOne);
    expect(find.text('已调整'), findsOne);
    expect(tester.takeException(), isNull);
    expect(
      tester
          .getBottomRight(find.byKey(const ValueKey('calendar-day-2026-08-31')))
          .dy,
      lessThan(426),
    );
  });

  testWidgets('wide Windows calendar fills the page with balanced columns', (
    tester,
  ) async {
    await _setSurfaceSize(tester, const Size(1120, 760));
    final controller = _controllerAt(DateTime(2026, 8, 13, 10));
    addTearDown(controller.dispose);

    await tester.pumpWidget(_calendarApp(controller));
    await tester.pumpAndSettle();

    final grid = tester.getRect(
      find.byKey(const ValueKey('calendar-grid-card')),
    );
    final side = tester.getRect(
      find.byKey(const ValueKey('calendar-side-card')),
    );
    expect(grid.width, greaterThan(700));
    expect(grid.height, greaterThan(620));
    expect(grid.width, greaterThan(side.width * 2.8));
    expect(side.left - grid.right, inInclusiveRange(12, 20));
    expect((grid.bottom - side.bottom).abs(), lessThanOrEqualTo(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('today remains explicit when it also has a manual override', (
    tester,
  ) async {
    await _setSurfaceSize(tester, const Size(320, 640));
    final controller = _controllerAt(DateTime(2026, 8, 13, 10));
    controller.overrides[dateKey(DateTime(2026, 8, 13))] = false;
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _calendarApp(controller, platform: TargetPlatform.android),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SingleChildScrollView), findsOne);
    expect(
      find.byKey(const ValueKey('calendar-mobile-layout')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('calendar-today-2026-08-13')), findsOne);
    expect(
      find.byKey(const ValueKey('calendar-adjusted-2026-08-13')),
      findsOne,
    );
    expect(
      tester
          .getSemantics(
            find.byKey(const ValueKey('calendar-day-semantics-2026-08-13')),
          )
          .label,
      contains('今天，休息日，已手动调整'),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Android tablet keeps the touch-first mobile calendar', (
    tester,
  ) async {
    await _setSurfaceSize(tester, const Size(800, 1280));
    final controller = _controllerAt(DateTime(2026, 8, 13, 10));
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _calendarApp(controller, platform: TargetPlatform.android),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('calendar-mobile-layout')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('calendar-side-card')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('desktop calendar visual baseline', (tester) async {
    await _setSurfaceSize(tester, const Size(1120, 760));
    final controller = _controllerAt(DateTime(2026, 8, 13, 10));
    addTearDown(controller.dispose);

    await tester.pumpWidget(_calendarApp(controller));
    await tester.pumpAndSettle();

    await expectLater(
      find.byKey(const ValueKey('calendar-preview')),
      matchesGoldenFile('goldens/calendar_desktop_light.png'),
    );
  });

  testWidgets('desktop calendar dark visual baseline', (tester) async {
    await _setSurfaceSize(tester, const Size(1120, 760));
    final controller = _controllerAt(DateTime(2026, 8, 13, 10));
    addTearDown(controller.dispose);

    await tester.pumpWidget(_calendarApp(controller, dark: true));
    await tester.pumpAndSettle();

    await expectLater(
      find.byKey(const ValueKey('calendar-preview')),
      matchesGoldenFile('goldens/calendar_desktop_dark.png'),
    );
  });
}

AppController _controllerAt(DateTime now) {
  final controller = AppController(
    repository: AppRepository(),
    platformServices: PlatformServices(),
  );
  controller.profile = SalaryProfile.defaults();
  controller.clock.value = now;
  return controller;
}

Widget _calendarApp(
  AppController controller, {
  TargetPlatform platform = TargetPlatform.windows,
  bool dark = false,
}) => AppScope(
  controller: controller,
  child: MaterialApp(
    theme: (dark ? buildDarkTheme() : buildLightTheme()).copyWith(
      platform: platform,
    ),
    home: const Scaffold(
      body: RepaintBoundary(
        key: ValueKey('calendar-preview'),
        child: AppBackdrop(child: CalendarPage()),
      ),
    ),
  ),
);

Future<void> _setSurfaceSize(WidgetTester tester, Size size) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}
