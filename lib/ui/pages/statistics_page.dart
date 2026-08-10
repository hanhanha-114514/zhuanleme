import 'package:flutter/material.dart';

import '../../app_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/earnings_engine.dart';
import '../../domain/models.dart';
import '../widgets/glass.dart';

enum _StatisticsPeriod { today, week, month }

class StatisticsPage extends StatefulWidget {
  const StatisticsPage({super.key});

  @override
  State<StatisticsPage> createState() => _StatisticsPageState();
}

class _StatisticsPageState extends State<StatisticsPage> {
  _StatisticsPeriod _period = _StatisticsPeriod.month;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    return ValueListenableBuilder<DateTime>(
      valueListenable: controller.clock,
      builder: (context, _, _) {
        final snapshot = controller.currentSnapshot!;
        final profile = controller.profile!;
        final accent = Theme.of(context).colorScheme.primary;
        final headline = switch (_period) {
          _StatisticsPeriod.today => snapshot.todayEarnedCents,
          _StatisticsPeriod.week => _weekIncome(controller, snapshot),
          _StatisticsPeriod.month => snapshot.monthEarnedCents,
        };
        return SafeArea(
          bottom: false,
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 118),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 860),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      '收入统计',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '你的时间，都有清晰回响',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 22),
                    SegmentedButton<_StatisticsPeriod>(
                      segments: const [
                        ButtonSegment(
                          value: _StatisticsPeriod.today,
                          label: Text('今日'),
                        ),
                        ButtonSegment(
                          value: _StatisticsPeriod.week,
                          label: Text('本周'),
                        ),
                        ButtonSegment(
                          value: _StatisticsPeriod.month,
                          label: Text('本月'),
                        ),
                      ],
                      selected: {_period},
                      onSelectionChanged: (value) =>
                          setState(() => _period = value.first),
                      showSelectedIcon: false,
                    ),
                    const SizedBox(height: 16),
                    GlassSurface(
                      radius: 30,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _period == _StatisticsPeriod.month
                                ? '本月已赚'
                                : '累计已赚',
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            formatMoney(headline),
                            style: TextStyle(
                              fontSize: 42,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -1.8,
                              color: accent,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(height: 24),
                          SizedBox(
                            height: 150,
                            child: CustomPaint(
                              painter: _IncomeChartPainter(
                                progress: snapshot.progress,
                                workRatio:
                                    snapshot.workDaysInMonth /
                                    DateTime(
                                      snapshot.now.year,
                                      snapshot.now.month + 1,
                                      0,
                                    ).day,
                                color: accent,
                                gridColor: Theme.of(
                                  context,
                                ).colorScheme.onSurface.withValues(alpha: 0.07),
                              ),
                              size: Size.infinite,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final items = [
                          MetricTile(
                            label: '日薪',
                            value: formatMoney(snapshot.dailySalaryCents),
                            icon: Icons.today_outlined,
                          ),
                          MetricTile(
                            label: '时薪',
                            value: formatMoney(snapshot.hourlySalaryCents),
                            icon: Icons.hourglass_bottom_rounded,
                          ),
                          MetricTile(
                            label: '每日有效工时',
                            value:
                                '${(profile.effectiveWorkSeconds / 3600).toStringAsFixed(1)} 小时',
                            icon: Icons.timelapse_rounded,
                          ),
                          MetricTile(
                            label: '本月工作日',
                            value: '${snapshot.workDaysInMonth} 天',
                            icon: Icons.calendar_view_month_rounded,
                          ),
                        ];
                        final columns = constraints.maxWidth >= 600 ? 2 : 1;
                        return GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: items.length,
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: columns,
                                mainAxisExtent: 78,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                              ),
                          itemBuilder: (_, index) => items[index],
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                    GlassSurface(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.info_outline_rounded,
                            color: AppColors.sky,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              '当前统计按计划工时推算，不包含个税、社保、请假、加班和绩效。',
                              style: TextStyle(
                                height: 1.5,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (controller.history.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      GlassSurface(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '月度历史',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            for (
                              var index = 0;
                              index < controller.history.length;
                              index++
                            ) ...[
                              _HistoryRow(record: controller.history[index]),
                              if (index < controller.history.length - 1)
                                const Divider(height: 1),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  double _weekIncome(AppController controller, DayEarningsSnapshot snapshot) {
    final profile = controller.profile!;
    final now = snapshot.now;
    final monday = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: now.weekday - 1));
    var workDays = 0;
    for (
      var day = monday;
      day.isBefore(DateTime(now.year, now.month, now.day));
      day = day.add(const Duration(days: 1))
    ) {
      if (controller.engine.isWorkDay(day, profile, controller.overrides)) {
        workDays++;
      }
    }
    return workDays * snapshot.dailySalaryCents + snapshot.todayEarnedCents;
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.record});

  final MonthlyEarningRecord record;

  @override
  Widget build(BuildContext context) {
    final parts = record.month.split('-');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.mintStrong.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              '${int.parse(parts[1])}月',
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${parts[0]} 年 · ${record.workDays} 个工作日',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 3),
                Text(
                  '休息 ${record.restDays} 天${record.finalized ? ' · 已归档' : ' · 进行中'}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Text(
            formatMoney(record.earnedCents.toDouble()),
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _IncomeChartPainter extends CustomPainter {
  const _IncomeChartPainter({
    required this.progress,
    required this.workRatio,
    required this.color,
    required this.gridColor,
  });
  final double progress;
  final double workRatio;
  final Color color;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()..color = gridColor;
    for (var i = 1; i <= 3; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final bars = 20;
    final gap = 5.0;
    final width = (size.width - gap * (bars - 1)) / bars;
    final paint = Paint()..color = color;
    for (var i = 0; i < bars; i++) {
      final wave = 0.34 + ((i * 7) % 11) / 18;
      final completed = i / bars <= workRatio;
      final height =
          size.height * (completed ? wave : 0.12) * (0.75 + progress * 0.25);
      paint.color = color.withValues(alpha: completed ? 0.82 : 0.14);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(i * (width + gap), size.height - height, width, height),
        Radius.circular(width / 2),
      );
      canvas.drawRRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _IncomeChartPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.workRatio != workRatio;
}
