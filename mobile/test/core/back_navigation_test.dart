import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/core/back_navigation.dart';

void main() {
  group('workspace back navigation', () {
    testWidgets('pops a nested screen before handling tab back', (
      tester,
    ) async {
      final router = _createWorkspaceRouter();
      addTearDown(router.dispose);
      await tester.pumpWidget(_routerApp(router));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open detail'));
      await tester.pumpAndSettle();
      expect(find.text('Home detail'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Home screen'), findsOneWidget);
      expect(find.text('Thoát ứng dụng?'), findsNothing);
    });

    testWidgets('walks back through visited tabs in order', (tester) async {
      final router = _createWorkspaceRouter();
      addTearDown(router.dispose);
      await tester.pumpWidget(_routerApp(router));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tab 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tab 2'));
      await tester.pumpAndSettle();
      expect(find.text('Screen 2'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Screen 1'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Home screen'), findsOneWidget);
      expect(find.text('Thoát ứng dụng?'), findsNothing);
    });

    testWidgets('falls back to Home from a tab opened without history', (
      tester,
    ) async {
      final router = _createWorkspaceRouter(initialLocation: '/three');
      addTearDown(router.dispose);
      await tester.pumpWidget(_routerApp(router));
      await tester.pumpAndSettle();
      expect(find.text('Screen 2'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Home screen'), findsOneWidget);
    });

    testWidgets('asks before exiting Home and stays when cancelled', (
      tester,
    ) async {
      final calls = <MethodCall>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          calls.add(call);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      final router = _createWorkspaceRouter();
      addTearDown(router.dispose);
      await tester.pumpWidget(_routerApp(router));
      await tester.pumpAndSettle();

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Thoát ứng dụng?'), findsOneWidget);
      expect(
        calls.any((call) => call.method == 'SystemNavigator.pop'),
        isFalse,
      );

      await tester.tap(find.text('Ở lại'));
      await tester.pumpAndSettle();
      expect(find.text('Home screen'), findsOneWidget);
      expect(
        calls.any((call) => call.method == 'SystemNavigator.pop'),
        isFalse,
      );

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Thoát'));
      await tester.pumpAndSettle();
      expect(calls.map((call) => call.method), contains('SystemNavigator.pop'));
    });
  });

  group('root route back navigation', () {
    testWidgets('asks before leaving Bootstrap without history', (
      tester,
    ) async {
      final router = _createRootRouteRouter('/bootstrap');
      addTearDown(router.dispose);
      await tester.pumpWidget(_routerApp(router));
      await tester.pumpAndSettle();
      expect(find.text('Bootstrap screen'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Thoát ứng dụng?'), findsOneWidget);
    });

    testWidgets('asks before leaving Login without history', (tester) async {
      final router = _createRootRouteRouter('/login');
      addTearDown(router.dispose);
      await tester.pumpWidget(_routerApp(router));
      await tester.pumpAndSettle();
      expect(find.text('Login screen'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Thoát ứng dụng?'), findsOneWidget);
    });

    testWidgets('Guest Chat back returns to Login', (tester) async {
      final router = _createRootRouteRouter('/login');
      addTearDown(router.dispose);
      await tester.pumpWidget(_routerApp(router));
      await tester.pumpAndSettle();
      expect(find.text('Login screen'), findsOneWidget);

      await tester.tap(find.text('Open Guest Chat'));
      await tester.pumpAndSettle();
      expect(find.text('Guest Chat screen'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Login screen'), findsOneWidget);
      expect(find.text('Thoát ứng dụng?'), findsNothing);
    });

    testWidgets('direct Guest Chat route asks before exiting', (tester) async {
      final router = _createRootRouteRouter('/guest-chat');
      addTearDown(router.dispose);
      await tester.pumpWidget(_routerApp(router));
      await tester.pumpAndSettle();
      expect(find.text('Guest Chat screen'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Thoát ứng dụng?'), findsOneWidget);
    });
  });
}

GoRouter _createWorkspaceRouter({String initialLocation = '/home'}) => GoRouter(
  initialLocation: initialLocation,
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) => WorkspaceBackNavigation(
        currentIndex: navigationShell.currentIndex,
        onGoBranch: (index, {required initialLocation}) =>
            navigationShell.goBranch(index, initialLocation: initialLocation),
        currentLocation: state.uri.path,
        branchRootPaths: const ['/home', '/two', '/three'],
        builder: (context, onSelectBranch) => Scaffold(
          body: navigationShell,
          bottomNavigationBar: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (var index = 0; index < 3; index++)
                TextButton(
                  onPressed: () => onSelectBranch(index),
                  child: Text('Tab $index'),
                ),
            ],
          ),
        ),
      ),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/home',
              builder: (context, state) => Column(
                children: [
                  const Text('Home screen'),
                  TextButton(
                    onPressed: () => context.push('/home/detail'),
                    child: const Text('Open detail'),
                  ),
                ],
              ),
              routes: [
                GoRoute(
                  path: 'detail',
                  builder: (context, state) => const Text('Home detail'),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/two',
              builder: (context, state) => const Text('Screen 1'),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/three',
              builder: (context, state) => const Text('Screen 2'),
            ),
          ],
        ),
      ],
    ),
  ],
);

GoRouter _createRootRouteRouter(String initialLocation) => GoRouter(
  initialLocation: initialLocation,
  routes: [
    GoRoute(
      path: '/bootstrap',
      builder: (context, state) =>
          guardRootRouteBack(context, const Text('Bootstrap screen')),
    ),
    GoRoute(
      path: '/login',
      builder: (context, state) => guardRootRouteBack(
        context,
        Column(
          children: [
            const Text('Login screen'),
            TextButton(
              onPressed: () => context.push('/guest-chat'),
              child: const Text('Open Guest Chat'),
            ),
          ],
        ),
      ),
    ),
    GoRoute(
      path: '/guest-chat',
      builder: (context, state) =>
          guardRootRouteBack(context, const Text('Guest Chat screen')),
    ),
  ],
);

Widget _routerApp(GoRouter router) => MaterialApp.router(routerConfig: router);
