import 'package:flutter/material.dart';

import '../../app_controller.dart';
import '../../core/services/platform_services.dart';
import '../../core/theme/app_theme.dart';
import '../widgets/glass.dart';

/// A deliberately dense desktop companion strip.
///
/// The native Windows window is fixed at 300x112 logical pixels, so the page
/// avoids dashboard-style sections and keeps every essential value in one row.
class WidgetModePage extends StatelessWidget {
  const WidgetModePage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppBackdrop(
        child: ValueListenableBuilder<DateTime>(
          valueListenable: controller.clock,
          builder: (context, _, _) {
            final snapshot = controller.currentSnapshot!;
            return Padding(
              padding: const EdgeInsets.all(5),
              child: MouseRegion(
                cursor: SystemMouseCursors.move,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onPanStart: (_) {
                    controller.platformServices.startWindowDrag();
                  },
                  child: GlassSurface(
                    radius: 16,
                    opacity: 0.13,
                    padding: const EdgeInsets.fromLTRB(10, 6, 5, 7),
                    child: Column(
                      children: [
                        _CompactHeader(
                          status: workStatusLabel(snapshot.status),
                          onRestore: controller.leaveCompactWindow,
                          onClose: controller.platformServices.closeWindow,
                        ),
                        const SizedBox(height: 3),
                        Expanded(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                flex: 11,
                                child: _IncomeMetric(
                                  income: formatMoney(
                                    snapshot.todayEarnedCents,
                                  ),
                                ),
                              ),
                              Container(
                                width: 1,
                                height: 27,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                color: Theme.of(context)
                                    .colorScheme
                                    .outlineVariant
                                    .withValues(alpha: 0.45),
                              ),
                              Expanded(
                                flex: 9,
                                child: _CountdownMetric(
                                  value: formatCountdown(
                                    snapshot.secondsUntilWorkEnd,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        _CompactProgress(progress: snapshot.progress),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CompactProgress extends StatelessWidget {
  const _CompactProgress({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    final value = progress.clamp(0.0, 1.0);
    return Row(
      children: [
        Text(
          '今日进度',
          style: TextStyle(
            fontSize: 8,
            height: 1,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: value,
              minHeight: 3,
              backgroundColor: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: 0.1),
            ),
          ),
        ),
        const SizedBox(width: 6),
        SizedBox(
          width: 26,
          child: Text(
            '${(value * 100).round()}%',
            textAlign: TextAlign.right,
            style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}

class _CompactHeader extends StatelessWidget {
  const _CompactHeader({
    required this.status,
    required this.onRestore,
    required this.onClose,
  });

  final String status;
  final VoidCallback onRestore;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 23,
    child: Row(
      children: [
        Icon(
          Icons.drag_handle_rounded,
          size: 13,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 4),
        const Text(
          '赚了么',
          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
        ),
        const SizedBox(width: 6),
        _StatusPill(label: status),
        const Spacer(),
        _CompactWindowButton(
          tooltip: '恢复完整窗口',
          icon: Icons.open_in_full_rounded,
          onPressed: onRestore,
        ),
        _CompactWindowButton(
          tooltip: '关闭',
          icon: Icons.close_rounded,
          onPressed: onClose,
        ),
      ],
    ),
  );
}

class _IncomeMetric extends StatelessWidget {
  const _IncomeMetric({required this.income});

  final String income;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Text(
        '今日已赚',
        style: TextStyle(
          fontSize: 8.5,
          height: 1,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
      const SizedBox(height: 4),
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          income,
          style: TextStyle(
            fontSize: 22,
            height: 0.9,
            fontWeight: FontWeight.w900,
            color: Theme.of(context).colorScheme.primary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    ],
  );
}

class _CountdownMetric extends StatelessWidget {
  const _CountdownMetric({required this.value});

  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.end,
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          const Icon(Icons.schedule_rounded, size: 9, color: AppColors.sky),
          const SizedBox(width: 3),
          Text(
            '距离下班',
            style: TextStyle(
              fontSize: 8.5,
              height: 1,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      const SizedBox(height: 5),
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerRight,
        child: Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            height: 0.9,
            fontWeight: FontWeight.w800,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ),
    ],
  );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(99),
      border: Border.all(
        color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
      ),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 8,
        height: 1,
        fontWeight: FontWeight.w700,
        color: Theme.of(context).colorScheme.primary,
      ),
    ),
  );
}

class _CompactWindowButton extends StatelessWidget {
  const _CompactWindowButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => MouseRegion(
    cursor: SystemMouseCursors.click,
    child: IconButton(
      tooltip: tooltip,
      padding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints.tightFor(width: 24, height: 23),
      iconSize: 13,
      onPressed: onPressed,
      icon: Icon(icon),
    ),
  );
}
