import 'dart:convert';

enum WorkSystem { singleRest, doubleRest, alternatingWeeks, customMonthly }

enum WorkStatus { restDay, beforeWork, working, breakTime, afterWork }

enum AppThemePreference { system, light, dark }

enum BackgroundKind { gradient, image, video }

class MonthlyEarningRecord {
  const MonthlyEarningRecord({
    required this.month,
    required this.salaryCents,
    required this.workDays,
    required this.restDays,
    required this.earnedCents,
    required this.finalized,
  });

  final String month;
  final int salaryCents;
  final int workDays;
  final int restDays;
  final int earnedCents;
  final bool finalized;

  factory MonthlyEarningRecord.fromMap(Map<String, Object?> map) =>
      MonthlyEarningRecord(
        month: map['month']! as String,
        salaryCents: map['salary_cents']! as int,
        workDays: map['work_days']! as int,
        restDays: map['rest_days']! as int,
        earnedCents: map['earned_cents']! as int,
        finalized: (map['finalized']! as int) == 1,
      );
}

class ClockTime {
  const ClockTime(this.minutesSinceMidnight)
    : assert(minutesSinceMidnight >= 0 && minutesSinceMidnight < 24 * 60);

  final int minutesSinceMidnight;

  int get hour => minutesSinceMidnight ~/ 60;
  int get minute => minutesSinceMidnight % 60;

  String get label =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  static ClockTime parse(String value) {
    final parts = value.split(':');
    if (parts.length != 2) return const ClockTime(0);
    return ClockTime(int.parse(parts[0]) * 60 + int.parse(parts[1]));
  }
}

class WorkBreak {
  const WorkBreak({required this.start, required this.end});

  final ClockTime start;
  final ClockTime end;

  Map<String, Object> toMap() => {'start': start.label, 'end': end.label};

  factory WorkBreak.fromMap(Map<String, dynamic> map) => WorkBreak(
    start: ClockTime.parse(map['start'] as String),
    end: ClockTime.parse(map['end'] as String),
  );
}

class SalaryProfile {
  const SalaryProfile({
    required this.monthlySalaryCents,
    required this.workSystem,
    required this.restWeekdays,
    required this.workStart,
    required this.workEnd,
    required this.breaks,
    required this.alternatingAnchorMonday,
    this.anchorWeekIsDoubleRest = true,
    this.customMonthlyRestDays = 6,
  });

  factory SalaryProfile.defaults() => SalaryProfile(
    monthlySalaryCents: 800000,
    workSystem: WorkSystem.doubleRest,
    restWeekdays: const {DateTime.saturday, DateTime.sunday},
    workStart: const ClockTime(9 * 60),
    workEnd: const ClockTime(18 * 60),
    breaks: const [
      WorkBreak(start: ClockTime(12 * 60), end: ClockTime(13 * 60 + 30)),
    ],
    alternatingAnchorMonday: _mondayOf(DateTime.now()),
  );

  final int monthlySalaryCents;
  final WorkSystem workSystem;
  final Set<int> restWeekdays;
  final ClockTime workStart;
  final ClockTime workEnd;
  final List<WorkBreak> breaks;
  final DateTime alternatingAnchorMonday;
  final bool anchorWeekIsDoubleRest;
  final int customMonthlyRestDays;

  int get effectiveWorkSeconds {
    final shiftMinutes =
        workEnd.minutesSinceMidnight - workStart.minutesSinceMidnight;
    var breakMinutes = 0;
    for (final item in breaks) {
      final start = item.start.minutesSinceMidnight.clamp(
        workStart.minutesSinceMidnight,
        workEnd.minutesSinceMidnight,
      );
      final end = item.end.minutesSinceMidnight.clamp(
        workStart.minutesSinceMidnight,
        workEnd.minutesSinceMidnight,
      );
      if (end > start) breakMinutes += end - start;
    }
    return (shiftMinutes - breakMinutes).clamp(1, 24 * 60) * 60;
  }

  SalaryProfile copyWith({
    int? monthlySalaryCents,
    WorkSystem? workSystem,
    Set<int>? restWeekdays,
    ClockTime? workStart,
    ClockTime? workEnd,
    List<WorkBreak>? breaks,
    DateTime? alternatingAnchorMonday,
    bool? anchorWeekIsDoubleRest,
    int? customMonthlyRestDays,
  }) => SalaryProfile(
    monthlySalaryCents: monthlySalaryCents ?? this.monthlySalaryCents,
    workSystem: workSystem ?? this.workSystem,
    restWeekdays: restWeekdays ?? this.restWeekdays,
    workStart: workStart ?? this.workStart,
    workEnd: workEnd ?? this.workEnd,
    breaks: breaks ?? this.breaks,
    alternatingAnchorMonday:
        alternatingAnchorMonday ?? this.alternatingAnchorMonday,
    anchorWeekIsDoubleRest:
        anchorWeekIsDoubleRest ?? this.anchorWeekIsDoubleRest,
    customMonthlyRestDays: customMonthlyRestDays ?? this.customMonthlyRestDays,
  );

  Map<String, Object> toMap() => {
    'monthlySalaryCents': monthlySalaryCents,
    'workSystem': workSystem.name,
    'restWeekdays': restWeekdays.toList(),
    'workStart': workStart.label,
    'workEnd': workEnd.label,
    'breaks': breaks.map((item) => item.toMap()).toList(),
    'alternatingAnchorMonday': dateKey(alternatingAnchorMonday),
    'anchorWeekIsDoubleRest': anchorWeekIsDoubleRest,
    'customMonthlyRestDays': customMonthlyRestDays,
  };

  String toJson() => jsonEncode(toMap());

  factory SalaryProfile.fromJson(String source) {
    final map = jsonDecode(source) as Map<String, dynamic>;
    return SalaryProfile(
      monthlySalaryCents: map['monthlySalaryCents'] as int,
      workSystem: WorkSystem.values.byName(map['workSystem'] as String),
      restWeekdays: (map['restWeekdays'] as List).cast<int>().toSet(),
      workStart: ClockTime.parse(map['workStart'] as String),
      workEnd: ClockTime.parse(map['workEnd'] as String),
      breaks: (map['breaks'] as List)
          .cast<Map<String, dynamic>>()
          .map(WorkBreak.fromMap)
          .toList(),
      alternatingAnchorMonday: DateTime.parse(
        map['alternatingAnchorMonday'] as String,
      ),
      anchorWeekIsDoubleRest: map['anchorWeekIsDoubleRest'] as bool? ?? true,
      customMonthlyRestDays: map['customMonthlyRestDays'] as int? ?? 6,
    );
  }
}

class AppPreferences {
  const AppPreferences({
    this.theme = AppThemePreference.system,
    this.notificationsEnabled = false,
    this.backgroundKind = BackgroundKind.gradient,
    this.backgroundPath,
    this.reduceMotion = false,
    this.windowOpacity = 0.94,
  });

  final AppThemePreference theme;
  final bool notificationsEnabled;
  final BackgroundKind backgroundKind;
  final String? backgroundPath;
  final bool reduceMotion;
  final double windowOpacity;

  AppPreferences copyWith({
    AppThemePreference? theme,
    bool? notificationsEnabled,
    BackgroundKind? backgroundKind,
    String? backgroundPath,
    bool clearBackgroundPath = false,
    bool? reduceMotion,
    double? windowOpacity,
  }) => AppPreferences(
    theme: theme ?? this.theme,
    notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
    backgroundKind: backgroundKind ?? this.backgroundKind,
    backgroundPath: clearBackgroundPath
        ? null
        : backgroundPath ?? this.backgroundPath,
    reduceMotion: reduceMotion ?? this.reduceMotion,
    windowOpacity: windowOpacity ?? this.windowOpacity,
  );

  String toJson() => jsonEncode({
    'theme': theme.name,
    'notificationsEnabled': notificationsEnabled,
    'backgroundKind': backgroundKind.name,
    'backgroundPath': backgroundPath,
    'reduceMotion': reduceMotion,
    'windowOpacity': windowOpacity,
  });

  factory AppPreferences.fromJson(String source) {
    final map = jsonDecode(source) as Map<String, dynamic>;
    return AppPreferences(
      theme: AppThemePreference.values.byName(map['theme'] as String),
      notificationsEnabled: map['notificationsEnabled'] as bool? ?? false,
      backgroundKind: BackgroundKind.values.byName(
        map['backgroundKind'] as String? ?? 'gradient',
      ),
      backgroundPath: map['backgroundPath'] as String?,
      reduceMotion: map['reduceMotion'] as bool? ?? false,
      windowOpacity: ((map['windowOpacity'] as num?)?.toDouble() ?? 0.94)
          .clamp(0.82, 1)
          .toDouble(),
    );
  }
}

DateTime dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

DateTime _mondayOf(DateTime value) {
  final day = dateOnly(value);
  return day.subtract(Duration(days: day.weekday - DateTime.monday));
}

String dateKey(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

String monthKey(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}';
