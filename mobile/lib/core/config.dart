import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'package:metalift_mobile/core/constants/app_colors.dart';
import 'package:metalift_mobile/core/constants/app_strings.dart';
import 'package:metalift_mobile/core/constants/meta_lift_api.dart';

/// Gom cấu hình môi trường và các giá trị dùng chung của ứng dụng.
class Setting {
  factory Setting({Map<String, String>? environment}) {
    final values = Map<String, String>.unmodifiable(environment ?? dotenv.env);
    final appEnv = _parseAppEnv(_requiredValue(values, 'APP_ENV'));
    final rawBaseUrl = _requiredValue(values, 'API_BASE_URL');
    final apiBaseUrl = _parseBaseUrl(rawBaseUrl);
    final connectTimeout = _parseTimeout(values, 'CONNECT_TIMEOUT_MS');
    final receiveTimeout = _parseTimeout(values, 'RECEIVE_TIMEOUT_MS');

    return Setting._(
      appEnv: appEnv,
      apiBaseUrl: apiBaseUrl,
      databaseName: appEnv == 'production'
          ? 'metalift.db'
          : 'metalift_$appEnv.db',
      connectTimeout: connectTimeout,
      receiveTimeout: receiveTimeout,
      servers: Map<String, Uri>.unmodifiable({'metalift': apiBaseUrl}),
      metaLiftApi: const MetaLiftApi(),
    );
  }

  const Setting._({
    required this.appEnv,
    required this.apiBaseUrl,
    required this.databaseName,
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
  final String databaseName;
  final int databaseVersion = 1;
  final AppColors colors = const AppColors();
  final AppStrings strings = const AppStrings();

  /// Chọn endpoint an toàn theo build mode và hỗ trợ ghi đè domain khi build.
  static Map<String, String> resolveEnvironmentForBuild({
    required Map<String, String> environment,
    required bool isReleaseBuild,
    required String qaApiBaseUrl,
    String overrideApiBaseUrl = '',
    bool isWeb = false,
    Uri? webOrigin,
  }) {
    final resolved = Map<String, String>.of(environment);
    final qaBaseUrl = qaApiBaseUrl.trim();
    final explicitOverride = overrideApiBaseUrl.trim();

    if (isReleaseBuild) {
      if (qaBaseUrl.isNotEmpty) {
        throw const FormatException(
          'Bản release không được cấu hình endpoint QA.',
        );
      }
      if (explicitOverride.isNotEmpty) {
        resolved['API_BASE_URL'] = explicitOverride;
      } else if (isWeb &&
          webOrigin != null &&
          webOrigin.hasAuthority &&
          const {'http', 'https'}.contains(webOrigin.scheme)) {
        final configured = (resolved['API_BASE_URL'] ?? '').trim();
        if (configured.isEmpty || configured.toUpperCase() == 'AUTO') {
          resolved['API_BASE_URL'] = webOrigin.origin;
        }
      }
      return Map<String, String>.unmodifiable(resolved);
    }

    final candidateBaseUrl = qaBaseUrl.isNotEmpty
        ? qaBaseUrl
        : (explicitOverride.isNotEmpty
              ? explicitOverride
              : (resolved['API_BASE_URL'] ?? '').trim());
    if (candidateBaseUrl.isEmpty) {
      throw const FormatException(
        'Bản debug/profile cần METALIFT_QA_API_BASE_URL trỏ tới QA.',
      );
    }

    final uri = Uri.tryParse(candidateBaseUrl);
    final isLocalQa =
        uri != null &&
        uri.scheme == 'http' &&
        const {'127.0.0.1', 'localhost'}.contains(uri.host) &&
        uri.hasPort &&
        uri.port > 0;
    final isDev3Qa =
        uri != null &&
        uri.scheme == 'https' &&
        uri.host == 'metalift.s2w.click' &&
        !uri.hasPort;
    if (uri == null ||
        !uri.hasAuthority ||
        !(isLocalQa || isDev3Qa) ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        (uri.path.isNotEmpty && uri.path != '/')) {
      throw FormatException(
        qaBaseUrl.isEmpty && explicitOverride.isEmpty
            ? 'Bản debug/profile cần METALIFT_QA_API_BASE_URL trỏ tới QA '
                  '(hoặc API_BASE_URL là loopback/Dev3).'
            : 'Bản debug/profile chỉ được dùng QA loopback hoặc HTTPS Dev3.',
      );
    }

    resolved['APP_ENV'] = 'test';
    resolved['API_BASE_URL'] = uri.toString();
    return Map<String, String>.unmodifiable(resolved);
  }

  /// Trả về giá trị môi trường bắt buộc và loại bỏ khoảng trắng thừa.
  static String _requiredValue(Map<String, String> values, String key) {
    final value = values[key]?.trim();
    if (value == null || value.isEmpty) {
      throw FormatException('Thiếu cấu hình $key trong file .env.');
    }
    return value;
  }

  /// Chuẩn hóa tên môi trường dùng để tách dữ liệu SQLite trên thiết bị.
  static String _parseAppEnv(String value) {
    final normalized = value.toLowerCase();
    if (!RegExp(r'^[a-z0-9][a-z0-9_-]{0,31}$').hasMatch(normalized)) {
      throw const FormatException('APP_ENV phải là tên môi trường hợp lệ.');
    }
    return normalized;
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
