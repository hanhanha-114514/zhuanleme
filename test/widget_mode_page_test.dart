import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zhuanleme/app_controller.dart';
import 'package:zhuanleme/core/services/platform_services.dart';
import 'package:zhuanleme/core/theme/app_theme.dart';
import 'package:zhuanleme/data/app_database.dart';
import 'package:zhuanleme/domain/models.dart';
import 'package:zhuanleme/ui/pages/widget_mode_page.dart';
import 'package:zhuanleme/ui/widgets/glass.dart';

void main() {
  testWidgets('dragging the compact card starts a native window drag', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(300, 112);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final platformServices = _TestPlatformServices();
    final controller =
        AppController(
            repository: AppRepository(),
            platformServices: platformServices,
          )
          ..profile = SalaryProfile.defaults()
          ..clock.value = DateTime(2026, 8, 10, 15);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildDarkTheme(),
        home: AppScope(controller: controller, child: const WidgetModePage()),
      ),
    );

    expect(find.byType(GlassSurface), findsOneWidget);
    await tester.drag(find.byType(GlassSurface), const Offset(32, 0));
    await tester.pump();

    expect(platformServices.dragCalls, 1);
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(WidgetModePage),
      matchesGoldenFile('goldens/widget_mode_dark.png'),
    );
  });
}

class _TestPlatformServices extends PlatformServices {
  int dragCalls = 0;

  @override
  Future<void> startWindowDrag() async {
    dragCalls++;
  }
}
