import 'dart:async';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

enum LogLevel { info, warning, error }

/// Small offline logger with privacy redaction and one-file rotation.
class AppLogger {
  AppLogger._() : maximumBytes = 512 * 1024;

  AppLogger.forTesting(Directory directory, {this.maximumBytes = 512 * 1024})
    : _directory = directory;

  static final AppLogger instance = AppLogger._();

  final int maximumBytes;
  Directory? _directory;
  Future<void> _pendingWrite = Future<void>.value();

  Future<void> initialize() async {
    if (_directory != null) return;
    final support = await getApplicationSupportDirectory();
    _directory = Directory('${support.path}${Platform.pathSeparator}logs');
    await _directory!.create(recursive: true);
    info('Application logger initialized');
  }

  String? get logPath => _directory == null ? null : _currentFile.path;

  void info(String message) => _enqueue(LogLevel.info, message);

  void warning(String message, [StackTrace? stack]) =>
      _enqueue(LogLevel.warning, message, stack);

  void error(String message, [StackTrace? stack]) =>
      _enqueue(LogLevel.error, message, stack);

  void _enqueue(LogLevel level, String message, [StackTrace? stack]) {
    if (_directory == null) return;
    final line = _format(level, message, stack);
    _pendingWrite = _pendingWrite
        .then((_) => _write(line))
        // Logging must never be allowed to crash the application.
        .catchError((_) {});
  }

  Future<void> _write(String line) async {
    await _directory!.create(recursive: true);
    final file = _currentFile;
    final incomingBytes = line.length * 3;
    if (await file.exists() &&
        await file.length() + incomingBytes > maximumBytes) {
      final archive = _archiveFile;
      if (await archive.exists()) await archive.delete();
      await file.rename(archive.path);
    }
    await file.writeAsString(line, mode: FileMode.append, flush: true);
  }

  Future<String> read() async {
    await _pendingWrite;
    final parts = <String>[];
    if (await _archiveFile.exists()) {
      parts.add(await _archiveFile.readAsString());
    }
    if (await _currentFile.exists()) {
      parts.add(await _currentFile.readAsString());
    }
    return parts.join();
  }

  Future<void> clear() async {
    await _pendingWrite;
    if (await _currentFile.exists()) await _currentFile.delete();
    if (await _archiveFile.exists()) await _archiveFile.delete();
    info('Logs cleared by user');
    await _pendingWrite;
  }

  File get _currentFile =>
      File('${_directory!.path}${Platform.pathSeparator}zhuanleme.log');

  File get _archiveFile => File(
    '${_directory!.path}${Platform.pathSeparator}zhuanleme.previous.log',
  );

  String _format(LogLevel level, String message, StackTrace? stack) {
    final timestamp = DateTime.now().toIso8601String();
    final label = level.name.toUpperCase();
    final details = stack == null ? message : '$message\n$stack';
    return '[$timestamp] [$label] ${redactLogText(details)}\n';
  }
}

String redactLogText(String source) {
  var value = source;
  value = value.replaceAllMapped(
    RegExp(
      r'(password|token|secret|密码)\s*[:=]\s*[^\s,;]+',
      caseSensitive: false,
    ),
    (match) => '${match.group(1)}=<redacted>',
  );
  value = value.replaceAllMapped(
    RegExp(r'([a-z]:\\users\\)[^\\\s]+', caseSensitive: false),
    (match) => '${match.group(1)}<user>',
  );
  value = value.replaceAll(
    RegExp(
      r'"?monthlySalaryCents"?\s*[:=]\s*\d+(?:\.\d+)?',
      caseSensitive: false,
    ),
    'monthlySalaryCents=<redacted>',
  );
  value = value.replaceAll(RegExp(r'[¥￥]\s*\d+(?:\.\d+)?'), '¥<redacted>');
  return value;
}
