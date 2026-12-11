import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:metalift_mobile/features/health/presentation/foundation_home_screen.dart';

/// Named route paths for Meta Lift mobile navigation.
abstract final class AppRoutes {
  static const String home = '/';
}

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.home,
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.home,
        name: 'foundation_home',
        builder: (BuildContext context, GoRouterState state) {
          return const FoundationHomeScreen();
        },
      ),
    ],
  );
});
