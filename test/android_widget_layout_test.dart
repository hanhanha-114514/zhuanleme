import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Android widget layouts only use RemoteViews-safe widgets', () {
    const layoutPaths = [
      'android/app/src/main/res/layout/salary_widget.xml',
      'android/app/src/main/res/layout/salary_widget_compact.xml',
    ];

    // A raw android.view.View is not part of the documented RemoteViews
    // widget whitelist and makes some launchers show "Problem loading widget".
    for (final path in layoutPaths) {
      final layout = File(path).readAsStringSync();
      expect(
        RegExp(r'<View(?:\s|>)').hasMatch(layout),
        isFalse,
        reason: '$path contains an unsafe View',
      );
      expect(layout, contains('<TextView'), reason: path);
      expect(layout, contains('@drawable/widget_pet_working'), reason: path);
    }
  });

  test('ships independent information and 2x2 widget providers', () {
    final manifest = File(
      'android/app/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    final compactInfo = File(
      'android/app/src/main/res/xml/salary_widget_compact_info.xml',
    ).readAsStringSync();
    final compactProvider = File(
      'android/app/src/main/kotlin/com/zhuanleme/zhuanleme/'
      'SalaryWidgetCompactProvider.kt',
    ).readAsStringSync();

    expect(manifest, contains('android:name=".SalaryWidgetProvider"'));
    expect(manifest, contains('android:name=".SalaryWidgetCompactProvider"'));
    expect(manifest, contains('@xml/salary_widget_compact_info'));
    expect(
      compactInfo,
      contains('android:initialLayout="@layout/salary_widget_compact"'),
    );
    expect(compactInfo, contains('android:targetCellWidth="2"'));
    expect(compactInfo, contains('android:targetCellHeight="2"'));
    expect(compactInfo, contains('android:minWidth="110dp"'));
    expect(compactInfo, contains('android:minHeight="110dp"'));
    expect(compactProvider, contains('R.layout.salary_widget_compact'));
    final compactLayout = File(
      'android/app/src/main/res/layout/salary_widget_compact.xml',
    ).readAsStringSync();
    expect(compactLayout, contains('android:padding="8dp"'));
    expect(compactLayout, contains('android:layout_height="40dp"'));
  });

  test('each provider only addresses views present in its layout', () {
    const providerLayouts = {
      'SalaryWidgetProvider.kt': 'salary_widget.xml',
      'SalaryWidgetCompactProvider.kt': 'salary_widget_compact.xml',
    };
    for (final entry in providerLayouts.entries) {
      final layout = File(
        'android/app/src/main/res/layout/${entry.value}',
      ).readAsStringSync();
      final provider = File(
        'android/app/src/main/kotlin/com/zhuanleme/zhuanleme/${entry.key}',
      ).readAsStringSync();
      final ids = RegExp(
        r'R\.id\.(widget(?:_compact)?_[A-Za-z0-9_]+)',
      ).allMatches(provider).map((match) => match.group(1)!).toSet();

      expect(ids, isNotEmpty, reason: entry.key);
      for (final id in ids) {
        expect(
          layout,
          contains('android:id="@+id/$id"'),
          reason: '$id is updated by ${entry.key} but missing from its layout',
        );
      }
    }
  });

  test('Flutter sync refreshes both Android widget providers', () {
    final platformServices = File(
      'lib/core/services/platform_services.dart',
    ).readAsStringSync();
    expect(platformServices, contains('SalaryWidgetCompactProvider'));
    expect(platformServices, contains('SalaryWidgetProvider'));
  });

  test('ships a status expression for every salary pet mood', () {
    const moods = [
      'before_work',
      'working',
      'almost_done',
      'break_time',
      'after_work',
      'rest_day',
    ];
    for (final mood in moods) {
      final image = File(
        'android/app/src/main/res/drawable-nodpi/widget_pet_$mood.png',
      );
      expect(image.existsSync(), isTrue, reason: 'missing ${image.path}');
      expect(image.lengthSync(), greaterThan(1000));
    }
  });
}
