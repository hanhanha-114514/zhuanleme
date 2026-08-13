import 'package:flutter/material.dart';

import '../../app_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models.dart';
import '../widgets/glass.dart';

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  DateTime? _month;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final profile = controller.profile!;
    final now = controller.clock.value;
    _month ??= DateTime(now.year, now.month);
    final month = _month!;
    final firstDay = DateTime(month.year, month.month);
    final dayCount = DateTime(month.year, month.month + 1, 0).day;
    final leading = firstDay.weekday - 1;
    final rowCount = (leading + dayCount + 6) ~/ 7;
    final workDays = <String, bool>{};
    for (var day = 1; day <= dayCount; day++) {
      final date = DateTime(month.year, month.month, day);
      workDays[dateKey(date)] = controller.engine.isWorkDay(
        date,
        profile,
        controller.overrides,
      );
    }
    final workDayCount = workDays.values.where((value) => value).length;
    final restDayCount = dayCount - workDayCount;
    final overrideCount = controller.overrides.keys.where((key) {
      final date = DateTime.tryParse(key);
      return date != null &&
          date.year == month.year &&
          date.month == month.month;
    }).length;
    final isCurrentMonth = now.year == month.year && now.month == month.month;

    return SafeArea(
      bottom: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWindows =
              Theme.of(context).platform == TargetPlatform.windows;
          final isDesktop =
              isWindows &&
              constraints.maxWidth >= 560 &&
              constraints.maxHeight >= 500;
          final showOverview =
              isDesktop &&
              constraints.maxWidth >= 900 &&
              constraints.maxHeight >= 650;
          final calendar = _CalendarPanel(
            month: month,
            now: now,
            dayCount: dayCount,
            leading: leading,
            rowCount: rowCount,
            workDays: workDays,
            overrides: controller.overrides,
            workDayCount: workDayCount,
            restDayCount: restDayCount,
            fillHeight: isDesktop,
            showLegend: !showOverview,
            onPrevious: () => _changeMonth(-1),
            onNext: () => _changeMonth(1),
            onToday: _showCurrentMonth,
            onDayTap: (date, isWork) => _editDay(context, date, isWork),
          );

          if (!isDesktop) {
            return SingleChildScrollView(
              key: const ValueKey('calendar-mobile-layout'),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: calendar,
                ),
              ),
            );
          }

          final content = showOverview
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: calendar),
                    const SizedBox(width: 16),
                    SizedBox(
                      width: 232,
                      child: _MonthOverview(
                        month: month,
                        now: now,
                        workDayCount: workDayCount,
                        restDayCount: restDayCount,
                        overrideCount: overrideCount,
                        isCurrentMonth: isCurrentMonth,
                        todayIsWork: isCurrentMonth
                            ? workDays[dateKey(now)] ?? false
                            : false,
                        onToday: _showCurrentMonth,
                      ),
                    ),
                  ],
                )
              : calendar;

          return Padding(
            key: const ValueKey('calendar-desktop-layout'),
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 86),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1440),
                child: SizedBox.expand(child: content),
              ),
            ),
          );
        },
      ),
    );
  }

  void _changeMonth(int delta) {
    final month = _month!;
    setState(() => _month = DateTime(month.year, month.month + delta));
  }

  void _showCurrentMonth() {
    final now = AppScope.of(context, listen: false).clock.value;
    setState(() => _month = DateTime(now.year, now.month));
  }

  Future<void> _editDay(
    BuildContext context,
    DateTime date,
    bool current,
  ) async {
    final controller = AppScope.of(context, listen: false);
    final selection = await showModalBottomSheet<bool?>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${date.month}月${date.day}日',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.work_outline_rounded),
                title: const Text('设为工作日'),
                trailing: current ? const Icon(Icons.check_rounded) : null,
                onTap: () => Navigator.pop(context, true),
              ),
              ListTile(
                leading: const Icon(Icons.weekend_outlined),
                title: const Text('设为休息日'),
                trailing: !current ? const Icon(Icons.check_rounded) : null,
                onTap: () => Navigator.pop(context, false),
              ),
              ListTile(
                leading: const Icon(Icons.restart_alt_rounded),
                title: const Text('恢复工作制度安排'),
                onTap: () => Navigator.pop(context, null),
              ),
            ],
          ),
        ),
      ),
    );
    if (!context.mounted) return;
    if (selection == null && !controller.overrides.containsKey(dateKey(date))) {
      return;
    }
    await controller.setDayOverride(date, selection);
  }
}

class _CalendarPanel extends StatelessWidget {
  const _CalendarPanel({
    required this.month,
    required this.now,
    required this.dayCount,
    required this.leading,
    required this.rowCount,
    required this.workDays,
    required this.overrides,
    required this.workDayCount,
    required this.restDayCount,
    required this.fillHeight,
    required this.showLegend,
    required this.onPrevious,
    required this.onNext,
    required this.onToday,
    required this.onDayTap,
  });

  final DateTime month;
  final DateTime now;
  final int dayCount;
  final int leading;
  final int rowCount;
  final Map<String, bool> workDays;
  final Map<String, bool> overrides;
  final int workDayCount;
  final int restDayCount;
  final bool fillHeight;
  final bool showLegend;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onToday;
  final void Function(DateTime date, bool isWork) onDayTap;

  @override
  Widget build(BuildContext context) {
    final grid = _CalendarGrid(
      month: month,
      now: now,
      dayCount: dayCount,
      leading: leading,
      rowCount: rowCount,
      workDays: workDays,
      overrides: overrides,
      onDayTap: onDayTap,
    );
    return GlassSurface(
      key: const ValueKey('calendar-grid-card'),
      radius: 26,
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: fillHeight ? MainAxisSize.max : MainAxisSize.min,
        children: [
          _CalendarHeader(
            month: month,
            workDayCount: workDayCount,
            restDayCount: restDayCount,
            onPrevious: onPrevious,
            onNext: onNext,
            onToday: onToday,
          ),
          const SizedBox(height: 12),
          const _WeekdayHeader(),
          const SizedBox(height: 8),
          if (fillHeight)
            Expanded(child: grid)
          else
            SizedBox(height: rowCount * 54, child: grid),
          if (showLegend) ...[
            const SizedBox(height: 12),
            const _CalendarLegend(),
          ],
        ],
      ),
    );
  }
}

class _CalendarHeader extends StatelessWidget {
  const _CalendarHeader({
    required this.month,
    required this.workDayCount,
    required this.restDayCount,
    required this.onPrevious,
    required this.onNext,
    required this.onToday,
  });

  final DateTime month;
  final int workDayCount;
  final int restDayCount;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onToday;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final narrow = constraints.maxWidth < 440;
      return Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${month.year} 年 ${month.month} 月',
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: narrow ? 19 : 23,
                    height: 1.1,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '$workDayCount 个工作日  ·  $restDayCount 个休息日',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: narrow ? 11 : 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _MonthControls(
            compact: narrow,
            onPrevious: onPrevious,
            onNext: onNext,
            onToday: onToday,
          ),
        ],
      );
    },
  );
}

class _MonthControls extends StatelessWidget {
  const _MonthControls({
    required this.compact,
    required this.onPrevious,
    required this.onNext,
    required this.onToday,
  });

  final bool compact;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onToday;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        height: 40,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _NavigationButton(
              tooltip: '上个月',
              icon: Icons.chevron_left_rounded,
              onPressed: onPrevious,
            ),
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: onToday,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 11),
                child: Row(
                  children: [
                    Icon(
                      Icons.calendar_today_rounded,
                      size: 14,
                      color: scheme.primary,
                    ),
                    if (!compact) ...[
                      const SizedBox(width: 6),
                      const Text(
                        '今天',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            _NavigationButton(
              tooltip: '下个月',
              icon: Icons.chevron_right_rounded,
              onPressed: onNext,
            ),
          ],
        ),
      ),
    );
  }
}

class _NavigationButton extends StatelessWidget {
  const _NavigationButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onPressed,
    padding: EdgeInsets.zero,
    constraints: const BoxConstraints.tightFor(width: 36, height: 36),
    iconSize: 21,
    icon: Icon(icon),
  );
}

class _WeekdayHeader extends StatelessWidget {
  const _WeekdayHeader();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 24,
      child: Row(
        children: ['一', '二', '三', '四', '五', '六', '日']
            .asMap()
            .entries
            .map(
              (entry) => Expanded(
                child: Text(
                  entry.value,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: entry.key >= 5
                        ? AppColors.sky
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _CalendarGrid extends StatelessWidget {
  const _CalendarGrid({
    required this.month,
    required this.now,
    required this.dayCount,
    required this.leading,
    required this.rowCount,
    required this.workDays,
    required this.overrides,
    required this.onDayTap,
  });

  final DateTime month;
  final DateTime now;
  final int dayCount;
  final int leading;
  final int rowCount;
  final Map<String, bool> workDays;
  final Map<String, bool> overrides;
  final void Function(DateTime date, bool isWork) onDayTap;

  @override
  Widget build(BuildContext context) => Column(
    key: const ValueKey('calendar-grid'),
    children: List.generate(rowCount, (row) {
      return Expanded(
        child: Padding(
          padding: EdgeInsets.only(top: row == 0 ? 0 : 6),
          child: Row(
            children: List.generate(7, (column) {
              final index = row * 7 + column;
              final number = index - leading + 1;
              final day = DateTime(month.year, month.month, number);
              final inCurrentMonth = number >= 1 && number <= dayCount;
              final content = !inCurrentMonth
                  ? _OutsideMonthDay(date: day)
                  : _CalendarDay(
                      key: ValueKey('calendar-day-${dateKey(day)}'),
                      date: day,
                      isWork: workDays[dateKey(day)]!,
                      overridden: overrides.containsKey(dateKey(day)),
                      today: dateKey(day) == dateKey(now),
                      onTap: () => onDayTap(day, workDays[dateKey(day)]!),
                    );
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(left: column == 0 ? 0 : 6),
                  child: content,
                ),
              );
            }),
          ),
        ),
      );
    }),
  );
}

class _OutsideMonthDay extends StatelessWidget {
  const _OutsideMonthDay({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: dark ? 0.015 : 0.12),
          borderRadius: BorderRadius.circular(14),
        ),
        padding: const EdgeInsets.all(8),
        alignment: Alignment.topLeft,
        child: Text(
          '${date.day}',
          style: TextStyle(
            color: scheme.onSurfaceVariant.withValues(alpha: 0.35),
            fontSize: 14,
            height: 1,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _CalendarDay extends StatelessWidget {
  const _CalendarDay({
    super.key,
    required this.date,
    required this.isWork,
    required this.overridden,
    required this.today,
    required this.onTap,
  });

  final DateTime date;
  final bool isWork;
  final bool overridden;
  final bool today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final statusColor = isWork ? scheme.primary : AppColors.sky;
    final description =
        '${date.month}月${date.day}日，${today ? '今天，' : ''}'
        '${isWork ? '工作日' : '休息日'}${overridden ? '，已手动调整' : ''}';
    return LayoutBuilder(
      builder: (context, constraints) {
        final roomy = constraints.maxWidth >= 58 && constraints.maxHeight >= 48;
        final radius = BorderRadius.circular(roomy ? 14 : 11);
        final neutralFill = Colors.white.withValues(alpha: dark ? 0.035 : 0.28);
        return Semantics(
          key: ValueKey('calendar-day-semantics-${dateKey(date)}'),
          button: true,
          excludeSemantics: true,
          label: description,
          child: Tooltip(
            message: description,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: radius,
                onTap: onTap,
                overlayColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.pressed)) {
                    return scheme.primary.withValues(alpha: 0.16);
                  }
                  if (states.contains(WidgetState.hovered) ||
                      states.contains(WidgetState.focused)) {
                    return scheme.primary.withValues(alpha: 0.1);
                  }
                  return null;
                }),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  decoration: BoxDecoration(
                    color: today
                        ? scheme.primary.withValues(alpha: dark ? 0.1 : 0.055)
                        : neutralFill,
                    borderRadius: radius,
                    border: Border.all(
                      color: today
                          ? scheme.primary.withValues(alpha: 0.34)
                          : Colors.white.withValues(alpha: dark ? 0.045 : 0.34),
                    ),
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(roomy ? 8 : 5),
                    child: Stack(
                      children: [
                        Align(
                          alignment: Alignment.topLeft,
                          child: Container(
                            key: today
                                ? ValueKey('calendar-today-${dateKey(date)}')
                                : null,
                            width: today ? (roomy ? 30 : 24) : null,
                            height: today ? (roomy ? 30 : 24) : null,
                            alignment: Alignment.center,
                            decoration: today
                                ? BoxDecoration(
                                    color: scheme.primary,
                                    shape: BoxShape.circle,
                                  )
                                : null,
                            child: Text(
                              '${date.day}',
                              style: TextStyle(
                                fontSize: roomy ? 16 : 13,
                                height: 1,
                                fontWeight: today
                                    ? FontWeight.w900
                                    : FontWeight.w700,
                                color: today ? scheme.onPrimary : null,
                              ),
                            ),
                          ),
                        ),
                        Align(
                          alignment: Alignment.bottomLeft,
                          child: roomy
                              ? Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 6,
                                      height: 6,
                                      decoration: BoxDecoration(
                                        color: statusColor,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      isWork ? '工作' : '休息',
                                      style: TextStyle(
                                        fontSize: 10,
                                        height: 1,
                                        fontWeight: FontWeight.w800,
                                        color: statusColor,
                                      ),
                                    ),
                                  ],
                                )
                              : Text(
                                  isWork ? '班' : '休',
                                  style: TextStyle(
                                    fontSize: 9,
                                    height: 1,
                                    fontWeight: FontWeight.w800,
                                    color: statusColor,
                                  ),
                                ),
                        ),
                        if (overridden)
                          Align(
                            alignment: Alignment.bottomRight,
                            child: Container(
                              key: ValueKey(
                                'calendar-adjusted-${dateKey(date)}',
                              ),
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: Colors.orange,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: dark ? AppColors.night : Colors.white,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MonthOverview extends StatelessWidget {
  const _MonthOverview({
    required this.month,
    required this.now,
    required this.workDayCount,
    required this.restDayCount,
    required this.overrideCount,
    required this.isCurrentMonth,
    required this.todayIsWork,
    required this.onToday,
  });

  final DateTime month;
  final DateTime now;
  final int workDayCount;
  final int restDayCount;
  final int overrideCount;
  final bool isCurrentMonth;
  final bool todayIsWork;
  final VoidCallback onToday;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GlassSurface(
      key: const ValueKey('calendar-side-card'),
      radius: 26,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '本月安排',
            style: TextStyle(
              color: scheme.onSurfaceVariant,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '${month.month}',
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1,
                  ),
                ),
                const TextSpan(
                  text: ' 月',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                TextSpan(
                  text: '  ${month.year}',
                  style: TextStyle(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _MonthMetric(
                  value: '$workDayCount',
                  label: '工作日',
                  color: scheme.primary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MonthMetric(
                  value: '$restDayCount',
                  label: '休息日',
                  color: AppColors.sky,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.orange.withValues(alpha: 0.2)),
            ),
            child: Row(
              children: [
                const Icon(Icons.tune_rounded, size: 16, color: Colors.orange),
                const SizedBox(width: 8),
                Text(
                  '$overrideCount 天手动调整',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Divider(color: scheme.outlineVariant.withValues(alpha: 0.5)),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    isCurrentMonth ? '${now.day}' : '${month.month}',
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isCurrentMonth ? '今天' : '正在查看',
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isCurrentMonth
                            ? (todayIsWork ? '工作日' : '休息日')
                            : '${month.year} 年 ${month.month} 月',
                        maxLines: 1,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!isCurrentMonth)
                  IconButton(
                    tooltip: '回到今天',
                    onPressed: onToday,
                    icon: const Icon(Icons.today_rounded, size: 19),
                  ),
              ],
            ),
          ),
          Expanded(
            child: _MonthBalance(
              workDayCount: workDayCount,
              restDayCount: restDayCount,
            ),
          ),
          const _CalendarLegend(alignment: WrapAlignment.start),
          const SizedBox(height: 12),
          Text(
            '点击任意日期即可临时切换工作或休息安排。',
            style: TextStyle(
              color: scheme.onSurfaceVariant,
              fontSize: 10,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthBalance extends StatelessWidget {
  const _MonthBalance({required this.workDayCount, required this.restDayCount});

  final int workDayCount;
  final int restDayCount;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final total = workDayCount + restDayCount;
    final ratio = total == 0 ? 0.0 : workDayCount / total;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 116,
            height: 116,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: ratio,
                    strokeWidth: 9,
                    strokeCap: StrokeCap.round,
                    color: scheme.primary,
                    backgroundColor: AppColors.sky.withValues(alpha: 0.2),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${(ratio * 100).round()}%',
                      style: const TextStyle(
                        fontSize: 23,
                        height: 1,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '工作日占比',
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '工作 $workDayCount  ·  休息 $restDayCount',
            style: TextStyle(
              color: scheme.onSurfaceVariant,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthMetric extends StatelessWidget {
  const _MonthMetric({
    required this.value,
    required this.label,
    required this.color,
  });

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.09),
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: color.withValues(alpha: 0.18)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

class _CalendarLegend extends StatelessWidget {
  const _CalendarLegend({this.alignment = WrapAlignment.center});

  final WrapAlignment alignment;

  @override
  Widget build(BuildContext context) => Wrap(
    key: const ValueKey('calendar-legend'),
    alignment: alignment,
    spacing: 14,
    runSpacing: 7,
    children: [
      _Legend(color: Theme.of(context).colorScheme.primary, label: '工作'),
      const _Legend(color: AppColors.sky, label: '休息'),
      const _Legend(color: Colors.orange, label: '已调整'),
    ],
  );
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 5),
      Text(
        label,
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    ],
  );
}
