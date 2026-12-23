import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/core/database.dart';
import 'package:metalift_mobile/core/query_database/auth.dart';
import 'package:metalift_mobile/core/service_api.dart';
import 'package:metalift_mobile/features/auth/login/login_model.dart';
import 'package:metalift_mobile/services/metalift_backend/post_auth_login_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_auth_refresh_api.dart';

/// Thông tin tài khoản đã được xử lý từ response đăng nhập.
class AuthUser {
  /// Tạo mô hình người dùng để giao diện hiển thị.
  const AuthUser({
    required this.id,
    required this.displayName,
    required this.role,
  });

  final String id;
  final String displayName;
  final String role;
}

/// Kết quả đăng nhập đã được controller xử lý từ data RAW.
class LoginResult {
  /// Tạo kết quả đăng nhập cho screen.
  const LoginResult({
    required this.tokens,
    required this.user,
    this.persistenceWarning = false,
  });

  final TokenPair tokens;
  final AuthUser user;
  final bool persistenceWarning;
}

/// Lỗi nghiệp vụ đăng nhập có nội dung an toàn để hiển thị.
class AuthException implements Exception {
  /// Tạo lỗi từ dữ liệu API hoặc dữ liệu form không hợp lệ.
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Điều phối API auth, xử lý response RAW và cung cấp state cho screen.
class LoginController extends ChangeNotifier implements AuthTokenSession {
  /// Tạo controller từ API service và query SQLite đã được inject.
  LoginController({
    required this.loginApi,
    required this.refreshApi,
    required this.authTokensQuery,
  });

  final PostAuthLoginApi loginApi;
  final PostAuthRefreshApi refreshApi;
  final AuthTokensQuery authTokensQuery;

  final TextEditingController identifierController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool hidePassword = true;
  bool rememberLogin = false;
  bool isSubmitting = false;
  TokenPair? _tokens;
  bool _rememberSession = false;
  Future<void>? _loadFuture;
  Future<String?>? _refreshFuture;

  /// Lấy dữ liệu form và đóng gói thành model request.
  LoginModel get loginData => LoginModel(
    identifier: identifierController.text.trim(),
    password: passwordController.text,
    rememberLogin: rememberLogin,
  );

  /// Đổi trạng thái hiển thị mật khẩu để screen dựng lại control.
  void togglePassword() {
    hidePassword = !hidePassword;
    notifyListeners();
  }

  /// Đổi lựa chọn ghi nhớ phiên đăng nhập.
  void toggleRemember(bool? value) {
    rememberLogin = value ?? false;
    notifyListeners();
  }

  /// Kiểm tra các trường bắt buộc trước khi gửi request đăng nhập.
  String? checkLogin() {
    final data = loginData;
    if (data.identifier.isEmpty) {
      return 'Vui lòng nhập số điện thoại hoặc tên đăng nhập';
    }
    if (data.password.isEmpty) {
      return 'Vui lòng nhập mật khẩu';
    }
    return null;
  }

  /// Gửi request, xử lý data RAW và trả kết quả đã chuẩn hóa cho screen.
  Future<LoginResult> login() async {
    await _ensureLoaded();
    final validationError = checkLogin();
    if (validationError != null) {
      throw AuthException(validationError);
    }

    isSubmitting = true;
    notifyListeners();
    try {
      final rawData = await loginApi.call(data: loginData.toJson());
      final responseData = _readResponseData(rawData);
      final tokens = _readTokens(responseData);
      final userData = _asMap(responseData['user']);
      final user = AuthUser(
        id: _requiredString(userData, 'id'),
        displayName: _requiredString(userData, 'displayName'),
        role: _requiredString(userData, 'role'),
      );

      _tokens = tokens;
      _rememberSession = rememberLogin;
      var persistenceWarning = false;
      if (rememberLogin) {
        try {
          await authTokensQuery.saveTokens(tokens);
        } catch (_) {
          _rememberSession = false;
          persistenceWarning = true;
          await _clearPersistedTokens();
        }
      } else {
        persistenceWarning = !await _clearPersistedTokens();
      }

      passwordController.clear();
      return LoginResult(
        tokens: tokens,
        user: user,
        persistenceWarning: persistenceWarning,
      );
    } on DioException catch (error) {
      throw AuthException(_errorMessage(error.response?.data));
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  /// Trả access token hiện tại, khôi phục phiên SQLite khi cần.
  @override
  Future<String?> currentAccessToken() async {
    await _ensureLoaded();
    return _tokens?.accessToken;
  }

  /// Làm mới token một lần dùng chung cho các request nhận 401 đồng thời.
  @override
  Future<String?> refreshAccessToken() async {
    await _ensureLoaded();
    final activeRefresh = _refreshFuture;
    if (activeRefresh != null) {
      return activeRefresh;
    }
    final currentTokens = _tokens;
    if (currentTokens == null) {
      return null;
    }

    final refreshOperation = _performRefresh(currentTokens);
    _refreshFuture = refreshOperation;
    try {
      return await refreshOperation;
    } finally {
      if (identical(_refreshFuture, refreshOperation)) {
        _refreshFuture = null;
      }
    }
  }

  /// Xóa phiên trong bộ nhớ và SQLite khi đăng xuất.
  Future<void> clearSession() async {
    _tokens = null;
    _rememberSession = false;
    _loadFuture = Future<void>.value();
    await authTokensQuery.clearTokens();
  }

  /// Gọi API refresh, xử lý data RAW rồi thay cặp token hiện tại.
  Future<String?> _performRefresh(TokenPair currentTokens) async {
    try {
      final rawData = await refreshApi.call(
        data: {'refreshToken': currentTokens.refreshToken},
      );
      final nextTokens = _readTokens(_readResponseData(rawData));
      _tokens = nextTokens;
      if (_rememberSession) {
        try {
          await authTokensQuery.saveTokens(nextTokens);
        } catch (_) {
          _rememberSession = false;
          await _clearPersistedTokens();
        }
      }
      return nextTokens.accessToken;
    } catch (error) {
      if (error is DioException || error is AuthException) {
        try {
          await clearSession();
        } catch (_) {
          // Token trong bộ nhớ đã bị xóa; lần khởi động sau thử xóa row cũ.
        }
        return null;
      }
      rethrow;
    }
  }

  /// Nạp token đã ghi nhớ đúng một lần cho mỗi controller.
  Future<void> _ensureLoaded() {
    return _loadFuture ??= _loadStoredTokens();
  }

  /// Khôi phục phiên hiện tại từ bảng SQLite local.
  Future<void> _loadStoredTokens() async {
    _tokens = await authTokensQuery.loadTokens();
    _rememberSession = _tokens != null;
  }

  /// Xóa token đã lưu và trả trạng thái thao tác SQLite.
  Future<bool> _clearPersistedTokens() async {
    try {
      await authTokensQuery.clearTokens();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Lấy object data trong envelope response thành map.
  Map<String, Object?> _readResponseData(Object? rawData) {
    final envelope = _asMap(rawData);
    if (envelope['success'] != true) {
      throw AuthException(_errorMessage(rawData));
    }
    return _asMap(envelope['data']);
  }

  /// Đọc cặp token đã được xác thực từ response data.
  TokenPair _readTokens(Map<String, Object?> data) {
    return TokenPair(
      accessToken: _requiredString(data, 'accessToken'),
      refreshToken: _requiredString(data, 'refreshToken'),
    );
  }

  /// Chuyển JSON map động sang kiểu có khóa String.
  Map<String, Object?> _asMap(Object? value) {
    if (value is Map) {
      return {
        for (final entry in value.entries) entry.key.toString(): entry.value,
      };
    }
    throw const AuthException('Phản hồi xác thực không đúng định dạng.');
  }

  /// Đọc một trường chuỗi bắt buộc, không rỗng.
  String _requiredString(Map<String, Object?> data, String key) {
    final value = data[key];
    if (value is String && value.isNotEmpty) {
      return value;
    }
    throw const AuthException('Phản hồi xác thực thiếu dữ liệu phiên.');
  }

  /// Lấy message an toàn từ server hoặc dùng nội dung mặc định.
  String _errorMessage(Object? rawData) {
    try {
      final envelope = _asMap(rawData);
      final message = envelope['message'];
      if (message is String && message.isNotEmpty) {
        return message;
      }
    } on AuthException {
      return 'Không thể đăng nhập. Vui lòng kiểm tra thông tin và thử lại.';
    }
    return 'Không thể kết nối dịch vụ đăng nhập. Vui lòng thử lại.';
  }

  /// Giải phóng text controller khi ProviderScope kết thúc.
  @override
  void dispose() {
    identifierController.dispose();
    passwordController.dispose();
    super.dispose();
  }
}

/// Cung cấp LoginController dùng chung cho screen và auth session.
final loginControllerProvider = Provider<LoginController>((ref) {
  final setting = ref.watch(settingProvider);
  final rawServiceApi = ref.watch(rawServiceApiProvider);
  final database = ref.watch(appDatabaseProvider);
  final controller = LoginController(
    loginApi: PostAuthLoginApi(serviceApi: rawServiceApi, setting: setting),
    refreshApi: PostAuthRefreshApi(serviceApi: rawServiceApi, setting: setting),
    authTokensQuery: AuthTokensQuery(database),
  );
  ref.onDispose(controller.dispose);
  return controller;
});
