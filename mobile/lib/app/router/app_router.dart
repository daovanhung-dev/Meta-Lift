import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:metalift_mobile/features/auth/presentation/login_screen.dart';
import 'package:metalift_mobile/features/health/presentation/foundation_home_screen.dart';

/// Các đường dẫn màn hình dùng khi điều hướng trong ứng dụng.
abstract final class AppRoutes {
  static const String login = '/login';
  static const String health = '/health';
}

/// Cấu hình màn hình khởi đầu và ánh xạ mỗi đường dẫn đến widget tương ứng.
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
