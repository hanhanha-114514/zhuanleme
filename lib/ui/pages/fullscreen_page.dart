import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app_controller.dart';
import '../../core/services/platform_services.dart';
import '../../core/theme/app_theme.dart';
import '../widgets/glass.dart';

class FullscreenPage extends StatefulWidget {
  const FullscreenPage({super.key});

  @override
  State<FullscreenPage> createState() => _FullscreenPageState();
}

class _FullscreenPageState extends State<FullscreenPage> {
  AppController? _controller;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller ??= AppScope.of(context, listen: false)
      ..platformServices.setWindowFullScreen(true);
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _controller?.platformServices.setWindowFullScreen(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    void exitFullscreen() => Navigator.maybePop(context);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): exitFullscreen,
        const SingleActivator(LogicalKeyboardKey.f11): exitFullscreen,
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: AppBackdrop(
            immersive: true,
            child: ValueListenableBuilder<DateTime>(
              valueListenable: controller.clock,
              builder: (context, _, _) {
                final snapshot = controller.currentSnapshot!;
                return Stack(
                  children: [
                    Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 700),
                          child: GlassSurface(
                            radius: 36,
                            opacity: 0.12,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 32,
                              vertical: 38,
                            ),
                            child: Column(
                              children: [
                                Text(
                                  chineseDate(snapshot.now),
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                Text(
                                  workStatusLabel(snapshot.status),
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    formatMoney(snapshot.todayEarnedCents),
                                    style: const TextStyle(
                                      fontSize: 92,
                                      height: 1,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -4,
                                      color: AppColors.mint,
                                      fontFeatures: [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 28),
                                Text(
                                  snapshot.secondsUntilWorkEnd > 0
                                      ? '距离下班  ${formatCountdown(snapshot.secondsUntilWorkEnd)}'
                                      : '今天赚够啦',
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: MediaQuery.paddingOf(context).top + 12,
                      right: 16,
                      child: IconButton.filledTonal(
                        tooltip: '退出全屏',
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close_fullscreen_rounded),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
