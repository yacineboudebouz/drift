import 'package:flutter/material.dart';

import './src/app.dart';
import './src/shared/widgets/startup_error.dart';

/// The real entrypoint. Nothing here awaits: a boot sequence that blocks the
/// first frame turns a recoverable error into a white screen, and there is no
/// red error screen in release to explain it.
void main() {
  _installStartupErrorReporting();
  runApp(driftRoot());
}

/// Makes a first-frame failure readable instead of blank.
///
/// Two separate mechanisms, because they cover different failures:
/// * `ErrorWidget.builder` catches a widget that threw during build.
/// * `FlutterError.onError` catches everything the framework reported but did not
///   turn into a widget — provider initialisation, a bad query, an assert.
void _installStartupErrorReporting() {
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    debugPrint('DRIFT_BOOT_FAILURE: ${details.exceptionAsString()}');
  };

  ErrorWidget.builder = (FlutterErrorDetails details) => StartupErrorWidget(
    message: details.exceptionAsString(),
  );
}
