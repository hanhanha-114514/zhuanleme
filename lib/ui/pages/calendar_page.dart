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
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final profile = controller.profile!;
    final first = DateTime(_month.year, _month.month);
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    final leading = first.weekday - 1;
    return SafeArea(
      bottom: false,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 118),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  '工作日历',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 6),
                Text(
                  '点按日期，临时调整工作或休息',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 22),
                GlassSurface(
                  radius: 30,
                  child: Column(
                    children: [
                      Row(
                        children: [
                          IconButton(
                            tooltip: '上个月',
                            onPressed: () => setState(
                              () => _month = DateTime(
                                _month.year,
                                _month.month - 1,
                              ),
                            ),
                            icon: const Icon(Icons.chevron_left_rounded),
                          ),
                          Expanded(
                            child: Text(
                              '${_month.year} 年 ${_month.month} 月',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: '下个月',
                            onPressed: () => setState(
                              () => _month = DateTime(
                                _month.year,
                                _month.month + 1,
                              ),
                            ),
                            icon: const Icon(Icons.chevron_right_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: ['一', '二', '三', '四', '五', '六', '日']
                            .map(
                              (day) => Expanded(
                                child: Text(
                                  day,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 8),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: ((leading + days + 6) ~/ 7) * 7,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 7,
                              mainAxisSpacing: 6,
                              crossAxisSpacing: 6,
                            ),
                        itemBuilder: (context, index) {
                          final number = index - leading + 1;
                          if (number < 1 || number > days) {
                            return const SizedBox();
                          }
                          final date = DateTime(
                            _month.year,
                            _month.month,
                            number,
                          );
                          final isWork = controller.engine.isWorkDay(
                            date,
                            profile,
                            controller.overrides,
                          );
                          final overridden = controller.overrides.containsKey(
                            dateKey(date),
                          );
                          final today =
                              dateKey(date) == dateKey(DateTime.now());
                          return _CalendarDay(
                            number: number,
                            isWork: isWork,
                            overridden: overridden,
                            today: today,
                            onTap: () => _editDay(context, date, isWork),
                          );
                        },
                      ),
                      const SizedBox(height: 18),
                      const Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 18,
                        runSpacing: 8,
                        children: [
                          _Legend(color: AppColors.mintStrong, label: '工作日'),
                          _Legend(color: AppColors.sky, label: '休息日'),
                          _Legend(color: Colors.orange, label: '手动调整'),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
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

class _CalendarDay extends StatelessWidget {
  const _CalendarDay({
    required this.number,
    required this.isWork,
    required this.overridden,
    required this.today,
    required this.onTap,
  });
  final int number;
  final bool isWork;
  final bool overridden;
  final bool today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isWork ? AppColors.mintStrong : AppColors.sky;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: color.withValues(alpha: today ? 0.22 : 0.09),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: overridden
                ? Colors.orange
                : color.withValues(alpha: today ? 0.7 : 0.16),
            width: overridden || today ? 1.5 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '$number',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 3),
            Text(
              isWork ? '班' : '休',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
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
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(fontSize: 12)),
    ],
  );
}
