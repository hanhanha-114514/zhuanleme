import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart' as mobile;
import 'package:sqflite_common/sqlite_api.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as desktop;

import '../domain/models.dart';
import '../domain/earnings_engine.dart';

class AppRepository {
  Database? _database;

  Future<Database> get database async => _database ??= await _open();

  Future<Database> _open() async {
    final directory = await getApplicationSupportDirectory();
    final path = p.join(directory.path, 'zhuanleme.sqlite');
    final DatabaseFactory factory;
    if (Platform.isWindows) {
      desktop.sqfliteFfiInit();
      factory = desktop.databaseFactoryFfi;
    } else {
      factory = mobile.databaseFactory;
    }
    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 2,
        onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) => _ensureSchema(db),
        onUpgrade: (db, oldVersion, newVersion) => _ensureSchema(db),
      ),
    );
  }

  Future<void> _ensureSchema(Database db) async {
    await db.execute('''
            CREATE TABLE IF NOT EXISTS app_settings(
              key TEXT PRIMARY KEY,
              value TEXT NOT NULL,
              updated_at TEXT NOT NULL
            )
          ''');
    await db.execute('''
            CREATE TABLE IF NOT EXISTS day_overrides(
              date TEXT PRIMARY KEY,
              is_work_day INTEGER NOT NULL,
              updated_at TEXT NOT NULL
            )
          ''');
    await db.execute('''
            CREATE TABLE IF NOT EXISTS daily_records(
              date TEXT PRIMARY KEY,
              planned_seconds INTEGER NOT NULL,
              earned_cents INTEGER NOT NULL,
              finalized INTEGER NOT NULL DEFAULT 0
            )
          ''');
    await db.execute('''
            CREATE TABLE IF NOT EXISTS monthly_records(
              month TEXT PRIMARY KEY,
              salary_cents INTEGER NOT NULL,
              work_days INTEGER NOT NULL,
              rest_days INTEGER NOT NULL,
              earned_cents INTEGER NOT NULL,
              finalized INTEGER NOT NULL DEFAULT 0
            )
          ''');
    await db.execute('''
            CREATE TABLE IF NOT EXISTS background_assets(
              id TEXT PRIMARY KEY,
              kind TEXT NOT NULL,
              local_path TEXT,
              content_hash TEXT,
              created_at TEXT NOT NULL
            )
          ''');
  }

  Future<SalaryProfile?> loadProfile() async {
    final value = await _readSetting('salary_profile');
    return value == null ? null : SalaryProfile.fromJson(value);
  }

  Future<void> saveProfile(SalaryProfile profile) =>
      _writeSetting('salary_profile', profile.toJson());

  Future<AppPreferences> loadPreferences() async {
    final value = await _readSetting('preferences');
    return value == null
        ? const AppPreferences()
        : AppPreferences.fromJson(value);
  }

  Future<void> savePreferences(AppPreferences preferences) =>
      _writeSetting('preferences', preferences.toJson());

  Future<Map<String, bool>> loadOverrides() async {
    final db = await database;
    final rows = await db.query('day_overrides');
    return {
      for (final row in rows)
        row['date'] as String: (row['is_work_day'] as int) == 1,
    };
  }

  Future<void> saveOverride(DateTime date, bool? isWorkDay) async {
    final db = await database;
    final key = dateKey(date);
    if (isWorkDay == null) {
      await db.delete('day_overrides', where: 'date = ?', whereArgs: [key]);
      return;
    }
    await db.insert('day_overrides', {
      'date': key,
      'is_work_day': isWorkDay ? 1 : 0,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> saveEarningsSnapshot(
    DayEarningsSnapshot snapshot,
    SalaryProfile profile,
  ) async {
    final db = await database;
    final month = monthKey(snapshot.now);
    final daysInMonth = DateTime(
      snapshot.now.year,
      snapshot.now.month + 1,
      0,
    ).day;
    await db.transaction((txn) async {
      await txn.insert('daily_records', {
        'date': dateKey(snapshot.now),
        'planned_seconds': snapshot.isWorkDay
            ? profile.effectiveWorkSeconds
            : 0,
        'earned_cents': snapshot.todayEarnedCents.round(),
        'finalized':
            snapshot.status == WorkStatus.afterWork || !snapshot.isWorkDay
            ? 1
            : 0,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      await txn.insert('monthly_records', {
        'month': month,
        'salary_cents': profile.monthlySalaryCents,
        'work_days': snapshot.workDaysInMonth,
        'rest_days': daysInMonth - snapshot.workDaysInMonth,
        'earned_cents': snapshot.monthEarnedCents.round(),
        'finalized': 0,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      await txn.update(
        'monthly_records',
        {'finalized': 1},
        where: 'month < ?',
        whereArgs: [month],
      );
    });
  }

  Future<List<MonthlyEarningRecord>> loadMonthlyRecords({
    int limit = 24,
  }) async {
    final db = await database;
    final rows = await db.query(
      'monthly_records',
      orderBy: 'month DESC',
      limit: limit,
    );
    return rows.map(MonthlyEarningRecord.fromMap).toList(growable: false);
  }

  Future<String?> _readSetting(String key) async {
    final db = await database;
    final rows = await db.query(
      'app_settings',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  Future<void> _writeSetting(String key, String value) async {
    final db = await database;
    await db.insert('app_settings', {
      'key': key,
      'value': value,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<Map<String, dynamic>> exportData() async {
    final db = await database;
    return db.transaction((txn) async {
      final settings = await txn.query('app_settings');
      // A device-local media path is neither portable nor useful on the other
      // platform. Keep the visual preferences but fall back to the built-in
      // gradient when restoring elsewhere.
      final portableSettings = settings
          .map((row) {
            final copy = Map<String, Object?>.from(row);
            if (copy['key'] == 'preferences') {
              final current = AppPreferences.fromJson(copy['value']! as String);
              copy['value'] = current
                  .copyWith(
                    backgroundKind: BackgroundKind.gradient,
                    clearBackgroundPath: true,
                  )
                  .toJson();
            }
            return copy;
          })
          .toList(growable: false);
      return {
        'format': 'zhuanleme.data',
        'version': 1,
        'exportedAt': DateTime.now().toUtc().toIso8601String(),
        'settings': portableSettings,
        'overrides': await txn.query('day_overrides'),
        'dailyRecords': await txn.query('daily_records'),
        'monthlyRecords': await txn.query('monthly_records'),
      };
    });
  }

  Future<String> exportDataAsJson() async =>
      const JsonEncoder.withIndent('  ').convert(await exportData());

  /// Replaces local data with a validated backup in one atomic transaction.
  /// Any parse, validation, or insert error leaves the existing database
  /// untouched.
  Future<void> importDataFromJson(String source) async {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic> ||
        decoded['format'] != 'zhuanleme.data' ||
        decoded['version'] != 1) {
      throw const FormatException('不支持的赚了么备份格式');
    }

    final settings = _validateSettings(decoded['settings']);
    final overrides = _validateOverrides(decoded['overrides']);
    final dailyRecords = _validateDailyRecords(decoded['dailyRecords']);
    final monthlyRecords = _validateMonthlyRecords(decoded['monthlyRecords']);

    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('background_assets');
      await txn.delete('day_overrides');
      await txn.delete('daily_records');
      await txn.delete('monthly_records');
      await txn.delete('app_settings');

      for (final row in settings) {
        await txn.insert('app_settings', row);
      }
      for (final row in overrides) {
        await txn.insert('day_overrides', row);
      }
      for (final row in dailyRecords) {
        await txn.insert('daily_records', row);
      }
      for (final row in monthlyRecords) {
        await txn.insert('monthly_records', row);
      }
    });
  }

  List<Map<String, Object?>> _validateSettings(Object? value) {
    final rows = _decodeRows(value, '设置');
    final validated = <Map<String, Object?>>[];
    SalaryProfile? importedProfile;
    final seen = <String>{};
    for (final row in rows) {
      final key = _stringValue(row, 'key');
      final settingValue = _stringValue(row, 'value');
      if (!seen.add(key)) throw const FormatException('备份中存在重复设置');
      if (key == 'salary_profile') {
        final profile = SalaryProfile.fromJson(settingValue);
        _validateProfile(profile);
        importedProfile = profile;
      } else if (key == 'preferences') {
        final preferences = AppPreferences.fromJson(settingValue);
        validated.add({
          'key': key,
          'value': preferences
              .copyWith(
                backgroundKind: BackgroundKind.gradient,
                clearBackgroundPath: true,
              )
              .toJson(),
          'updated_at': _timestampValue(row),
        });
        continue;
      } else {
        // Ignore unknown settings from a newer build instead of importing
        // values this version cannot safely interpret.
        continue;
      }
      validated.add({
        'key': key,
        'value': settingValue,
        'updated_at': _timestampValue(row),
      });
    }
    if (importedProfile == null) {
      throw const FormatException('备份中缺少工资与作息设置');
    }
    return validated;
  }

  void _validateProfile(SalaryProfile profile) {
    if (profile.monthlySalaryCents <= 0 ||
        profile.workStart.minutesSinceMidnight >=
            profile.workEnd.minutesSinceMidnight ||
        profile.restWeekdays.any((day) => day < 1 || day > 7) ||
        profile.customMonthlyRestDays < 0 ||
        profile.customMonthlyRestDays > 31) {
      throw const FormatException('备份中的工资或作息设置无效');
    }
    for (final item in profile.breaks) {
      if (item.start.minutesSinceMidnight >= item.end.minutesSinceMidnight ||
          item.start.minutesSinceMidnight <
              profile.workStart.minutesSinceMidnight ||
          item.end.minutesSinceMidnight >
              profile.workEnd.minutesSinceMidnight) {
        throw const FormatException('备份中的休息时间无效');
      }
    }
  }

  List<Map<String, Object?>> _validateOverrides(Object? value) {
    final rows = _decodeRows(value, '日历调整');
    final seen = <String>{};
    return rows
        .map((row) {
          final date = _dateValue(row, 'date');
          if (!seen.add(date)) throw const FormatException('备份中存在重复日期');
          final isWorkDay = _intValue(row, 'is_work_day');
          if (isWorkDay != 0 && isWorkDay != 1) {
            throw const FormatException('备份中的工作日标记无效');
          }
          return <String, Object?>{
            'date': date,
            'is_work_day': isWorkDay,
            'updated_at': _timestampValue(row),
          };
        })
        .toList(growable: false);
  }

  List<Map<String, Object?>> _validateDailyRecords(Object? value) {
    final rows = _decodeRows(value, '每日记录');
    final seen = <String>{};
    return rows
        .map((row) {
          final date = _dateValue(row, 'date');
          if (!seen.add(date)) throw const FormatException('备份中存在重复每日记录');
          final plannedSeconds = _nonNegativeInt(row, 'planned_seconds');
          final earnedCents = _nonNegativeInt(row, 'earned_cents');
          final finalized = _flagValue(row, 'finalized');
          return <String, Object?>{
            'date': date,
            'planned_seconds': plannedSeconds,
            'earned_cents': earnedCents,
            'finalized': finalized,
          };
        })
        .toList(growable: false);
  }

  List<Map<String, Object?>> _validateMonthlyRecords(Object? value) {
    final rows = _decodeRows(value, '月度记录');
    final seen = <String>{};
    return rows
        .map((row) {
          final month = _stringValue(row, 'month');
          if (!RegExp(r'^\d{4}-(0[1-9]|1[0-2])$').hasMatch(month) ||
              !seen.add(month)) {
            throw const FormatException('备份中的月份记录无效或重复');
          }
          return <String, Object?>{
            'month': month,
            'salary_cents': _nonNegativeInt(row, 'salary_cents'),
            'work_days': _nonNegativeInt(row, 'work_days'),
            'rest_days': _nonNegativeInt(row, 'rest_days'),
            'earned_cents': _nonNegativeInt(row, 'earned_cents'),
            'finalized': _flagValue(row, 'finalized'),
          };
        })
        .toList(growable: false);
  }

  List<Map<String, dynamic>> _decodeRows(Object? value, String label) {
    if (value is! List) throw FormatException('备份中的$label格式无效');
    return value
        .map((row) {
          if (row is! Map) throw FormatException('备份中的$label格式无效');
          return row.map((key, value) => MapEntry(key.toString(), value));
        })
        .toList(growable: false);
  }

  String _stringValue(Map<String, dynamic> row, String key) {
    final value = row[key];
    if (value is! String || value.isEmpty) {
      throw const FormatException('备份缺少必要字段');
    }
    return value;
  }

  String _timestampValue(Map<String, dynamic> row) {
    final value = _stringValue(row, 'updated_at');
    if (DateTime.tryParse(value) == null) {
      throw const FormatException('备份中的更新时间无效');
    }
    return value;
  }

  String _dateValue(Map<String, dynamic> row, String key) {
    final value = _stringValue(row, key);
    if (!RegExp(r'^\d{4}-(0[1-9]|1[0-2])-([0-2]\d|3[0-1])$').hasMatch(value) ||
        DateTime.tryParse(value) == null) {
      throw const FormatException('备份中的日期无效');
    }
    return value;
  }

  int _intValue(Map<String, dynamic> row, String key) {
    final value = row[key];
    if (value is! int) throw const FormatException('备份中的数值无效');
    return value;
  }

  int _nonNegativeInt(Map<String, dynamic> row, String key) {
    final value = _intValue(row, key);
    if (value < 0) throw const FormatException('备份中的数值无效');
    return value;
  }

  int _flagValue(Map<String, dynamic> row, String key) {
    final value = _intValue(row, key);
    if (value != 0 && value != 1) {
      throw const FormatException('备份中的状态标记无效');
    }
    return value;
  }
}
