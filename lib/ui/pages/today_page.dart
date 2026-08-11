import 'dart:io';

import 'package:flutter/material.dart';

import '../../app_controller.dart';
import '../../core/services/platform_services.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/earnings_engine.dart';
import '../../domain/income_equivalence.dart';
import '../widgets/glass.dart';

class TodayPage extends StatelessWidget {
  const TodayPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    return ValueListenableBuilder<DateTime>(
      valueListenable: controller.clock,
      builder: (context, _, _) {
        final snapshot = controller.currentSnapshot!;
        return SafeArea(
          bottom: false,
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 118),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 860),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Header(
                      snapshot: snapshot,
                      onCompactWindow: Platform.isWindows
                          ? controller.enterCompactWindow
                          : null,
                    ),
                    const SizedBox(height: 24),
                    _IncomeHero(snapshot: snapshot),
                    const SizedBox(height: 16),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final wide = constraints.maxWidth >= 620;
                        final tiles = [
                          MetricTile(
                            label: '本月已赚（按计划）',
                            value: formatMoney(snapshot.monthEarnedCents),
                            icon: Icons.account_balance_wallet_outlined,
                          ),
                          MetricTile(
                            label: '剩余工作日',
                            value: '${snapshot.remainingWorkDays} 天',
                            icon: Icons.work_outline_rounded,
                          ),
                          MetricTile(
                            label: '剩余休息日',
                            value: '${snapshot.remainingRestDays} 天',
                            icon: Icons.weekend_outlined,
                          ),
                        ];
                        if (!wide) {
                          return Column(
                            children: [
                              for (final tile in tiles) ...[
                                tile,
                                if (tile != tiles.last)
                                  const SizedBox(height: 12),
                              ],
                            ],
                          );
                        }
                        return Row(
                          children: [
                            for (var i = 0; i < tiles.length; i++) ...[
                              Expanded(child: tiles[i]),
                              if (i < tiles.length - 1)
                                const SizedBox(width: 12),
                            ],
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.snapshot, this.onCompactWindow});
  final DayEarningsSnapshot snapshot;
  final VoidCallback? onCompactWindow;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              chineseDate(snapshot.now),
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              '今天，也在稳稳变富',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
      if (onCompactWindow != null) ...[
        IconButton.filledTonal(
          tooltip: '切换到桌面小窗',
          onPressed: onCompactWindow,
          icon: const Icon(Icons.picture_in_picture_alt_rounded),
        ),
        const SizedBox(width: 10),
      ],
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: AppColors.mint.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.mint.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: const BoxDecoration(
                color: AppColors.mintStrong,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 7),
            Text(
              workStatusLabel(snapshot.status),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    ],
  );
}

class _IncomeHero extends StatelessWidget {
  const _IncomeHero({required this.snapshot});
  final DayEarningsSnapshot snapshot;

  @override
  Widget build(BuildContext context) => GlassSurface(
    radius: 32,
    padding: const EdgeInsets.fromLTRB(26, 26, 26, 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          snapshot.isWorkDay ? '你今天已经赚了' : '今天休息，不赚钱也快乐',
          style: TextStyle(
            fontSize: 15,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 14,
          runSpacing: 10,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                formatMoney(snapshot.todayEarnedCents),
                style: TextStyle(
                  fontSize: 64,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -3,
                  color: Theme.of(context).colorScheme.primary,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
            _EquivalenceChip(
              label: incomeEquivalence(snapshot.todayEarnedCents),
            ),
          ],
        ),
        const SizedBox(height: 26),
        Row(
          children: [
            Text('今日进度', style: Theme.of(context).textTheme.labelLarge),
            const Spacer(),
            Text(
              '${(snapshot.progress * 100).toStringAsFixed(0)}%',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: snapshot.progress,
            minHeight: 10,
            backgroundColor: Theme.of(
              context,
            ).colorScheme.onSurface.withValues(alpha: 0.08),
            valueColor: const AlwaysStoppedAnimation(AppColors.mintStrong),
          ),
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(
              context,
            ).colorScheme.surface.withValues(alpha: 0.32),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              const Icon(Icons.schedule_rounded, color: AppColors.sky),
              const SizedBox(width: 11),
              Text(
                snapshot.secondsUntilWorkEnd > 0 ? '距离下班' : '今天赚够啦',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const Spacer(),
              Text(
                snapshot.secondsUntilWorkEnd > 0
                    ? formatCountdown(snapshot.secondsUntilWorkEnd)
                    : '--:--:--',
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _EquivalenceChip extends StatelessWidget {
  const _EquivalenceChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(
        color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.18),
      ),
    ),
    child: Text(
      label,
      style: TextStyle(
        color: Theme.of(context).colorScheme.primary,
        fontSize: 13,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}
