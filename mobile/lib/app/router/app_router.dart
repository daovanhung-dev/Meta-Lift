import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/features/auth/presentation/login_screen.dart';
import 'package:metalift_mobile/features/health/presentation/foundation_home_screen.dart';

/// Named route paths for Meta Lift mobile navigation.
abstract final class AppRoutes {
  static const String login = '/login';
  static const String health = '/health';
}

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.login,
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        builder: (BuildContext context, GoRouterState state) {
          return const LoginScreen();
        },
      ),
      GoRoute(
        path: AppRoutes.health,
        name: 'foundation_health',
        builder: (BuildContext context, GoRouterState state) {
          return const FoundationHomeScreen();
        },
      ),
    ],
  );
});
