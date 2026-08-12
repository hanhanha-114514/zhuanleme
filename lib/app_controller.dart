import 'dart:async';

import 'package:flutter/material.dart';

import 'core/services/platform_services.dart';
import 'data/app_database.dart';
import 'domain/earnings_engine.dart';
import 'domain/models.dart';

class AppController extends ChangeNotifier with WidgetsBindingObserver {
  AppController({required this.repository, required this.platformServices});

  static const _coreStartupTimeout = Duration(seconds: 20);
  static const _optionalServiceTimeout = Duration(seconds: 30);

  final AppRepository repository;
  final PlatformServices platformServices;
  final EarningsEngine engine = const EarningsEngine();
  final ValueNotifier<DateTime> clock = ValueNotifier(DateTime.now());

  SalaryProfile? profile;
  AppPreferences preferences = const AppPreferences();
  Map<String, bool> overrides = {};
  List<MonthlyEarningRecord> history = const [];
  int selectedTab = 0;
  bool initialized = false;
  String? initializationError;
  Timer? _timer;
  bool _savingHistory = false;
  bool _restoreInProgress = false;
  Completer<void>? _historySaveCompleter;
  bool _observingLifecycle = false;

  bool get hasProfile => profile != null;

  DayEarningsSnapshot? get currentSnapshot {
    final value = profile;
    if (value == null) return null;
    return engine.snapshot(
      now: clock.value,
      profile: value,
      overrides: overrides,
    );
  }

  ThemeMode get themeMode => switch (preferences.theme) {
    AppThemePreference.system => ThemeMode.system,
    AppThemePreference.light => ThemeMode.light,
    AppThemePreference.dark => ThemeMode.dark,
  };

  Future<void> initialize() async {
    initializationError = null;
    initialized = false;
    notifyListeners();
    _timer?.cancel();
    if (!_observingLifecycle) {
      WidgetsBinding.instance.addObserver(this);
      _observingLifecycle = true;
    }
    await _loadCoreData().timeout(_coreStartupTimeout);
    initialized = true;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    notifyListeners();
    unawaited(_initializeOptionalServices());
  }

  Future<void> _loadCoreData() async {
    profile = await repository.loadProfile();
    preferences = await repository.loadPreferences();
    overrides = await repository.loadOverrides();
  }

  Future<void> _initializeOptionalServices() async {
    await _runOptionalService(
      'notification initialization',
      platformServices.initializeNotifications,
    );
    await Future.wait([
      _runOptionalService('history refresh', _persistCurrentSnapshot),
      _runOptionalService('home widget sync', syncWidget),
      _runOptionalService('notification scheduling', _refreshNotifications),
    ]);
  }

  Future<void> _runOptionalService(
    String name,
    Future<void> Function() action,
  ) async {
    try {
      await action().timeout(_optionalServiceTimeout);
    } catch (error, stack) {
      debugPrint('Optional service failed ($name): $error\n$stack');
    }
  }

  void markInitializationFailed(Object error) {
    initialized = false;
    initializationError = error.toString();
    notifyListeners();
  }

  Future<void> completeOnboarding(SalaryProfile value) async {
    profile = value;
    await repository.saveProfile(value);
    await _persistCurrentSnapshot();
    notifyListeners();
    await syncWidget();
  }

  Future<void> updateProfile(SalaryProfile value) async {
    profile = value;
    await repository.saveProfile(value);
    await _persistCurrentSnapshot();
    notifyListeners();
    await syncWidget();
    await _refreshNotifications();
  }

  Future<void> updatePreferences(AppPreferences value) async {
    preferences = value;
    await repository.savePreferences(value);
    notifyListeners();
  }

  Future<void> setDayOverride(DateTime date, bool? isWorkDay) async {
    final key = dateKey(date);
    if (isWorkDay == null) {
      overrides.remove(key);
    } else {
      overrides[key] = isWorkDay;
    }
    await repository.saveOverride(date, isWorkDay);
    await _persistCurrentSnapshot();
    notifyListeners();
    await syncWidget();
    await _refreshNotifications();
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    final value = profile;
    if (value == null) return;
    final configured = await platformServices.configureNotifications(
      enabled: enabled,
      profile: value,
      engine: engine,
      overrides: overrides,
      requestPermission: enabled,
    );
    preferences = preferences.copyWith(
      notificationsEnabled: enabled && configured,
    );
    await repository.savePreferences(preferences);
    notifyListeners();
  }

  void selectTab(int index) {
    if (selectedTab == index) return;
    selectedTab = index;
    notifyListeners();
  }

  Future<void> enterCompactWindow() async {
    await platformServices.enterCompactWindow(preferences.windowOpacity);
    notifyListeners();
  }

  Future<void> leaveCompactWindow() async {
    await platformServices.leaveCompactWindow();
    notifyListeners();
  }

  Future<void> syncWidget() async {
    if (_restoreInProgress) return;
    final snapshot = currentSnapshot;
    final value = profile;
    if (snapshot != null && value != null) {
      await platformServices.syncAndroidWidget(snapshot, value);
    }
  }

  Future<void> _refreshNotifications() async {
    final value = profile;
    if (value == null) return;
    await platformServices.configureNotifications(
      enabled: preferences.notificationsEnabled,
      profile: value,
      engine: engine,
      overrides: overrides,
    );
  }

  /// Atomically restores an already decrypted payload, then refreshes every
  /// in-memory consumer without requiring an application restart.
  Future<void> importBackupData(String source) async {
    if (_restoreInProgress) {
      throw StateError('正在导入另一份备份');
    }
    _restoreInProgress = true;
    try {
      final pendingSave = _historySaveCompleter;
      if (pendingSave != null) await pendingSave.future;
      await repository.importDataFromJson(source);
      await _loadCoreData();
      history = await repository.loadMonthlyRecords();
      selectedTab = 0;
      clock.value = DateTime.now();
    } finally {
      _restoreInProgress = false;
    }
    notifyListeners();
    await syncWidget();
    await _refreshNotifications();
  }

  void _tick() {
    clock.value = DateTime.now();
    if (clock.value.second == 0) {
      unawaited(syncWidget());
      unawaited(_persistCurrentSnapshot());
    }
  }

  Future<void> _persistCurrentSnapshot({bool notify = true}) async {
    if (_savingHistory || _restoreInProgress) return;
    final value = profile;
    final snapshot = currentSnapshot;
    if (value == null || snapshot == null) return;
    _savingHistory = true;
    final completer = Completer<void>();
    _historySaveCompleter = completer;
    try {
      await repository.saveEarningsSnapshot(snapshot, value);
      history = await repository.loadMonthlyRecords();
      if (notify) notifyListeners();
    } finally {
      _savingHistory = false;
      if (!completer.isCompleted) completer.complete();
      if (identical(_historySaveCompleter, completer)) {
        _historySaveCompleter = null;
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _tick();
      syncWidget();
    }
  }

  @override
  void dispose() {
    if (_observingLifecycle) WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    clock.dispose();
    super.dispose();
  }
}

class AppScope extends InheritedNotifier<AppController> {
  const AppScope({
    super.key,
    required AppController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppController of(BuildContext context, {bool listen = true}) {
    if (listen) {
      final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
      assert(scope != null, 'AppScope was not found in the widget tree.');
      return scope!.notifier!;
    }
    final element = context.getElementForInheritedWidgetOfExactType<AppScope>();
    final scope = element?.widget as AppScope?;
    assert(scope != null, 'AppScope was not found in the widget tree.');
    return scope!.notifier!;
  }
}
