import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_controller.dart';
import 'pages/calendar_page.dart';
import 'pages/settings_page.dart';
import 'pages/statistics_page.dart';
import 'pages/today_page.dart';
import 'pages/widget_mode_page.dart';
import 'widgets/glass.dart';

class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  static const _items = [
    GlassNavigationItem(Icons.home_outlined, Icons.home_rounded, '今天'),
    GlassNavigationItem(
      Icons.bar_chart_outlined,
      Icons.bar_chart_rounded,
      '统计',
    ),
    GlassNavigationItem(
      Icons.calendar_month_outlined,
      Icons.calendar_month_rounded,
      '日历',
    ),
    GlassNavigationItem(Icons.tune_outlined, Icons.tune_rounded, '设置'),
  ];

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    if (controller.platformServices.isCompactWindow) {
      return const WidgetModePage();
    }
    const pages = [
      TodayPage(),
      StatisticsPage(),
      CalendarPage(),
      SettingsPage(),
    ];
    final scaffold = Scaffold(
      extendBody: true,
      body: AppBackdrop(
        child: IndexedStack(index: controller.selectedTab, children: pages),
      ),
      bottomNavigationBar: Center(
        heightFactor: 1,
        child: LiquidGlassNavigation(
          items: _items,
          index: controller.selectedTab,
          onChanged: controller.selectTab,
        ),
      ),
    );
    if (!Platform.isWindows) return scaffold;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.digit1, alt: true): () =>
            controller.selectTab(0),
        const SingleActivator(LogicalKeyboardKey.digit2, alt: true): () =>
            controller.selectTab(1),
        const SingleActivator(LogicalKeyboardKey.digit3, alt: true): () =>
            controller.selectTab(2),
        const SingleActivator(LogicalKeyboardKey.digit4, alt: true): () =>
            controller.selectTab(3),
      },
      child: Focus(autofocus: true, child: scaffold),
    );
  }
}
