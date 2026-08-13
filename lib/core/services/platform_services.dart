import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:home_widget/home_widget.dart';
import 'package:screen_retriever/screen_retriever.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:window_manager/window_manager.dart';

import '../../domain/earnings_engine.dart';
import '../../domain/models.dart';

class PlatformServices {
  static const _platformChannel = MethodChannel('zhuanleme/platform');
  bool _compactWindow = false;
  bool _windowReady = false;
  Rect? _normalWindowBounds;
  bool _normalWindowWasMaximized = false;
  Size _fullWindowMinimumSize = const Size(600, 520);
  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  bool _notificationsReady = false;

  bool get isCompactWindow => _compactWindow;

  Future<void> initializeWindow() async {
    if (_windowReady) return;
    if (!Platform.isWindows) {
      _windowReady = true;
      return;
    }
    await windowManager.ensureInitialized();
    final options = WindowOptions(
      size: const Size(960, 560),
      minimumSize: _fullWindowMinimumSize,
      center: true,
      title: '赚了么',
      backgroundColor: Colors.transparent,
      titleBarStyle: TitleBarStyle.hidden,
    );
    await windowManager.waitUntilReadyToShow(options, () async {
      await _fitFullWindowToPrimaryDisplay();
      await windowManager.show();
      await windowManager.focus();
    });
    _windowReady = true;
  }

  Future<void> _fitFullWindowToPrimaryDisplay() async {
    try {
      final display = await screenRetriever.getPrimaryDisplay();
      final available = display.visibleSize ?? display.size;
      final fittedSize = Size(
        math.min(1120, math.max(720, available.width * 0.88)),
        math.min(760, math.max(520, available.height * 0.84)),
      );
      _fullWindowMinimumSize = Size(
        math.min(600, fittedSize.width),
        math.min(520, fittedSize.height),
      );
      await windowManager.setMinimumSize(_fullWindowMinimumSize);
      await windowManager.setSize(fittedSize);
      await windowManager.center();
    } catch (error, stack) {
      debugPrint('Display work area lookup failed: $error\n$stack');
    }
  }

  Future<void> enterCompactWindow(double opacity) async {
    if (!Platform.isWindows || _compactWindow) return;
    _normalWindowWasMaximized = await windowManager.isMaximized();
    if (_normalWindowWasMaximized) await windowManager.unmaximize();
    _normalWindowBounds = await windowManager.getBounds();
    const compactSize = Size(300, 112);
    try {
      // Clear the full-window constraints before shrinking. `setMovable` is
      // intentionally not used here because it is unsupported on Windows and
      // would abort the remaining resize calls. Dragging is handled by
      // startDragging() from the compact surface instead.
      await windowManager.setResizable(true);
      await windowManager.setMinimumSize(Size.zero);
      await windowManager.setMaximumSize(const Size(10000, 10000));
      await windowManager.setAlwaysOnTop(true);
      await windowManager.setOpacity(opacity.clamp(0.82, 1).toDouble());
      await windowManager.setTitleBarStyle(TitleBarStyle.hidden);
      await windowManager.setSize(compactSize, animate: false);
      await windowManager.center();
      await windowManager.setMinimumSize(compactSize);
      await windowManager.setMaximumSize(compactSize);
      await windowManager.setResizable(false);
      _compactWindow = true;
    } catch (_) {
      // Never leave compact UI inside a full-size native window when a native
      // operation fails partway through.
      await windowManager.setMaximumSize(const Size(10000, 10000));
      await windowManager.setMinimumSize(_fullWindowMinimumSize);
      await windowManager.setResizable(true);
      await windowManager.setAlwaysOnTop(false);
      await windowManager.setOpacity(1);
      if (_normalWindowWasMaximized) await windowManager.maximize();
      _normalWindowBounds = null;
      _normalWindowWasMaximized = false;
      rethrow;
    }
  }

  Future<void> leaveCompactWindow() async {
    if (!Platform.isWindows || !_compactWindow) return;
    _compactWindow = false;
    await windowManager.setAlwaysOnTop(false);
    await windowManager.setOpacity(1);
    await windowManager.setMaximumSize(const Size(10000, 10000));
    await windowManager.setMinimumSize(_fullWindowMinimumSize);
    await windowManager.setResizable(true);
    final bounds = _normalWindowBounds;
    if (bounds != null &&
        bounds.width >= _fullWindowMinimumSize.width &&
        bounds.height >= _fullWindowMinimumSize.height) {
      await windowManager.setBounds(bounds, animate: true);
    } else {
      await windowManager.setSize(const Size(1120, 760), animate: true);
      await windowManager.center();
    }
    if (_normalWindowWasMaximized) await windowManager.maximize();
    _normalWindowBounds = null;
    _normalWindowWasMaximized = false;
  }

  Future<void> startWindowDrag() async {
    if (Platform.isWindows) await windowManager.startDragging();
  }

  Future<void> setWindowFullScreen(bool value) async {
    if (Platform.isWindows) await windowManager.setFullScreen(value);
  }

  Future<void> closeWindow() async {
    if (Platform.isWindows) await windowManager.close();
  }

  Future<void> syncAndroidWidget(
    DayEarningsSnapshot snapshot,
    SalaryProfile profile,
  ) async {
    if (!Platform.isAndroid) return;
    final income = (snapshot.todayEarnedCents / 100).toStringAsFixed(2);
    final workEnd = DateTime(
      snapshot.now.year,
      snapshot.now.month,
      snapshot.now.day,
      profile.workEnd.hour,
      profile.workEnd.minute,
    );
    final progress = (snapshot.progress * 100).round().clamp(0, 100).toInt();
    await Future.wait([
      HomeWidget.saveWidgetData<String>('today_income', '¥$income'),
      HomeWidget.saveWidgetData<String>(
        'month_income',
        '¥${(snapshot.monthEarnedCents / 100).toStringAsFixed(2)}',
      ),
      HomeWidget.saveWidgetData<String>(
        'work_status',
        workStatusLabel(snapshot.status),
      ),
      HomeWidget.saveWidgetData<String>(
        'work_status_code',
        snapshot.status.name,
      ),
      HomeWidget.saveWidgetData<String>(
        'pet_mood',
        _widgetPetMoodCode(snapshot),
      ),
      HomeWidget.saveWidgetData<String>(
        'date_label',
        '${snapshot.now.month}月${snapshot.now.day}日',
      ),
      HomeWidget.saveWidgetData<int>(
        'work_end_epoch',
        workEnd.millisecondsSinceEpoch,
      ),
      HomeWidget.saveWidgetData<int>('today_progress', progress),
      HomeWidget.saveWidgetData<String>('today_progress_label', '$progress%'),
      HomeWidget.saveWidgetData<String>(
        'remaining_work_days',
        '${snapshot.remainingWorkDays}天',
      ),
      HomeWidget.saveWidgetData<String>(
        'remaining_rest_days',
        '${snapshot.remainingRestDays}天',
      ),
      HomeWidget.saveWidgetData<int>(
        'updated_at_epoch',
        DateTime.now().millisecondsSinceEpoch,
      ),
    ]);
    await _updateAndroidWidgetProviders();
  }

  Future<void> _updateAndroidWidgetProviders() async {
    const providers = [
      'com.zhuanleme.zhuanleme.SalaryWidgetCompactProvider',
      'com.zhuanleme.zhuanleme.SalaryWidgetProvider',
    ];
    Object? lastError;
    StackTrace? lastStack;
    var updatedProviders = 0;
    for (final provider in providers) {
      try {
        await HomeWidget.updateWidget(qualifiedAndroidName: provider);
        updatedProviders++;
      } catch (error, stack) {
        lastError = error;
        lastStack = stack;
        debugPrint('Android widget update failed for $provider: $error');
      }
    }
    if (updatedProviders == 0 && lastError != null && lastStack != null) {
      Error.throwWithStackTrace(lastError, lastStack);
    }
  }

  Future<bool> configureNotifications({
    required bool enabled,
    required SalaryProfile profile,
    required EarningsEngine engine,
    required Map<String, bool> overrides,
    bool requestPermission = false,
  }) async {
    if (!_notificationsReady) return false;
    await _notifications.cancelAll();
    if (!enabled) return true;

    var exactAlarmsGranted = true;
    if (Platform.isAndroid && requestPermission) {
      final android = _notifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final notificationsGranted =
          await android?.requestNotificationsPermission() ?? false;
      if (!notificationsGranted) return false;
      exactAlarmsGranted =
          await android?.requestExactAlarmsPermission() ?? false;
    } else if (Platform.isAndroid) {
      exactAlarmsGranted =
          await _notifications
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.canScheduleExactNotifications() ??
          false;
    }

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'work_reminders',
        '工作提醒',
        channelDescription: '上班、下班和休息日提醒',
        importance: Importance.high,
        priority: Priority.high,
      ),
      windows: WindowsNotificationDetails(),
    );
    final now = DateTime.now();
    for (var offset = 0; offset < 45; offset++) {
      final date = DateTime(now.year, now.month, now.day + offset);
      final workDay = engine.isWorkDay(date, profile, overrides);
      if (workDay) {
        await _scheduleIfFuture(
          id: 1000 + offset * 4,
          date: date,
          time: profile.workStart,
          title: '今天开始搬砖啦',
          body: '打开赚了么，看看今天的收入开始增长。',
          details: details,
          exact: exactAlarmsGranted,
        );
        await _scheduleIfFuture(
          id: 1001 + offset * 4,
          date: date,
          time: ClockTime(profile.workEnd.minutesSinceMidnight - 5),
          title: '还有 5 分钟下班',
          body: '收个尾吧，今天的努力马上到账。',
          details: details,
          exact: exactAlarmsGranted,
        );
        await _scheduleIfFuture(
          id: 1002 + offset * 4,
          date: date,
          time: profile.workEnd,
          title: '今天赚够啦',
          body: '下班时间到了，辛苦了。',
          details: details,
          exact: exactAlarmsGranted,
        );
      } else {
        await _scheduleIfFuture(
          id: 1003 + offset * 4,
          date: date,
          time: const ClockTime(9 * 60),
          title: '今天休息',
          body: '不赚钱也快乐，好好享受休息日。',
          details: details,
          exact: exactAlarmsGranted,
        );
      }
    }
    return true;
  }

  Future<void> initializeNotifications() async {
    if (_notificationsReady) return;
    try {
      tz_data.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('Asia/Shanghai'));
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        windows: WindowsInitializationSettings(
          appName: '赚了么',
          appUserModelId: 'ZhuanLeMe.Desktop.App',
          guid: 'b5c47608-89ad-4df6-8f61-d40679a063cf',
        ),
      );
      await _notifications.initialize(settings: settings);
      _notificationsReady = true;
    } catch (error, stack) {
      debugPrint('Notification initialization failed: $error\n$stack');
    }
  }

  Future<void> _scheduleIfFuture({
    required int id,
    required DateTime date,
    required ClockTime time,
    required String title,
    required String body,
    required NotificationDetails details,
    required bool exact,
  }) async {
    final scheduled = tz.TZDateTime(
      tz.local,
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    if (!scheduled.isAfter(tz.TZDateTime.now(tz.local))) return;
    await _notifications.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: scheduled,
      notificationDetails: details,
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  Future<bool> isXiaomiDevice() async {
    if (!Platform.isAndroid) return false;
    try {
      return await _platformChannel.invokeMethod<bool>('isXiaomiDevice') ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<void> openAndroidHomeScreen() async {
    if (!Platform.isAndroid) return;
    await _platformChannel.invokeMethod<void>('openHomeScreen');
  }
}

String workStatusLabel(WorkStatus status) => switch (status) {
  WorkStatus.restDay => '今天休息',
  WorkStatus.beforeWork => '还没上班',
  WorkStatus.working => '工作中',
  WorkStatus.breakTime => '午休中',
  WorkStatus.afterWork => '已下班',
};

String _widgetPetMoodCode(DayEarningsSnapshot snapshot) {
  if (snapshot.status == WorkStatus.working &&
      snapshot.secondsUntilWorkEnd > 0 &&
      snapshot.secondsUntilWorkEnd <= const Duration(minutes: 5).inSeconds) {
    return 'almostDone';
  }
  return snapshot.status.name;
}
