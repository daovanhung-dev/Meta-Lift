import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/core/service_api.dart';

/// Callback giữ metadata FCM để app mở đúng mục sau khi xác thực session.
typedef PushOpenHandler = void Function(Map<String, String> data);

@pragma('vm:entry-point')
Future<void> handleAndroidPushInBackground(RemoteMessage message) async {}

/// Quản lý đăng ký FCM Android sau đăng nhập và notification tap.
class AndroidPushNotifications {
  AndroidPushNotifications({required this.setting, required this.serviceApi});

  final Setting setting;
  final ServiceApi serviceApi;
  StreamSubscription<String>? _tokenRefreshSubscription;
  StreamSubscription<RemoteMessage>? _messageOpenedSubscription;
  PushOpenHandler? _openHandler;
  bool _initialized = false;
  Map<String, String>? _pendingOpenData;
  bool _sessionActive = false;
  String? _activeRole;

  static const _apiKey = String.fromEnvironment('METALIFT_FIREBASE_API_KEY');
  static const _appId = String.fromEnvironment('METALIFT_FIREBASE_APP_ID');
  static const _senderId = String.fromEnvironment(
    'METALIFT_FIREBASE_MESSAGING_SENDER_ID',
  );
  static const _projectId = String.fromEnvironment(
    'METALIFT_FIREBASE_PROJECT_ID',
  );

  bool get _configured =>
      _apiKey.isNotEmpty &&
      _appId.isNotEmpty &&
      _senderId.isNotEmpty &&
      _projectId.isNotEmpty;

  /// Khởi tạo Firebase chỉ trên Android khi các giá trị từ Firebase đã có.
  Future<void> initialize() async {
    if (kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android ||
        !_configured) {
      return;
    }
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: const FirebaseOptions(
            apiKey: _apiKey,
            appId: _appId,
            messagingSenderId: _senderId,
            projectId: _projectId,
          ),
        );
      }
      FirebaseMessaging.onBackgroundMessage(handleAndroidPushInBackground);
      _messageOpenedSubscription = FirebaseMessaging.onMessageOpenedApp.listen(
        (message) => _handleOpened(message.data),
      );
      final initialMessage = await FirebaseMessaging.instance
          .getInitialMessage();
      if (initialMessage != null) _handleOpened(initialMessage.data);
      _tokenRefreshSubscription = FirebaseMessaging
          .instance
          .onTokenRefresh // ignore: deprecated_member_use
          .listen((token) {
            if (_sessionActive) unawaited(_registerToken(token));
          });
      _initialized = true;
    } catch (_) {
      _initialized = false;
      if (kDebugMode) debugPrint('Meta Lift push chưa khởi tạo được.');
    }
  }

  /// Cài callback mở inbox sau khi nhận notification từ khay Android.
  void setOpenHandler(PushOpenHandler callback) {
    _openHandler = callback;
  }

  /// Phát lại lần chạm push xảy ra trước khi router gắn callback.
  Future<void> deliverPendingOpen() async {
    final data = _pendingOpenData;
    if (data == null) return;
    _pendingOpenData = null;
    _openHandler?.call(data);
  }

  /// Xin quyền notification và đồng bộ token cho role vừa đăng nhập.
  Future<void> registerForRole(String role) async {
    if (!_initialized) return;
    _activeRole = role.toUpperCase();
    _sessionActive = true;
    try {
      final permission = await FirebaseMessaging.instance.requestPermission();
      if (!const {
        AuthorizationStatus.authorized,
        AuthorizationStatus.provisional,
      }.contains(permission.authorizationStatus)) {
        _sessionActive = false;
        _activeRole = null;
        return;
      }
      final token = await FirebaseMessaging.instance
          .getToken(); // ignore: deprecated_member_use
      if (token != null && token.isNotEmpty) await _registerToken(token);
    } catch (_) {
      if (kDebugMode) debugPrint('Meta Lift chưa đăng ký được push token.');
    }
  }

  /// Gỡ token FCM trước khi app xóa phiên đăng nhập hiện tại.
  Future<void> unregisterCurrentSession() async {
    if (!_initialized || !_sessionActive) return;
    _sessionActive = false;
    try {
      final token = await FirebaseMessaging.instance
          .getToken(); // ignore: deprecated_member_use
      if (token != null && token.isNotEmpty) {
        await serviceApi.delete(
          server: 'metalift',
          path: setting.metaLiftApi.authPushDevices,
          data: {'token': token, 'platform': 'ANDROID'},
        );
      }
    } catch (_) {
      if (kDebugMode) debugPrint('Meta Lift chưa gỡ được push token.');
    } finally {
      _activeRole = null;
    }
  }

  /// Đăng ký token hiện tại mà không ghi token vào log hoặc storage phía app.
  Future<void> _registerToken(String token) async {
    if (!_sessionActive || _activeRole == null) return;
    try {
      await serviceApi.post(
        server: 'metalift',
        path: setting.metaLiftApi.authPushDevices,
        data: {'token': token, 'platform': 'ANDROID'},
      );
    } catch (_) {
      if (kDebugMode) debugPrint('Meta Lift chưa đồng bộ được push token.');
    }
  }

  /// Lưu hoặc phát sự kiện khi notification mở app từ background/terminated.
  void _handleOpened(Map<String, dynamic> rawData) {
    final data = <String, String>{
      for (final entry in rawData.entries)
        if (entry.value is String) entry.key: entry.value as String,
    };
    final handler = _openHandler;
    if (handler == null) {
      _pendingOpenData = data;
      return;
    }
    handler(data);
  }

  /// Hủy listener Android khi app root bị dispose.
  Future<void> dispose() async {
    await _tokenRefreshSubscription?.cancel();
    await _messageOpenedSubscription?.cancel();
  }
}
