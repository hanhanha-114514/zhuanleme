import 'dart:async';

import 'package:flutter/material.dart';

import '../../domain/earnings_engine.dart';
import '../../domain/models.dart';

enum SalaryPetMood {
  beforeWork,
  working,
  almostDone,
  breakTime,
  afterWork,
  restDay,
}

SalaryPetMood salaryPetMood(DayEarningsSnapshot snapshot) {
  if (snapshot.status == WorkStatus.restDay) return SalaryPetMood.restDay;
  if (snapshot.status == WorkStatus.afterWork) return SalaryPetMood.afterWork;
  if (snapshot.status == WorkStatus.beforeWork) return SalaryPetMood.beforeWork;
  if (snapshot.status == WorkStatus.breakTime) return SalaryPetMood.breakTime;
  if (snapshot.secondsUntilWorkEnd > 0 &&
      snapshot.secondsUntilWorkEnd <= const Duration(minutes: 5).inSeconds) {
    return SalaryPetMood.almostDone;
  }
  return SalaryPetMood.working;
}

String salaryPetLabel(SalaryPetMood mood) => switch (mood) {
  SalaryPetMood.beforeWork => '准备上班',
  SalaryPetMood.working => '认真搬砖',
  SalaryPetMood.almostDone => '快下班啦',
  SalaryPetMood.breakTime => '午休回血',
  SalaryPetMood.afterWork => '下班快乐',
  SalaryPetMood.restDay => '今天休息',
};

/// Plays one row from the user-provided 8x9 Yuexin Miao sprite atlas.
class SalaryPet extends StatefulWidget {
  const SalaryPet({super.key, required this.mood, this.size = 44});

  final SalaryPetMood mood;
  final double size;

  @override
  State<SalaryPet> createState() => _SalaryPetState();
}

class _SalaryPetState extends State<SalaryPet> {
  static const _columns = 8;
  static const _rows = 9;
  Timer? _timer;
  int _frame = 0;

  ({int row, int frames, Duration interval}) get _animation =>
      switch (widget.mood) {
        SalaryPetMood.restDay => (
          row: 0,
          frames: 6,
          interval: const Duration(milliseconds: 420),
        ),
        SalaryPetMood.beforeWork => (
          row: 6,
          frames: 6,
          interval: const Duration(milliseconds: 340),
        ),
        SalaryPetMood.working => (
          row: 7,
          frames: 6,
          interval: const Duration(milliseconds: 240),
        ),
        SalaryPetMood.almostDone => (
          row: 3,
          frames: 4,
          interval: const Duration(milliseconds: 210),
        ),
        SalaryPetMood.breakTime => (
          row: 6,
          frames: 6,
          interval: const Duration(milliseconds: 360),
        ),
        SalaryPetMood.afterWork => (
          row: 4,
          frames: 5,
          interval: const Duration(milliseconds: 220),
        ),
      };

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(covariant SalaryPet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mood != widget.mood) {
      _frame = 0;
      _start();
    }
  }

  void _start() {
    _timer?.cancel();
    _timer = Timer.periodic(_animation.interval, (_) {
      if (mounted) setState(() => _frame = (_frame + 1) % _animation.frames);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = widget.size;
    final height = widget.size * 208 / 192;
    return Semantics(
      label: '月薪喵，${salaryPetLabel(widget.mood)}',
      image: true,
      child: SizedBox(
        width: width,
        height: height,
        child: ClipRect(
          child: OverflowBox(
            alignment: Alignment.topLeft,
            minWidth: width * _columns,
            maxWidth: width * _columns,
            minHeight: height * _rows,
            maxHeight: height * _rows,
            child: Transform.translate(
              offset: Offset(-_frame * width, -_animation.row * height),
              child: Image.asset(
                'assets/pet/yuexinmiao.webp',
                width: width * _columns,
                height: height * _rows,
                fit: BoxFit.fill,
                filterQuality: FilterQuality.none,
                gaplessPlayback: true,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
