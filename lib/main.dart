import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';

import 'app.dart';
import 'app_controller.dart';
import 'data/app_database.dart';
import 'core/services/platform_services.dart';
import 'core/services/app_logger.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await AppLogger.instance.initialize();
  } catch (_) {
    // Logging is diagnostic only and must never block the first frame.
  }
  final consoleDebugPrint = debugPrint;
  debugPrint = (message, {wrapWidth}) {
    consoleDebugPrint(message, wrapWidth: wrapWidth);
    if (message != null) AppLogger.instance.info(message);
  };
  AppLogger.instance.info('Application started on ${Platform.operatingSystem}');

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    AppLogger.instance.error(
      'Flutter error: ${details.exceptionAsString()}',
      details.stack,
    );
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    AppLogger.instance.error('Uncaught platform error: $error', stack);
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
