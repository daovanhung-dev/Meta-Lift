import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/core/database.dart';
import 'package:metalift_mobile/core/service_api.dart';
import 'package:metalift_mobile/features/auth/login/login_controller.dart';
import 'package:metalift_mobile/features/auth/login/login_screen.dart';

Future<void> main() async {
  // Đảm bảo Flutter khởi tạo đầy đủ trước khi chạy ứng dụng.
  WidgetsFlutterBinding.ensureInitialized();

  // Nạp cấu hình được đóng gói trong asset trước khi khởi tạo Setting.
  await dotenv.load(fileName: '.env');
  // Tạo một instance cấu hình dùng chung từ .env và constant của ứng dụng.
  final setting = Setting();
  final database = await AppDatabase.open(setting: setting);

  // Khởi chạy ứng dụng.
  runApp(
    ProviderScope(
      overrides: [
        settingProvider.overrideWithValue(setting),
        appDatabaseProvider.overrideWith((ref) {
          ref.onDispose(() => unawaited(database.close()));
          return database;
        }),
        authTokenSessionProvider.overrideWith(
          (ref) => ref.watch(loginControllerProvider),
        ),
      ],
      child: MetaLiftApp(setting: setting),
    ),
  );
}

// Widget gốc của toàn bộ ứng dụng.
class MetaLiftApp extends StatelessWidget {
  const MetaLiftApp({required this.setting, super.key});

  final Setting setting;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // Tắt chữ DEBUG ở góc màn hình.
      debugShowCheckedModeBanner: false,

      // Tên ứng dụng.
      title: setting.strings.appName,

      // Cấu hình giao diện chung.
      theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto'),

      // Màn hình đầu tiên khi mở ứng dụng.
      home: LoginScreen(setting: setting),
    );
  }
}
