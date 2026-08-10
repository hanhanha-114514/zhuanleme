import 'dart:math' as math;

import 'models.dart';

class DayEarningsSnapshot {
  const DayEarningsSnapshot({
    required this.now,
    required this.status,
    required this.isWorkDay,
    required this.workDaysInMonth,
    required this.dailySalaryCents,
    required this.hourlySalaryCents,
    required this.todayEarnedCents,
    required this.monthEarnedCents,
    required this.progress,
    required this.secondsUntilWorkEnd,
    required this.remainingWorkDays,
    required this.remainingRestDays,
  });

  final DateTime now;
  final WorkStatus status;
  final bool isWorkDay;
  final int workDaysInMonth;
  final double dailySalaryCents;
  final double hourlySalaryCents;
  final double todayEarnedCents;
  final double monthEarnedCents;
  final double progress;
  final int secondsUntilWorkEnd;
  final int remainingWorkDays;
  final int remainingRestDays;

  double get secondSalaryCents => hourlySalaryCents / Duration.secondsPerHour;
}

class EarningsEngine {
  const EarningsEngine();

  bool isWorkDay(
    DateTime date,
    SalaryProfile profile,
    Map<String, bool> overrides,
  ) {
    final key = dateKey(date);
    final override = overrides[key];
    if (override != null) return override;

    switch (profile.workSystem) {
      case WorkSystem.singleRest:
      case WorkSystem.doubleRest:
        return !profile.restWeekdays.contains(date.weekday);
      case WorkSystem.alternatingWeeks:
        final day = dateOnly(date);
        final monday = day.subtract(Duration(days: day.weekday - 1));
        final anchor = dateOnly(profile.alternatingAnchorMonday);
        final weekOffset = monday.difference(anchor).inDays ~/ 7;
        final isAnchorParity = weekOffset.abs() % 2 == 0;
        final isDoubleRest = isAnchorParity
            ? profile.anchorWeekIsDoubleRest
            : !profile.anchorWeekIsDoubleRest;
        if (day.weekday == DateTime.sunday) return false;
        if (isDoubleRest && day.weekday == DateTime.saturday) return false;
        return true;
      case WorkSystem.customMonthly:
        final suggested = _suggestedCustomRestDays(
          DateTime(date.year, date.month),
          profile.customMonthlyRestDays,
        );
        return !suggested.contains(dateKey(date));
    }
  }

  DayEarningsSnapshot snapshot({
    required DateTime now,
    required SalaryProfile profile,
    required Map<String, bool> overrides,
  }) {
    final monthStart = DateTime(now.year, now.month);
    final days = _daysInMonth(monthStart);
    final scheduled = days
        .where((day) => isWorkDay(day, profile, overrides))
        .toList(growable: false);
    final workDay = isWorkDay(now, profile, overrides);
    final dailySalary =
        profile.monthlySalaryCents / math.max(1, scheduled.length);
    final effectiveHours = profile.effectiveWorkSeconds / 3600;
    final hourlySalary = dailySalary / effectiveHours;
    final elapsedSeconds = workDay ? _elapsedPaidSeconds(now, profile) : 0;
    final todayEarned =
        dailySalary *
        (elapsedSeconds / math.max(1, profile.effectiveWorkSeconds));

    var monthEarned = 0.0;
    var remainingWorkDays = 0;
    var remainingRestDays = 0;
    final today = dateOnly(now);
    for (final day in days) {
      final work = isWorkDay(day, profile, overrides);
      if (day.isBefore(today) && work) {
        monthEarned += dailySalary;
      } else if (day.isAtSameMomentAs(today) && work) {
        monthEarned += todayEarned;
      } else if (day.isAfter(today)) {
        if (work) {
          remainingWorkDays++;
        } else {
          remainingRestDays++;
        }
      }
    }

    if (monthEarned > profile.monthlySalaryCents) {
      monthEarned = profile.monthlySalaryCents.toDouble();
    }

    final nowSeconds = now.hour * 3600 + now.minute * 60 + now.second;
    final endSeconds = profile.workEnd.minutesSinceMidnight * 60;

    return DayEarningsSnapshot(
      now: now,
      status: _status(now, profile, workDay),
      isWorkDay: workDay,
      workDaysInMonth: scheduled.length,
      dailySalaryCents: dailySalary,
      hourlySalaryCents: hourlySalary,
      todayEarnedCents: todayEarned.clamp(0, dailySalary).toDouble(),
      monthEarnedCents: monthEarned,
      progress: (elapsedSeconds / math.max(1, profile.effectiveWorkSeconds))
          .clamp(0, 1)
          .toDouble(),
      secondsUntilWorkEnd: workDay ? math.max(0, endSeconds - nowSeconds) : 0,
      remainingWorkDays: remainingWorkDays,
      remainingRestDays: remainingRestDays,
    );
  }

  int _elapsedPaidSeconds(DateTime now, SalaryProfile profile) {
    final nowSeconds = now.hour * 3600 + now.minute * 60 + now.second;
    final startSeconds = profile.workStart.minutesSinceMidnight * 60;
    final endSeconds = profile.workEnd.minutesSinceMidnight * 60;
    var elapsed = (nowSeconds - startSeconds).clamp(
      0,
      endSeconds - startSeconds,
    );

    for (final item in profile.breaks) {
      final breakStart = item.start.minutesSinceMidnight * 60;
      final breakEnd = item.end.minutesSinceMidnight * 60;
      final overlapStart = math.max(startSeconds, breakStart);
      final overlapEnd = math.min(math.min(nowSeconds, endSeconds), breakEnd);
      if (overlapEnd > overlapStart) elapsed -= overlapEnd - overlapStart;
    }
    return elapsed.clamp(0, profile.effectiveWorkSeconds);
  }

  WorkStatus _status(DateTime now, SalaryProfile profile, bool workDay) {
    if (!workDay) return WorkStatus.restDay;
    final minute = now.hour * 60 + now.minute;
    if (minute < profile.workStart.minutesSinceMidnight) {
      return WorkStatus.beforeWork;
    }
    if (minute >= profile.workEnd.minutesSinceMidnight) {
      return WorkStatus.afterWork;
    }
    for (final item in profile.breaks) {
      if (minute >= item.start.minutesSinceMidnight &&
          minute < item.end.minutesSinceMidnight) {
        return WorkStatus.breakTime;
      }
    }
    return WorkStatus.working;
  }

  List<DateTime> _daysInMonth(DateTime month) {
    final count = DateTime(month.year, month.month + 1, 0).day;
    return List.generate(
      count,
      (index) => DateTime(month.year, month.month, index + 1),
    );
  }

  Set<String> _suggestedCustomRestDays(DateTime month, int count) {
    final days = _daysInMonth(month);
    final weekends = [
      ...days.where((day) => day.weekday == DateTime.sunday),
      ...days.where((day) => day.weekday == DateTime.saturday),
    ];
    return weekends.take(count.clamp(0, days.length)).map(dateKey).toSet();
  }
}
