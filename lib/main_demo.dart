import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import './dev_seed.dart';
import './src/app.dart';
import './src/shared/widgets/startup_error.dart';

/// Dev-only entrypoint: `flutter run -t lib/main_demo.dart`.
///
/// Seeds three demo habits so the home screen has something to draw. It writes to
/// the **same database** as the real app, so clear app data afterwards if you do
/// not want the demo habits hanging around.
///
/// The seed runs **after the first frame**, not before it. Awaiting it first is the
/// classic white screen: ~140 inserts block `runApp` for as long as the disk takes,
/// and nothing paints meanwhile. The stream reports the inserts when they land, so
/// the list fills itself in.
void main() {
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    debugPrint('DRIFT_BOOT_FAILURE: ${details.exceptionAsString()}');
  };
  ErrorWidget.builder = (FlutterErrorDetails details) => StartupErrorWidget(
    message: details.exceptionAsString(),
  );

  final ProviderContainer container = ProviderContainer();
  runApp(
    UncontrolledProviderScope(container: container, child: const DriftApp()),
  );

  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(_seedWithoutCrashing(container));
  });
}

/// The seed is a development convenience; it must never take the app down.
///
/// Anything thrown here used to escape as an unhandled async exception, which
/// crashes the run on a code path that has nothing to do with the app working.
Future<void> _seedWithoutCrashing(ProviderContainer container) async {
  try {
    await seedDemo(container);
  } on Object catch (error) {
    debugPrint('DEMO_SEED_FAILED: $error');
  }
}
