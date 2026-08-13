import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Windows installer version matches the Flutter package version', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final installer = File('installer/zhuanleme.iss').readAsStringSync();

    final packageVersion = RegExp(
      r'^version:\s*([0-9]+\.[0-9]+\.[0-9]+)\+[0-9]+\s*$',
      multiLine: true,
    ).firstMatch(pubspec)?.group(1);
    final installerVersion = RegExp(
      r'^#define MyAppVersion "([0-9]+\.[0-9]+\.[0-9]+)"\s*$',
      multiLine: true,
    ).firstMatch(installer)?.group(1);

    expect(packageVersion, isNotNull);
    expect(installerVersion, packageVersion);
  });
}
