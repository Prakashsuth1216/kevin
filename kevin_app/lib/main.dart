import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';

import 'app/app.dart';

/// Bootstrap and launch the Kevin AI Call Assistant.
Future<void> main() async {
  // Catch all uncaught Flutter framework errors.
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    if (kReleaseMode) {
      // In production, log to a crash-reporting service.
      _logError(details.exception, details.stack);
    }
  };

  // Catch all uncaught asynchronous errors.
  await runZonedGuarded<Future<void>>(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

      // ── Hive Initialization ──────────────────────────────────────────
      await Hive.initFlutter();
      // Register adapters here as models are created:
      // Hive.registerAdapter(CallRecordAdapter());
      // Hive.registerAdapter(ContactAdapter());

      // Open core boxes.
      await Hive.openBox('settings');
      await Hive.openBox('call_history');
      await Hive.openBox('contacts');

      // ── Service Locator Setup ────────────────────────────────────────
      await _initializeServices();

      // ── Launch App ───────────────────────────────────────────────────
      runApp(const KevinApp());
    },
    (Object error, StackTrace stack) {
      _logError(error, stack);
    },
  );
}

/// Initialize core services and register them in a service locator.
///
/// Services are set up here so that they can be injected via [Provider]
/// higher in the widget tree (see [KevinApp]).
Future<void> _initializeServices() async {
  // Placeholder — services (TTS, STT, Gemini client, notification manager,
  // call manager, etc.) will be registered here as their implementations
  // are added by the services worker.
}

/// Centralized error logger.
///
/// In debug mode, errors are printed to the console.
/// In release mode, forward to your crash-reporting backend.
void _logError(Object error, StackTrace? stack) {
  if (kDebugMode) {
    debugPrint('══════════════════════════════════════════');
    debugPrint('Kevin — Unhandled Error');
    debugPrint('$error');
    if (stack != null) debugPrint('$stack');
    debugPrint('══════════════════════════════════════════');
  }
  // TODO: Forward to Crashlytics / Sentry in production.
}
