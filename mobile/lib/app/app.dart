import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:metalift_mobile/app/router/app_router.dart';
import 'package:metalift_mobile/app/theme/app_theme.dart';

/// Widget gốc kết nối theme và router để hiển thị các màn hình của app.
class MetaLiftApp extends ConsumerWidget {
  const MetaLiftApp({super.key});

  /// Khởi tạo MaterialApp với router dùng chung và theme Meta Lift.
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
