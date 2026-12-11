import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:metalift_mobile/app/router/app_router.dart';
import 'package:metalift_mobile/app/theme/app_theme.dart';

/// Root Flutter widget wiring theme, routing, and Riverpod scope.
class MetaLiftApp extends ConsumerWidget {
  const MetaLiftApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      title: 'Meta Lift',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      routerConfig: router,
    );
  }
}
