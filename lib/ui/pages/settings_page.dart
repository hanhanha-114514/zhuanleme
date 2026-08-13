import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';

import '../../app_controller.dart';
import '../../core/services/backup_codec.dart';
import '../../core/services/app_logger.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models.dart';
import 'fullscreen_page.dart';
import 'log_viewer_page.dart';
import '../widgets/glass.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  static const int _maximumBackupBytes = 16 * 1024 * 1024;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final profile = controller.profile!;
    final preferences = controller.preferences;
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
                  '设置',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 6),
                Text(
                  '让赚了么更适合你的节奏',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 22),
                _Section(
                  title: '工资与作息',
                  children: [
                    ListTile(
                      leading: const _SettingIcon(Icons.payments_outlined),
                      title: const Text('月薪'),
                      subtitle: Text(
                        formatMoney(profile.monthlySalaryCents.toDouble()),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _editSalary(context, controller, profile),
                    ),
                    ListTile(
                      leading: const _SettingIcon(
                        Icons.calendar_view_week_rounded,
                      ),
                      title: const Text('工作制度'),
                      subtitle: Text(_workSystemLabel(profile.workSystem)),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () =>
                          _editWorkSystem(context, controller, profile),
                    ),
                    ListTile(
                      leading: const _SettingIcon(Icons.schedule_rounded),
                      title: const Text('工作时间'),
                      subtitle: Text(
                        '${profile.workStart.label} — ${profile.workEnd.label}',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _editWorkTime(context, controller, profile),
                    ),
                    ListTile(
                      leading: const _SettingIcon(Icons.free_breakfast_rounded),
                      title: const Text('午休时间'),
                      subtitle: Text(
                        profile.breaks.isEmpty
                            ? '未设置'
                            : '${profile.breaks.first.start.label} — '
                                  '${profile.breaks.first.end.label}',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _editBreakTime(context, controller, profile),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _Section(
                  title: '外观与展示',
                  children: [
                    ListTile(
                      leading: const _SettingIcon(Icons.contrast_rounded),
                      title: const Text('主题'),
                      trailing: DropdownButton<AppThemePreference>(
                        value: preferences.theme,
                        underline: const SizedBox(),
                        items: const [
                          DropdownMenuItem(
                            value: AppThemePreference.system,
                            child: Text('跟随系统'),
                          ),
                          DropdownMenuItem(
                            value: AppThemePreference.light,
                            child: Text('浅色'),
                          ),
                          DropdownMenuItem(
                            value: AppThemePreference.dark,
                            child: Text('深色'),
                          ),
                        ],
                        onChanged: (value) => controller.updatePreferences(
                          preferences.copyWith(theme: value),
                        ),
                      ),
                    ),
                    SwitchListTile(
                      secondary: const _SettingIcon(
                        Icons.motion_photos_off_outlined,
                      ),
                      title: const Text('减少动态效果'),
                      subtitle: const Text('暂停视频背景并缩短动画'),
                      value: preferences.reduceMotion,
                      onChanged: (value) => controller.updatePreferences(
                        preferences.copyWith(reduceMotion: value),
                      ),
                    ),
                    ListTile(
                      leading: const _SettingIcon(Icons.gradient_rounded),
                      title: const Text('动态渐变背景'),
                      trailing:
                          preferences.backgroundKind == BackgroundKind.gradient
                          ? const Icon(
                              Icons.check_circle_rounded,
                              color: AppColors.mintStrong,
                            )
                          : null,
                      onTap: () => controller.updatePreferences(
                        preferences.copyWith(
                          backgroundKind: BackgroundKind.gradient,
                          clearBackgroundPath: true,
                        ),
                      ),
                    ),
                    ListTile(
                      leading: const _SettingIcon(Icons.image_outlined),
                      title: const Text('选择图片背景'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _pickBackground(context, controller, false),
                    ),
                    ListTile(
                      leading: const _SettingIcon(Icons.movie_outlined),
                      title: const Text('选择视频背景'),
                      subtitle: const Text('省电模式下自动暂停'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _pickBackground(context, controller, true),
                    ),
                    ListTile(
                      leading: const _SettingIcon(Icons.fullscreen_rounded),
                      title: const Text('进入全屏展示'),
                      trailing: const Icon(Icons.open_in_new_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const FullscreenPage(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _Section(
                  title: '提醒与桌面',
                  children: [
                    SwitchListTile(
                      secondary: const _SettingIcon(
                        Icons.notifications_none_rounded,
                      ),
                      title: const Text('上下班提醒'),
                      subtitle: const Text('按本机时间发送，不依赖网络'),
                      value: preferences.notificationsEnabled,
                      onChanged: controller.setNotificationsEnabled,
                    ),
                    if (Platform.isWindows) ...[
                      ListTile(
                        leading: const _SettingIcon(
                          Icons.picture_in_picture_alt_rounded,
                        ),
                        title: const Text('Windows 桌面小窗'),
                        subtitle: const Text('置顶、可拖动、半透明'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: controller.enterCompactWindow,
                      ),
                      ListTile(
                        leading: const _SettingIcon(Icons.opacity_rounded),
                        title: const Text('小窗透明度'),
                        subtitle: Slider(
                          value: preferences.windowOpacity
                              .clamp(0.82, 1)
                              .toDouble(),
                          min: 0.82,
                          max: 1,
                          onChanged: (value) => controller.updatePreferences(
                            preferences.copyWith(windowOpacity: value),
                          ),
                        ),
                      ),
                    ],
                    if (Platform.isAndroid)
                      ListTile(
                        leading: const _SettingIcon(Icons.widgets_outlined),
                        title: const Text('添加 2×2 桌面小组件'),
                        subtitle: const Text('紧凑显示收入、月薪喵、进度与倒计时'),
                        trailing: const Icon(Icons.add_rounded),
                        onTap: () => _pinAndroidWidget(context, controller),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                _Section(
                  title: '数据与隐私',
                  children: [
                    ListTile(
                      leading: const _SettingIcon(Icons.lock_outline_rounded),
                      title: const Text('导出加密备份'),
                      subtitle: const Text('密码保护 · Android / Windows 通用'),
                      trailing: const Icon(Icons.file_upload_outlined),
                      onTap: () => _exportEncryptedBackup(context, controller),
                    ),
                    ListTile(
                      leading: const _SettingIcon(Icons.restore_rounded),
                      title: const Text('导入加密备份'),
                      subtitle: const Text('校验成功后覆盖本机工资、日历与历史'),
                      trailing: const Icon(Icons.file_download_outlined),
                      onTap: () => _importEncryptedBackup(context, controller),
                    ),
                    ListTile(
                      leading: const _SettingIcon(Icons.article_outlined),
                      title: const Text('查看诊断日志'),
                      subtitle: const Text('本地保存 · 自动脱敏 · 可复制'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const LogViewerPage(),
                        ),
                      ),
                    ),
                    const ListTile(
                      leading: _SettingIcon(Icons.verified_user_outlined),
                      title: Text('无需登录 · 完全离线'),
                      subtitle: Text('不上传工资、日历或背景文件'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pinAndroidWidget(
    BuildContext context,
    AppController controller,
  ) async {
    var dataReady = true;
    try {
      await controller.syncWidget();
    } catch (_) {
      // A stale widget is still better than preventing the system pin request.
      dataReady = false;
    }

    try {
      final supported = await HomeWidget.isRequestPinWidgetSupported();
      if (!context.mounted) return;
      if (supported == true) {
        await HomeWidget.requestPinWidget(
          qualifiedAndroidName:
              'com.zhuanleme.zhuanleme.SalaryWidgetCompactProvider',
        );
        if (!context.mounted) return;
        final isXiaomi = await controller.platformServices.isXiaomiDevice();
        if (!context.mounted) return;
        if (isXiaomi) {
          await _showXiaomiWidgetGuide(context, controller);
        } else {
          _showMessage(
            context,
            dataReady
                ? '已发送 2×2 添加请求，请在桌面确认；若未弹出，请长按桌面手动添加“赚了么 · 2×2”'
                : '已发送添加请求；数据暂未同步，打开应用后会自动刷新',
          );
        }
      } else {
        final isXiaomi = await controller.platformServices.isXiaomiDevice();
        if (!context.mounted) return;
        if (isXiaomi) {
          await _showXiaomiWidgetGuide(context, controller);
        } else {
          _showMessage(context, '当前桌面不支持快捷添加，请长按桌面，从小组件列表添加“赚了么 · 2×2”');
        }
      }
    } on PlatformException {
      if (context.mounted) {
        _showMessage(context, '快捷添加未被桌面接受，请长按桌面，从小组件列表手动添加“赚了么 · 2×2”');
      }
    }
  }

  Future<void> _showXiaomiWidgetGuide(
    BuildContext context,
    AppController controller,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('在小米桌面添加', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              const Text('小米桌面可能不会响应应用发出的快捷添加请求，请按下面步骤操作：'),
              const SizedBox(height: 16),
              const _WidgetGuideStep(number: '1', text: '返回桌面，双指捏合进入桌面编辑'),
              const _WidgetGuideStep(number: '2', text: '选择“小部件”，再进入“安卓小部件”'),
              const _WidgetGuideStep(
                number: '3',
                text: '找到“赚了么 · 2×2”，长按或拖到桌面',
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: () async {
                  Navigator.pop(sheetContext);
                  await controller.platformServices.openAndroidHomeScreen();
                },
                icon: const Icon(Icons.home_outlined),
                label: const Text('返回桌面添加'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _exportEncryptedBackup(
    BuildContext context,
    AppController controller,
  ) async {
    final password = await _requestBackupPassword(context, confirming: true);
    if (password == null || !context.mounted) return;
    try {
      final payload = await controller.repository.exportDataAsJson();
      if (!context.mounted) return;
      final encrypted = await _runWithProgress(
        context,
        '正在加密备份…',
        () => Isolate.run(() => BackupCodec().encrypt(payload, password)),
      );
      if (!context.mounted) return;
      final now = DateTime.now();
      final date =
          '${now.year}${now.month.toString().padLeft(2, '0')}'
          '${now.day.toString().padLeft(2, '0')}';
      final savedPath = await FilePicker.platform.saveFile(
        dialogTitle: '保存赚了么加密备份',
        fileName: '赚了么-备份-$date.${BackupCodec.fileExtension}',
        type: FileType.custom,
        allowedExtensions: const [BackupCodec.fileExtension],
        bytes: encrypted,
        lockParentWindow: true,
      );
      if (savedPath != null && context.mounted) {
        _showMessage(context, '加密备份已保存，请妥善保管密码');
      }
    } catch (error) {
      AppLogger.instance.warning('Backup export failed: $error');
      if (context.mounted) _showMessage(context, _backupErrorMessage(error));
    }
  }

  Future<void> _importEncryptedBackup(
    BuildContext context,
    AppController controller,
  ) async {
    try {
      final selection = await FilePicker.platform.pickFiles(
        dialogTitle: '选择赚了么加密备份',
        type: FileType.custom,
        allowedExtensions: const [BackupCodec.fileExtension],
        // Small backups are loaded as bytes so Android content URIs and
        // Windows file paths use the exact same import path.
        withData: true,
        lockParentWindow: true,
      );
      if (selection == null || !context.mounted) return;
      final file = selection.files.single;
      final encrypted = await _readBackupFile(file);
      if (!context.mounted) return;
      final password = await _requestBackupPassword(context);
      if (password == null || !context.mounted) return;
      final payload = await _runWithProgress(
        context,
        '正在校验备份…',
        () => Isolate.run(() => BackupCodec().decrypt(encrypted, password)),
      );
      if (!context.mounted) return;
      final confirmed = await _confirmBackupOverwrite(context);
      if (confirmed != true || !context.mounted) return;
      await _runWithProgress(
        context,
        '正在恢复数据…',
        () => controller.importBackupData(payload),
      );
      if (context.mounted) {
        _showMessage(context, '导入完成，工资、日历和历史记录已恢复');
      }
    } catch (error) {
      AppLogger.instance.warning('Backup import failed: $error');
      if (context.mounted) _showMessage(context, _backupErrorMessage(error));
    }
  }

  Future<Uint8List> _readBackupFile(PlatformFile file) async {
    if (file.size > _maximumBackupBytes) {
      throw const _BackupFileException('备份文件超过 16 MB，已停止读取');
    }
    final directBytes = file.bytes;
    if (directBytes != null) return directBytes;
    final stream =
        file.readStream ??
        (file.path == null ? null : File(file.path!).openRead());
    if (stream == null) {
      throw const _BackupFileException('无法读取所选备份文件');
    }
    final builder = BytesBuilder(copy: false);
    var total = 0;
    await for (final chunk in stream) {
      total += chunk.length;
      if (total > _maximumBackupBytes) {
        throw const _BackupFileException('备份文件超过 16 MB，已停止读取');
      }
      builder.add(chunk);
    }
    if (total == 0) throw const _BackupFileException('备份文件为空');
    return builder.takeBytes();
  }

  Future<String?> _requestBackupPassword(
    BuildContext context, {
    bool confirming = false,
  }) async {
    final password = TextEditingController();
    final confirmation = TextEditingController();
    var obscure = true;
    String? errorText;
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(confirming ? '设置备份密码' : '输入备份密码'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: password,
                  autofocus: true,
                  obscureText: obscure,
                  enableSuggestions: false,
                  autocorrect: false,
                  decoration: InputDecoration(
                    labelText: '密码',
                    errorText: errorText,
                    suffixIcon: IconButton(
                      tooltip: obscure ? '显示密码' : '隐藏密码',
                      onPressed: () => setState(() => obscure = !obscure),
                      icon: Icon(
                        obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                ),
                if (confirming) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: confirmation,
                    obscureText: obscure,
                    enableSuggestions: false,
                    autocorrect: false,
                    decoration: const InputDecoration(labelText: '确认密码'),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '至少 8 个字符。密码不会保存，遗失后无法恢复备份。',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () {
                final value = password.text;
                final nextError = value.isEmpty
                    ? '请输入密码'
                    : confirming && value.runes.length < 8
                    ? '密码至少需要 8 个字符'
                    : confirming && value != confirmation.text
                    ? '两次输入的密码不一致'
                    : null;
                if (nextError != null) {
                  setState(() => errorText = nextError);
                  return;
                }
                Navigator.pop(dialogContext, value);
              },
              child: Text(confirming ? '继续导出' : '解密'),
            ),
          ],
        ),
      ),
    );
    password.dispose();
    confirmation.dispose();
    return result;
  }

  Future<bool?> _confirmBackupOverwrite(BuildContext context) =>
      showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          icon: const Icon(Icons.warning_amber_rounded),
          title: const Text('覆盖本机数据？'),
          content: const Text(
            '本机现有的工资、作息、日历调整和历史记录将被备份内容替换。'
            '自定义图片或视频不会跨设备迁移，背景将恢复为渐变。\n\n'
            '只有在备份完整校验后才会写入；导入失败不会修改现有数据。',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('确认覆盖'),
            ),
          ],
        ),
      );

  Future<T> _runWithProgress<T>(
    BuildContext context,
    String label,
    Future<T> Function() operation,
  ) async {
    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => PopScope(
          canPop: false,
          child: AlertDialog(
            content: Row(
              children: [
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
                const SizedBox(width: 16),
                Expanded(child: Text(label)),
              ],
            ),
          ),
        ),
      ),
    );
    await Future<void>.delayed(Duration.zero);
    try {
      return await operation();
    } finally {
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
    }
  }

  String _backupErrorMessage(Object error) => switch (error) {
    BackupCodecException() => error.message,
    _BackupFileException() => error.message,
    FormatException() => '备份内容无效，未修改本机数据',
    FileSystemException() => '无法读写备份文件，请检查文件权限或剩余空间',
    PlatformException() => '系统文件选择器未能完成操作，请重试',
    _ => '备份操作失败，未修改本机数据',
  };

  void _showMessage(BuildContext context, String message) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickBackground(
    BuildContext context,
    AppController controller,
    bool video,
  ) async {
    final result = await FilePicker.platform.pickFiles(
      type: video ? FileType.video : FileType.image,
    );
    final path = result?.files.single.path;
    if (path == null) return;
    await controller.updatePreferences(
      controller.preferences.copyWith(
        backgroundKind: video ? BackgroundKind.video : BackgroundKind.image,
        backgroundPath: path,
      ),
    );
  }

  Future<void> _editSalary(
    BuildContext context,
    AppController controller,
    SalaryProfile profile,
  ) async {
    final input = TextEditingController(
      text: (profile.monthlySalaryCents / 100).toStringAsFixed(0),
    );
    final result = await showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('修改月薪'),
        content: TextField(
          controller: input,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(prefixText: '¥ '),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(context, double.tryParse(input.text)),
            child: const Text('保存'),
          ),
        ],
      ),
    );
    input.dispose();
    if (result != null && result > 0) {
      await controller.updateProfile(
        profile.copyWith(monthlySalaryCents: (result * 100).round()),
      );
    }
  }

  Future<void> _editWorkSystem(
    BuildContext context,
    AppController controller,
    SalaryProfile profile,
  ) async {
    final result = await showModalBottomSheet<WorkSystem>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioGroup<WorkSystem>(
              groupValue: profile.workSystem,
              onChanged: (value) => Navigator.pop(context, value),
              child: Column(
                children: [
                  for (final system in WorkSystem.values)
                    RadioListTile<WorkSystem>(
                      value: system,
                      title: Text(_workSystemLabel(system)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
    if (result == null) return;
    final rest = switch (result) {
      WorkSystem.singleRest => {DateTime.sunday},
      WorkSystem.doubleRest => {DateTime.saturday, DateTime.sunday},
      WorkSystem.alternatingWeeks => {DateTime.sunday},
      WorkSystem.customMonthly => <int>{},
    };
    await controller.updateProfile(
      profile.copyWith(workSystem: result, restWeekdays: rest),
    );
  }

  Future<void> _editWorkTime(
    BuildContext context,
    AppController controller,
    SalaryProfile profile,
  ) async {
    final start = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: profile.workStart.hour,
        minute: profile.workStart.minute,
      ),
      helpText: '选择上班时间',
    );
    if (start == null || !context.mounted) return;
    final end = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: profile.workEnd.hour,
        minute: profile.workEnd.minute,
      ),
      helpText: '选择下班时间',
    );
    if (end == null) return;
    final startValue = ClockTime(start.hour * 60 + start.minute);
    final endValue = ClockTime(end.hour * 60 + end.minute);
    if (endValue.minutesSinceMidnight <= startValue.minutesSinceMidnight) {
      if (context.mounted) _showMessage(context, '下班时间必须晚于上班时间');
      return;
    }
    final breakOutsideShift = profile.breaks.any(
      (item) =>
          item.start.minutesSinceMidnight < startValue.minutesSinceMidnight ||
          item.end.minutesSinceMidnight > endValue.minutesSinceMidnight,
    );
    if (breakOutsideShift) {
      if (context.mounted) {
        _showMessage(context, '当前午休不在新的工作时段内，请先调整午休时间');
      }
      return;
    }
    await controller.updateProfile(
      profile.copyWith(workStart: startValue, workEnd: endValue),
    );
  }

  Future<void> _editBreakTime(
    BuildContext context,
    AppController controller,
    SalaryProfile profile,
  ) async {
    final shiftStart = profile.workStart.minutesSinceMidnight;
    final shiftEnd = profile.workEnd.minutesSinceMidnight;
    if (shiftEnd - shiftStart < 2) {
      _showMessage(context, '工作时段过短，无法设置午休');
      return;
    }
    final existing = profile.breaks.isEmpty ? null : profile.breaks.first;
    final suggestedStart =
        existing?.start ??
        ClockTime(shiftStart + (shiftEnd - shiftStart) * 2 ~/ 5);
    final suggestedEnd =
        existing?.end ??
        ClockTime(
          (suggestedStart.minutesSinceMidnight + 90)
              .clamp(suggestedStart.minutesSinceMidnight + 1, shiftEnd)
              .toInt(),
        );
    final start = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: suggestedStart.hour,
        minute: suggestedStart.minute,
      ),
      helpText: '选择午休开始时间',
    );
    if (start == null || !context.mounted) return;
    final end = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: suggestedEnd.hour,
        minute: suggestedEnd.minute,
      ),
      helpText: '选择午休结束时间',
    );
    if (end == null || !context.mounted) return;
    final startValue = ClockTime(start.hour * 60 + start.minute);
    final endValue = ClockTime(end.hour * 60 + end.minute);
    if (startValue.minutesSinceMidnight < shiftStart ||
        endValue.minutesSinceMidnight > shiftEnd ||
        endValue.minutesSinceMidnight <= startValue.minutesSinceMidnight) {
      _showMessage(context, '午休必须完整位于工作时段内，且结束时间晚于开始时间');
      return;
    }
    final overlapsAnotherBreak = profile.breaks
        .skip(1)
        .any(
          (item) =>
              startValue.minutesSinceMidnight < item.end.minutesSinceMidnight &&
              endValue.minutesSinceMidnight > item.start.minutesSinceMidnight,
        );
    if (overlapsAnotherBreak) {
      _showMessage(context, '新的午休时间与其他休息时段重叠');
      return;
    }
    await controller.updateProfile(
      profile.copyWith(
        breaks: [
          WorkBreak(start: startValue, end: endValue),
          ...profile.breaks.skip(1),
        ],
      ),
    );
    if (context.mounted) _showMessage(context, '午休时间已更新');
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.only(left: 8, bottom: 8),
        child: Text(
          title,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ),
      GlassSurface(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(children: children),
      ),
    ],
  );
}

class _WidgetGuideStep extends StatelessWidget {
  const _WidgetGuideStep({required this.number, required this.text});

  final String number;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primaryContainer,
            shape: BoxShape.circle,
          ),
          child: Text(
            number,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(child: Text(text)),
      ],
    ),
  );
}

class _SettingIcon extends StatelessWidget {
  const _SettingIcon(this.icon);
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 40,
    height: 40,
    decoration: BoxDecoration(
      color: AppColors.mint.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(13),
    ),
    child: Icon(icon, color: AppColors.mintStrong, size: 21),
  );
}

String _workSystemLabel(WorkSystem value) => switch (value) {
  WorkSystem.singleRest => '单休',
  WorkSystem.doubleRest => '双休',
  WorkSystem.alternatingWeeks => '大小周',
  WorkSystem.customMonthly => '自定义月休',
};

class _BackupFileException implements Exception {
  const _BackupFileException(this.message);

  final String message;
}
