import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';

import 'routes.dart';
import 'theme.dart';

/// Root widget for the Kevin AI Call Assistant.
///
/// Sets up [MultiProvider] for dependency injection, theming and routing.
class KevinApp extends StatefulWidget {
  const KevinApp({super.key});

  @override
  State<KevinApp> createState() => _KevinAppState();
}

class _KevinAppState extends State<KevinApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = createRouter();
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // ── Settings ───────────────────────────────────────────────────
        /// Exposes the Hive settings box so descendants can read / write
        /// user preferences reactively.
        Provider<Box>(
          create: (_) => Hive.box('settings'),
        ),

        // ── Theme Mode ─────────────────────────────────────────────────
        /// Controls dark / light mode. Defaults to system setting.
        ChangeNotifierProvider<ThemeModeNotifier>(
          create: (_) => ThemeModeNotifier(),
        ),

        // Additional providers (CallHistoryProvider, GeminiService,
        // TtsService, SttService, etc.) will be added here by the
        // services and state-management workers.
      ],
      child: Consumer<ThemeModeNotifier>(
        builder: (context, themeModeNotifier, _) {
          return MaterialApp.router(
            title: 'Kevin',
            debugShowCheckedModeBanner: false,

            // ── Theming ────────────────────────────────────────────────
            theme: KevinTheme.light,
            darkTheme: KevinTheme.dark,
            themeMode: themeModeNotifier.mode,

            // ── Routing ────────────────────────────────────────────────
            routerConfig: _router,
          );
        },
      ),
    );
  }
}

/// A simple [ChangeNotifier] that persists the user's theme preference
/// in the Hive `settings` box.
class ThemeModeNotifier extends ChangeNotifier {
  static const _key = 'theme_mode';

  ThemeModeNotifier() {
    final box = Hive.box('settings');
    final stored = box.get(_key, defaultValue: 'system') as String;
    _mode = _parse(stored);
  }

  ThemeMode _mode = ThemeMode.system;
  ThemeMode get mode => _mode;

  set mode(ThemeMode value) {
    if (_mode == value) return;
    _mode = value;
    Hive.box('settings').put(_key, value.name);
    notifyListeners();
  }

  ThemeMode _parse(String value) {
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }
}
