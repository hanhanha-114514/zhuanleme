import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Android widget layout only uses RemoteViews-safe divider widgets', () {
    final layout = File(
      'android/app/src/main/res/layout/salary_widget.xml',
    ).readAsStringSync();

    // A raw android.view.View is not part of the documented RemoteViews
    // widget whitelist and makes some launchers show "Problem loading widget".
    expect(RegExp(r'<View(?:\s|>)').hasMatch(layout), isFalse);
    expect(layout, contains('<TextView'));
    expect(layout, contains('android:id="@+id/widget_pet"'));
    expect(layout, contains('@drawable/widget_pet_working'));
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
