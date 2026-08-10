import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_controller.dart';
import '../core/theme/app_theme.dart';
import '../domain/models.dart';
import 'widgets/glass.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _salary = TextEditingController(text: '8000');
  WorkSystem _system = WorkSystem.doubleRest;
  ClockTime _start = const ClockTime(9 * 60);
  ClockTime _end = const ClockTime(18 * 60);
  ClockTime _breakStart = const ClockTime(12 * 60);
  ClockTime _breakEnd = const ClockTime(13 * 60 + 30);
  int _customRestDays = 6;
  bool _saving = false;

  @override
  void dispose() {
    _salary.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: AppBackdrop(
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 660),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _BrandHeader(),
                  const SizedBox(height: 28),
                  GlassSurface(
                    radius: 30,
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          '先告诉我你的工作节奏',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '数据只保存在这台设备，可随时修改。',
                          style: TextStyle(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 24),
                        TextField(
                          controller: _salary,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'^\d{0,9}(\.\d{0,2})?'),
                            ),
                          ],
                          decoration: const InputDecoration(
                            labelText: '月薪',
                            prefixText: '¥ ',
                            hintText: '8000',
                          ),
                        ),
                        const SizedBox(height: 18),
                        DropdownButtonFormField<WorkSystem>(
                          initialValue: _system,
                          decoration: const InputDecoration(labelText: '工作制度'),
                          items: WorkSystem.values
                              .map(
                                (value) => DropdownMenuItem(
                                  value: value,
                                  child: Text(_workSystemLabel(value)),
                                ),
                              )
                              .toList(),
                          onChanged: (value) =>
                              setState(() => _system = value!),
                        ),
                        if (_system == WorkSystem.customMonthly) ...[
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              const Text('每月休息'),
                              Expanded(
                                child: Slider(
                                  min: 1,
                                  max: 15,
                                  divisions: 14,
                                  value: _customRestDays.toDouble(),
                                  onChanged: (value) => setState(
                                    () => _customRestDays = value.round(),
                                  ),
                                ),
                              ),
                              Text('$_customRestDays 天'),
                            ],
                          ),
                        ],
                        const SizedBox(height: 18),
                        _TimeRow(
                          label: '工作时间',
                          start: _start,
                          end: _end,
                          onStart: () =>
                              _pickTime(_start, (value) => _start = value),
                          onEnd: () => _pickTime(_end, (value) => _end = value),
                        ),
                        const SizedBox(height: 14),
                        _TimeRow(
                          label: '午休时间',
                          start: _breakStart,
                          end: _breakEnd,
                          onStart: () => _pickTime(
                            _breakStart,
                            (value) => _breakStart = value,
                          ),
                          onEnd: () => _pickTime(
                            _breakEnd,
                            (value) => _breakEnd = value,
                          ),
                        ),
                        const SizedBox(height: 24),
                        FilledButton.icon(
                          onPressed: _saving ? null : _save,
                          icon: _saving
                              ? const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.arrow_forward_rounded),
                          label: const Text('开始计算'),
                        ),
                      ],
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

  Future<void> _pickTime(
    ClockTime current,
    ValueChanged<ClockTime> onChanged,
  ) async {
    final result = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current.hour, minute: current.minute),
    );
    if (result != null) {
      setState(() => onChanged(ClockTime(result.hour * 60 + result.minute)));
    }
  }

  Future<void> _save() async {
    final salary = double.tryParse(_salary.text);
    if (salary == null || salary <= 0) {
      _showMessage('请输入有效月薪');
      return;
    }
    if (_end.minutesSinceMidnight <= _start.minutesSinceMidnight) {
      _showMessage('下班时间必须晚于上班时间');
      return;
    }
    if (_breakEnd.minutesSinceMidnight <= _breakStart.minutesSinceMidnight) {
      _showMessage('午休结束时间必须晚于开始时间');
      return;
    }
    setState(() => _saving = true);
    final defaults = SalaryProfile.defaults();
    final restWeekdays = switch (_system) {
      WorkSystem.singleRest => {DateTime.sunday},
      WorkSystem.doubleRest => {DateTime.saturday, DateTime.sunday},
      WorkSystem.alternatingWeeks => {DateTime.sunday},
      WorkSystem.customMonthly => <int>{},
    };
    final profile = defaults.copyWith(
      monthlySalaryCents: (salary * 100).round(),
      workSystem: _system,
      restWeekdays: restWeekdays,
      workStart: _start,
      workEnd: _end,
      breaks: [WorkBreak(start: _breakStart, end: _breakEnd)],
      customMonthlyRestDays: _customRestDays,
    );
    await AppScope.of(context, listen: false).completeOnboarding(profile);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Container(
        width: 76,
        height: 76,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.mint, AppColors.sky],
          ),
          borderRadius: BorderRadius.circular(25),
          boxShadow: [
            BoxShadow(
              color: AppColors.mint.withValues(alpha: 0.28),
              blurRadius: 30,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: const Icon(
          Icons.trending_up_rounded,
          color: Colors.white,
          size: 38,
        ),
      ),
      const SizedBox(height: 18),
      const Text(
        '赚了么',
        style: TextStyle(
          fontSize: 34,
          fontWeight: FontWeight.w900,
          letterSpacing: -1.2,
        ),
      ),
      const SizedBox(height: 6),
      Text(
        '让每一秒努力，都看得见',
        style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
    ],
  );
}

class _TimeRow extends StatelessWidget {
  const _TimeRow({
    required this.label,
    required this.start,
    required this.end,
    required this.onStart,
    required this.onEnd,
  });
  final String label;
  final ClockTime start;
  final ClockTime end;
  final VoidCallback onStart;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      SizedBox(width: 78, child: Text(label)),
      Expanded(
        child: _TimeButton(value: start.label, onTap: onStart),
      ),
      const Padding(
        padding: EdgeInsets.symmetric(horizontal: 8),
        child: Text('—'),
      ),
      Expanded(
        child: _TimeButton(value: end.label, onTap: onEnd),
      ),
    ],
  );
}

class _TimeButton extends StatelessWidget {
  const _TimeButton({required this.value, required this.onTap});
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onTap,
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(44, 48),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    child: Text(value),
  );
}

String _workSystemLabel(WorkSystem value) => switch (value) {
  WorkSystem.singleRest => '单休',
  WorkSystem.doubleRest => '双休',
  WorkSystem.alternatingWeeks => '大小周',
  WorkSystem.customMonthly => '自定义月休',
};
