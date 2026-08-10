import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

import 'app_controller.dart';
import 'core/theme/app_theme.dart';
import 'ui/home_shell.dart';
import 'ui/onboarding_page.dart';

class ZhuanLeMeApp extends StatefulWidget {
  const ZhuanLeMeApp({
    super.key,
    required this.controller,
    required this.initialize,
  });

  final AppController controller;
  final Future<void> Function() initialize;

  @override
  State<ZhuanLeMeApp> createState() => _ZhuanLeMeAppState();
}

class _ZhuanLeMeAppState extends State<ZhuanLeMeApp> {
  bool _starting = false;

  @override
  void initState() {
    super.initState();
    // Let Flutter paint the branded startup screen before any plugin or
    // database work begins. This guarantees a visible first frame on Android.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_initialize());
    });
  }

  Future<void> _initialize() async {
    if (_starting) return;
    _starting = true;
    try {
      await widget.initialize();
    } catch (error, stack) {
      debugPrint('Application initialization failed: $error\n$stack');
      widget.controller.markInitializationFailed(error);
    } finally {
      _starting = false;
    }
  }

  @override
  Widget build(BuildContext context) => AppScope(
    controller: widget.controller,
    child: AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: '赚了么',
        theme: buildLightTheme(),
        darkTheme: buildDarkTheme(),
        themeMode: widget.controller.themeMode,
        // Android's stretch overscroll transforms BackdropFilter layers and
        // can make glass cards appear transparent at the scroll boundary.
        scrollBehavior: const MaterialScrollBehavior().copyWith(
          overscroll: false,
        ),
        home: _home(),
      ),
    ),
  );

  Widget _home() {
    final controller = widget.controller;
    final Widget page;
    if (controller.initializationError != null) {
      page = _StartupFailure(onRetry: _initialize);
    } else if (!controller.initialized) {
      page = const _StartupPage();
    } else {
      page = controller.hasProfile ? const HomeShell() : const OnboardingPage();
    }
    if (Platform.isWindows && !controller.platformServices.isCompactWindow) {
      return _WindowsWindowFrame(child: page);
    }
    return page;
  }
}

class _WindowsWindowFrame extends StatelessWidget {
  const _WindowsWindowFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Theme.of(context).scaffoldBackgroundColor,
    child: Column(
      children: [
        SizedBox(
          height: kWindowCaptionHeight,
          child: WindowCaption(
            brightness: Theme.of(context).brightness,
            backgroundColor: Theme.of(
              context,
            ).colorScheme.surface.withValues(alpha: 0.94),
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.currency_yen_rounded,
                  size: 16,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 6),
                const Text(
                  '赚了么',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
        Expanded(child: child),
      ],
    ),
  );
}

class _StartupPage extends StatelessWidget {
  const _StartupPage();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF071A18), Color(0xFF123E36)],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 74,
              height: 74,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFF31D6A6).withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: const Color(0xFF7AF2CD).withValues(alpha: 0.36),
                ),
              ),
              child: const Text(
                '¥',
                style: TextStyle(
                  color: Color(0xFF7AF2CD),
                  fontSize: 38,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              '赚了么',
              style: TextStyle(
                color: Colors.white,
                fontSize: 27,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 20),
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: Color(0xFF7AF2CD),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _StartupFailure extends StatelessWidget {
  const _StartupFailure({required this.onRetry});

  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 48,
                  color: Theme.of(context).colorScheme.error,
                ),
                const SizedBox(height: 18),
                const Text(
                  '启动没有完成',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 10),
                Text(
                  '本地数据或系统组件初始化失败，请重试。你的工资设置不会因此丢失。',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    height: 1.5,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 22),
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('重新启动'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
