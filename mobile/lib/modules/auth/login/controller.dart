import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show VoidCallback, kIsWeb;
import 'package:metalift_mobile/core/query_database/auth.dart';
import 'package:metalift_mobile/core/service_api.dart';
import 'package:metalift_mobile/modules/auth/login/model.dart';
import 'package:metalift_mobile/modules/auth/login/web_auth_lock_stub.dart'
    if (dart.library.js_interop) 'package:metalift_mobile/modules/auth/login/web_auth_lock_web.dart';
import 'package:metalift_mobile/services/metalift_backend/post_auth_first_password_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_auth_login_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_auth_refresh_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_auth_web_logout_api.dart';

/// Lỗi nghiệp vụ đăng nhập có nội dung an toàn để hiển thị.
class AuthException implements Exception {
  /// Tạo lỗi từ dữ liệu API hoặc dữ liệu form không hợp lệ.
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Điều phối API auth, xử lý response RAW và quản lý phiên đăng nhập.
class LoginController implements AuthTokenSession {
  /// Tạo controller từ API service, query token mobile và logout Web.
  LoginController({
    required this.loginApi,
    required this.refreshApi,
    required this.firstPasswordApi,
    required this.authTokensQuery,
    this.webLogoutApi,
  });

  final PostAuthLoginApi loginApi;
  final PostAuthRefreshApi refreshApi;
  final PostAuthFirstPasswordApi firstPasswordApi;
  final PostAuthWebLogoutApi? webLogoutApi;
  String? _ticket;

  Future<LoginResult> changePassword(LoginModel data) async {
    final ticket = _ticket;
    if (ticket == null) throw const AuthException('Vui lòng đăng nhập lại.');
    try {
      _readResponseData(
        await firstPasswordApi.call(
          data: {'changeTicket': ticket, 'newPassword': data.password},
        ),
      );
      _ticket = null;
      return await login(data);
    } on DioException catch (error) {
      throw AuthException(
        _errorMessage(
          error.response?.data,
          hasResponse: error.response != null,
        ),
      );
    }
  }

  final AuthTokensQuery authTokensQuery;

  TokenPair? _tokens;
  String? _webAccessToken;
  bool _rememberSession = false;
  Future<void>? _loadFuture;
  Future<String?>? _refreshFuture;
  VoidCallback? _onSessionExpired;

  /// Gắn callback xử lý khi phiên hết hạn không thể làm mới.
  void setSessionExpiredHandler(VoidCallback? callback) {
    _onSessionExpired = callback;
  }

  /// Thông báo cho app chuyển về màn hình đăng nhập khi phiên hết hạn.
  @override
  void notifySessionExpired() {
    _onSessionExpired?.call();
  }

  /// Kiểm tra dữ liệu form trước khi gửi request đăng nhập.
  String? checkLogin(LoginModel data) {
    if (data.identifier.isEmpty) {
      return 'Vui lòng nhập số điện thoại hoặc tên đăng nhập';
    }
    if (data.password.isEmpty) {
      return 'Vui lòng nhập mật khẩu';
    }
    return null;
  }

  /// Gửi request, xử lý data RAW và trả kết quả đã chuẩn hóa cho screen.
  Future<LoginResult> login(LoginModel data) async {
    await _ensureLoaded();
    final validationError = checkLogin(data);
    if (validationError != null) {
      throw AuthException(validationError);
    }

    try {
      final rawData = await loginApi.call(
        data: {
          ...data.toJson(),
          if (kIsWeb) 'rememberLogin': data.rememberLogin,
        },
      );
      final responseData = _readResponseData(rawData);
      if (responseData['mustChangePassword'] == true) {
        await clearSession();
        _ticket = _requiredString(responseData, 'changeTicket');
        throw const FirstLoginRequired();
      }
      final tokens = kIsWeb ? null : _readTokens(responseData);
      final accessToken = kIsWeb
          ? _requiredString(responseData, 'accessToken')
          : tokens!.accessToken;
      final userData = _asMap(responseData['user']);
      final user = AuthUser(
        id: _requiredString(userData, 'id'),
        displayName: _requiredString(userData, 'displayName'),
        role: _requiredString(userData, 'role'),
      );

      _tokens = tokens;
      _webAccessToken = kIsWeb ? accessToken : null;
      _rememberSession = data.rememberLogin;
      var persistenceWarning = false;
      if (!kIsWeb && data.rememberLogin) {
        try {
          await authTokensQuery.saveTokens(tokens!);
        } catch (_) {
          _rememberSession = false;
          persistenceWarning = true;
          await _clearPersistedTokens();
        }
      } else if (!kIsWeb) {
        persistenceWarning = !await _clearPersistedTokens();
      }

      return LoginResult(
        tokens: tokens,
        user: user,
        persistenceWarning: persistenceWarning,
      );
    } on DioException catch (error) {
      throw AuthException(
        _errorMessage(
          error.response?.data,
          hasResponse: error.response != null,
        ),
      );
    }
  }

  /// Trả access token hiện tại, khôi phục phiên SQLite khi cần.
  @override
  Future<String?> currentAccessToken() async {
    await _ensureLoaded();
    return kIsWeb ? _webAccessToken : _tokens?.accessToken;
  }

  /// Làm mới token một lần dùng chung cho các request nhận 401 đồng thời.
  @override
  Future<String?> refreshAccessToken() async {
    await _ensureLoaded();
    if (kIsWeb) {
      final activeRefresh = _refreshFuture;
      if (activeRefresh != null) return activeRefresh;
      final refreshOperation = withWebAuthLock(_performWebRefresh);
      _refreshFuture = refreshOperation;
      try {
        return await refreshOperation;
      } finally {
        if (identical(_refreshFuture, refreshOperation)) _refreshFuture = null;
      }
    }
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
    _webAccessToken = null;
    _rememberSession = false;
    _loadFuture = Future<void>.value();
    if (kIsWeb) {
      final logoutApi = webLogoutApi;
      if (logoutApi != null) {
        try {
          await logoutApi.call(data: const {});
        } on DioException {
          // Access token đã bị xóa; cookie hết hạn ở server hoặc lần sau sẽ bị từ chối.
        }
      }
      return;
    }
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
      final refreshWasRejected =
          error is DioException && error.response?.statusCode == 401;
      if (refreshWasRejected || error is AuthException) {
        try {
          await clearSession();
        } catch (_) {
          // Token trong bộ nhớ đã bị xóa; lần khởi động sau thử xóa row cũ.
        }
        return null;
      }
      // Lỗi mạng/server tạm thời không làm mất phiên đã ghi nhớ trên thiết bị.
      rethrow;
    }
  }

  /// Làm mới cookie Web rồi giữ access token mới chỉ trong RAM của tab.
  Future<String?> _performWebRefresh() async {
    try {
      final rawData = await refreshApi.call(data: const {});
      final data = _readResponseData(rawData);
      final token = _requiredString(data, 'accessToken');
      _webAccessToken = token;
      return token;
    } catch (error) {
      final rejected =
          error is DioException && error.response?.statusCode == 401;
      if (rejected || error is AuthException) {
        _webAccessToken = null;
        return null;
      }
      rethrow;
    }
  }

  /// Nạp token đã ghi nhớ đúng một lần cho mỗi controller.
  Future<void> _ensureLoaded() {
    final activeLoad = _loadFuture;
    if (activeLoad != null) return activeLoad;
    final loadOperation = _loadStoredTokens();
    _loadFuture = loadOperation;
    return loadOperation.catchError((Object error, StackTrace stackTrace) {
      if (identical(_loadFuture, loadOperation)) _loadFuture = null;
      Error.throwWithStackTrace(error, stackTrace);
    });
  }

  /// Khôi phục phiên hiện tại từ bảng SQLite local.
  Future<void> _loadStoredTokens() async {
    if (kIsWeb) {
      try {
        await withWebAuthLock(_performWebRefresh);
      } on DioException catch (error) {
        if (error.response?.statusCode != 401) rethrow;
        _webAccessToken = null;
      }
      return;
    }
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
      throw AuthException(_errorMessage(rawData, hasResponse: true));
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
  String _errorMessage(Object? rawData, {required bool hasResponse}) {
    if (!hasResponse) {
      return 'Không kết nối được máy chủ. Kiểm tra mạng rồi thử lại.';
    }
    try {
      final envelope = _asMap(rawData);
      final message = envelope['message'];
      if (message is String && message.isNotEmpty) {
        return message;
      }
    } on AuthException {
      return 'Dịch vụ đăng nhập phản hồi không hợp lệ. Vui lòng thử lại.';
    }
    return 'Không thể đăng nhập. Vui lòng kiểm tra thông tin và thử lại.';
  }
}

class FirstLoginRequired implements Exception {
  const FirstLoginRequired();
}
