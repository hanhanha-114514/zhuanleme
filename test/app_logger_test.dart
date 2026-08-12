import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zhuanleme/core/services/app_logger.dart';

void main() {
  test('redacts secrets, salary values, and Windows usernames', () {
    final value = redactLogText(
      r'password=hello token:abc C:\Users\Hanhanha\file '
      r'monthlySalaryCents: 800000 ￥123.45',
    );

    expect(value, isNot(contains('hello')));
    expect(value, isNot(contains('abc')));
    expect(value, isNot(contains('Hanhanha')));
    expect(value, isNot(contains('800000')));
    expect(value, isNot(contains('123.45')));
  });

  test('persists and clears local logs', () async {
    final directory = await Directory.systemTemp.createTemp('zlm-log-test-');
    addTearDown(() => directory.delete(recursive: true));
    final logger = AppLogger.forTesting(directory);

    logger.warning('Backup password=secret failed');
    final content = await logger.read();
    expect(content, contains('[WARNING]'));
    expect(content, contains('password=<redacted>'));
    expect(content, isNot(contains('secret')));

    await logger.clear();
    expect(await logger.read(), contains('Logs cleared by user'));
  });
}
