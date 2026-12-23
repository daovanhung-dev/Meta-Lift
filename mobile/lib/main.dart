import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/core/database.dart';
import 'package:metalift_mobile/core/query_database/auth.dart';
import 'package:metalift_mobile/core/service_api.dart';
import 'package:metalift_mobile/features/auth/login/login_controller.dart';
import 'package:metalift_mobile/services/metalift_backend/post_auth_login_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_auth_refresh_api.dart';
import 'package:metalift_mobile/features/auth/login/login_screen.dart';

Future<void> main() async {
  // Đảm bảo Flutter khởi tạo đầy đủ trước khi chạy ứng dụng.
  WidgetsFlutterBinding.ensureInitialized();

  // Nạp cấu hình được đóng gói trong asset trước khi khởi tạo Setting.
  await dotenv.load(fileName: '.env');
  // Tạo một instance cấu hình dùng chung từ .env và constant của ứng dụng.
  final setting = Setting();
  final database = await AppDatabase.open(setting: setting);
  final rawServiceApi = ServiceApi(setting: setting);
  final loginController = LoginController(
    loginApi: PostAuthLoginApi(serviceApi: rawServiceApi, setting: setting),
    refreshApi: PostAuthRefreshApi(serviceApi: rawServiceApi, setting: setting),
    authTokensQuery: AuthTokensQuery(database),
  );

  // Khởi chạy ứng dụng.
  runApp(
    MetaLiftApp(
      setting: setting,
      database: database,
      serviceApi: rawServiceApi,
      loginController: loginController,
    ),
  );
}

// Widget gốc của toàn bộ ứng dụng.
class MetaLiftApp extends StatefulWidget {
  const MetaLiftApp({
    required this.setting,
    required this.database,
    required this.serviceApi,
    required this.loginController,
    super.key,
  });

  final Setting setting;
  final AppDatabase database;
  final ServiceApi serviceApi;
  final LoginController loginController;

  @override
  State<MetaLiftApp> createState() => _MetaLiftAppState();
}

class _MetaLiftAppState extends State<MetaLiftApp> {
  @override
  void dispose() {
    widget.serviceApi.close();
    unawaited(widget.database.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // Tắt chữ DEBUG ở góc màn hình.
      debugShowCheckedModeBanner: false,

      // Tên ứng dụng.
      title: widget.setting.strings.appName,

      // Cấu hình giao diện chung.
      theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto'),

      // Màn hình đầu tiên khi mở ứng dụng.
      home: LoginScreen(
        setting: widget.setting,
        controller: widget.loginController,
      ),
    );
  }
}
