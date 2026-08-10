import 'package:flutter_test/flutter_test.dart';
import 'package:zhuanleme/domain/earnings_engine.dart';
import 'package:zhuanleme/domain/models.dart';

void main() {
  const engine = EarningsEngine();
  final profile = SalaryProfile(
    monthlySalaryCents: 800000,
    workSystem: WorkSystem.doubleRest,
    restWeekdays: const {DateTime.saturday, DateTime.sunday},
    workStart: const ClockTime(9 * 60),
    workEnd: const ClockTime(18 * 60),
    breaks: const [
      WorkBreak(start: ClockTime(12 * 60), end: ClockTime(13 * 60 + 30)),
    ],
    alternatingAnchorMonday: DateTime(2026, 8, 3),
  );

  test('income is zero before work', () {
    final snapshot = engine.snapshot(
      now: DateTime(2026, 8, 10, 8, 30),
      profile: profile,
      overrides: const {},
    );
    expect(snapshot.status, WorkStatus.beforeWork);
    expect(snapshot.todayEarnedCents, 0);
  });

  test('income pauses during lunch', () {
    final atNoon = engine.snapshot(
      now: DateTime(2026, 8, 10, 12),
      profile: profile,
      overrides: const {},
    );
    final duringLunch = engine.snapshot(
      now: DateTime(2026, 8, 10, 13),
      profile: profile,
      overrides: const {},
    );
    expect(duringLunch.status, WorkStatus.breakTime);
    expect(
      duringLunch.todayEarnedCents,
      closeTo(atNoon.todayEarnedCents, 0.001),
    );
  });

  test('income reaches one full daily salary after work', () {
    final snapshot = engine.snapshot(
      now: DateTime(2026, 8, 10, 19),
      profile: profile,
      overrides: const {},
    );
    expect(snapshot.status, WorkStatus.afterWork);
    expect(
      snapshot.todayEarnedCents,
      closeTo(snapshot.dailySalaryCents, 0.001),
    );
  });

  test('manual rest override wins over weekly schedule', () {
    final snapshot = engine.snapshot(
      now: DateTime(2026, 8, 10, 10),
      profile: profile,
      overrides: const {'2026-08-10': false},
    );
    expect(snapshot.status, WorkStatus.restDay);
    expect(snapshot.todayEarnedCents, 0);
  });

  test('alternating weeks switch Saturday between work and rest', () {
    final alternating = profile.copyWith(
      workSystem: WorkSystem.alternatingWeeks,
      anchorWeekIsDoubleRest: true,
    );
    expect(
      engine.isWorkDay(DateTime(2026, 8, 8), alternating, const {}),
      isFalse,
    );
    expect(
      engine.isWorkDay(DateTime(2026, 8, 15), alternating, const {}),
      isTrue,
    );
  });
}
