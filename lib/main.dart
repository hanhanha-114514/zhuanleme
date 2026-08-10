import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';

import 'app.dart';
import 'app_controller.dart';
import 'data/app_database.dart';
import 'core/services/platform_services.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint('Flutter error: ${details.exceptionAsString()}');
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Uncaught platform error: $error\n$stack');
    return true;
  };

  final platformServices = PlatformServices();
  final controller = AppController(
    repository: AppRepository(),
    platformServices: platformServices,
  );
  runApp(
    ZhuanLeMeApp(
      controller: controller,
      initialize: () async {
        try {
          MediaKit.ensureInitialized();
        } catch (error, stack) {
          // Video backgrounds are optional. A media backend problem must not
          // prevent the salary calculator from opening.
          debugPrint('Media initialization skipped: $error\n$stack');
        }
        await platformServices.initializeWindow().timeout(
          const Duration(seconds: 15),
        );
        await controller.initialize();
      },
    ),
  );
}
