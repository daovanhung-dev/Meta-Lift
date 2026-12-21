import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:metalift_mobile/app/app.dart';
import 'package:metalift_mobile/core/config/app_config.dart';
import 'package:metalift_mobile/core/database/app_database.dart';

/// Điểm bắt đầu của app: chuẩn bị Flutter, cấu hình, SQLite rồi mở giao diện.
Future<void> main() async {
<<<<<<< HEAD
  // Chuẩn bị Flutter để có thể sử dụng các plugin như SQLite.
=======
>>>>>>> 44f67b6 (feat(mobile): build app codebase)
  WidgetsFlutterBinding.ensureInitialized();
  // Đọc domain API và thiết lập môi trường trước khi khởi tạo các service.
  final config = AppConfig.fromEnvironment();
  // Chờ SQLite sẵn sàng để các repository dùng chung một kết nối.
  final database = await AppDatabase.open();

  // Cung cấp cấu hình và database đã mở cho các lớp sử dụng Riverpod.
  runApp(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(config),
        appDatabaseProvider.overrideWithValue(database),
      ],
      child: const MetaLiftApp(),
    ),
  );
}
