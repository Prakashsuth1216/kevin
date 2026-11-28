import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

// ─── Route names (use these for programmatic navigation) ────────────────────
abstract final class KevinRoutes {
  static const String home = 'home';
  static const String callHistory = 'call_history';
  static const String callDetail = 'call_detail';
  static const String settings = 'settings';
  static const String onboarding = 'onboarding';
}

// ─── Route paths ────────────────────────────────────────────────────────────
abstract final class KevinPaths {
  static const String home = '/';
  static const String callHistory = '/history';
  static const String callDetail = '/history/:id';
  static const String settings = '/settings';
  static const String onboarding = '/onboarding';
}

/// Creates the application-level [GoRouter].
///
/// Call this once and pass it to [MaterialApp.router] via `routerConfig`.
GoRouter createRouter({String? initialLocation}) {
  return GoRouter(
    initialLocation: initialLocation ?? KevinPaths.home,
    debugLogDiagnostics: true,
    routes: <RouteBase>[
      // ── Home (Dashboard) ─────────────────────────────────────────────
      GoRoute(
        path: KevinPaths.home,
        name: KevinRoutes.home,
        builder: (BuildContext context, GoRouterState state) {
          // TODO: Replace with HomeScreen from screens worker.
          return const _PlaceholderScreen(title: 'Kevin — Home');
        },
      ),

      // ── Call History ─────────────────────────────────────────────────
      GoRoute(
        path: KevinPaths.callHistory,
        name: KevinRoutes.callHistory,
        builder: (BuildContext context, GoRouterState state) {
          return const _PlaceholderScreen(title: 'Call History');
        },
        routes: <RouteBase>[
          // ── Call Detail (nested) ───────────────────────────────────
          GoRoute(
            path: ':id',
            name: KevinRoutes.callDetail,
            builder: (BuildContext context, GoRouterState state) {
              final callId = state.pathParameters['id'] ?? '';
              return _PlaceholderScreen(title: 'Call Detail — $callId');
            },
          ),
        ],
      ),

      // ── Settings ─────────────────────────────────────────────────────
      GoRoute(
        path: KevinPaths.settings,
        name: KevinRoutes.settings,
        builder: (BuildContext context, GoRouterState state) {
          return const _PlaceholderScreen(title: 'Settings');
        },
      ),

      // ── Onboarding ───────────────────────────────────────────────────
      GoRoute(
        path: KevinPaths.onboarding,
        name: KevinRoutes.onboarding,
        builder: (BuildContext context, GoRouterState state) {
          return const _PlaceholderScreen(title: 'Onboarding');
        },
      ),
    ],

    // ── Error / 404 ──────────────────────────────────────────────────────
    errorBuilder: (BuildContext context, GoRouterState state) {
      return Scaffold(
        appBar: AppBar(title: const Text('Page Not Found')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text(
                '404 — "${state.uri}" not found',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: () => context.goNamed(KevinRoutes.home),
                icon: const Icon(Icons.home),
                label: const Text('Go Home'),
              ),
            ],
          ),
        ),
      );
    },
  );
}

// ─── Placeholder screen (replaced once screens worker delivers real UIs) ────
class _PlaceholderScreen extends StatelessWidget {
  const _PlaceholderScreen({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Text(
          title,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
      ),
    );
  }
}
