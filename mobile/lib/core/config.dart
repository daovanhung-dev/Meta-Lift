import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:metalift_mobile/core/constants/app_colors.dart';
import 'package:metalift_mobile/core/constants/app_strings.dart';
import 'package:metalift_mobile/core/constants/meta_lift_api.dart';

/// Gom cấu hình môi trường và các giá trị dùng chung của ứng dụng.
class Setting {
  factory Setting({Map<String, String>? environment}) {
    final values = Map<String, String>.unmodifiable(environment ?? dotenv.env);
    final appEnv = _requiredValue(values, 'APP_ENV');
    final apiBaseUrl = _parseBaseUrl(_requiredValue(values, 'API_BASE_URL'));
    final connectTimeout = _parseTimeout(values, 'CONNECT_TIMEOUT_MS');
    final receiveTimeout = _parseTimeout(values, 'RECEIVE_TIMEOUT_MS');

    return Setting._(
      appEnv: appEnv,
      apiBaseUrl: apiBaseUrl,
      connectTimeout: connectTimeout,
      receiveTimeout: receiveTimeout,
      servers: Map<String, Uri>.unmodifiable({'metalift': apiBaseUrl}),
      metaLiftApi: const MetaLiftApi(),
    );
  }

  const Setting._({
    required this.appEnv,
    required this.apiBaseUrl,
    required this.connectTimeout,
    required this.receiveTimeout,
    required this.servers,
    required this.metaLiftApi,
  });

  final String appEnv;
  final Uri apiBaseUrl;
  final Duration connectTimeout;
  final Duration receiveTimeout;
  final Map<String, Uri> servers;
  final MetaLiftApi metaLiftApi;
  final String databaseName = 'metalift.db';
  final int databaseVersion = 1;
  final AppColors colors = const AppColors();
  final AppStrings strings = const AppStrings();

  /// Trả về giá trị môi trường bắt buộc và loại bỏ khoảng trắng thừa.
  static String _requiredValue(Map<String, String> values, String key) {
    final value = values[key]?.trim();
    if (value == null || value.isEmpty) {
      throw FormatException('Thiếu cấu hình $key trong file .env.');
    }
    return value;
  }

  /// Kiểm tra base URL có scheme HTTP(S) và hostname hợp lệ.
  static Uri _parseBaseUrl(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        !const {'http', 'https'}.contains(uri.scheme) ||
        uri.hasQuery ||
        uri.hasFragment) {
      throw const FormatException(
        'API_BASE_URL phải là một URL HTTP(S) hợp lệ.',
      );
    }
    return uri;
  }

  /// Chuyển timeout sang Duration và từ chối giá trị không dương.
  static Duration _parseTimeout(Map<String, String> values, String key) {
    final rawValue = _requiredValue(values, key);
    final milliseconds = int.tryParse(rawValue);
    if (milliseconds == null || milliseconds <= 0) {
      throw FormatException('$key phải là số mili giây nguyên dương.');
    }
    return Duration(milliseconds: milliseconds);
  }
}

/// Cung cấp cùng một cấu hình cho các feature qua Riverpod.
final settingProvider = Provider<Setting>((ref) {
  throw StateError('Setting chưa được nạp khi khởi tạo ứng dụng.');
});
