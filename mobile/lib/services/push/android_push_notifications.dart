import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/core/database.dart';
import 'package:metalift_mobile/core/service_api.dart';
import 'package:metalift_mobile/modules/admin/notifications/controller.dart';
import 'package:metalift_mobile/modules/auth/init.dart';
import 'package:metalift_mobile/modules/shared/init.dart';
import 'package:metalift_mobile/modules/shared/notifications/controller.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_notifications_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_notification_read_api.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

/// Hàm tải hộp thư của role hiện được API xác thực.
typedef RoleNotificationLoader = Future<List<Map<String, Object?>>> Function(
  String role,
);

const String _notificationTaskName = 'metalift.notification.poll';
const String _notificationTaskUniqueName =
    'metalift.notification.poll.periodic';
const String _backgroundRoleKey = 'metalift.notification.role';
const String _backgroundUserKey = 'metalift.notification.user';

/// Quản lý hộp thư, thông báo cục bộ Android và đồng bộ nền từ Dev3.
class AndroidPushNotifications extends WidgetsBindingObserver {
  /// Tạo dịch vụ từ bộ đọc thông báo theo role.
  AndroidPushNotifications({
    required this.notificationLoader,
    FlutterLocalNotificationsPlugin? localNotifications,
    Workmanager? workmanager,
  }) : _localNotifications =
           localNotifications ?? FlutterLocalNotificationsPlugin(),
       _workmanager = workmanager ?? Workmanager();

  /// Nạp thông báo qua controller nghiệp vụ đã xác minh role.
  final RoleNotificationLoader notificationLoader;

  final FlutterLocalNotificationsPlugin _localNotifications;
  final Workmanager _workmanager;
  Timer? _foregroundTimer;
  PushOpenHandler? _openHandler;
  Map<String, String>? _pendingOpenData;
  String? _activeRole;
  String? _activeUserId;
  bool _initialized = false;
  bool _notificationPermissionGranted = false;
  bool _polling = false;

  /// Khởi tạo khay thông báo và bộ lập lịch nền của Android.
  Future<void> initialize() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    await _localNotifications.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('meta_lift_launcher'),
      ),
      onDidReceiveNotificationResponse: _handleNotificationResponse,
    );
    final launchDetails = await _localNotifications
        .getNotificationAppLaunchDetails();
    if (launchDetails?.didNotificationLaunchApp ?? false) {
      _handlePayload(launchDetails?.notificationResponse?.payload);
    }
    await _workmanager.initialize(notificationBackgroundDispatcher);
    _initialized = true;
    WidgetsBinding.instance.addObserver(this);
  }

  /// Gắn điều hướng của app sau khi composition root tạo router.
  void setOpenHandler(PushOpenHandler callback) {
    _openHandler = callback;
  }

  /// Chuyển tiếp lần chạm thông báo xảy ra trước khi router sẵn sàng.
  Future<void> deliverPendingOpen() async {
    final data = _pendingOpenData;
    if (data == null) return;
    _pendingOpenData = null;
    _openHandler?.call(data);
  }

  /// Lưu role hiện hành, xin quyền và bật kiểm tra foreground cùng nền.
  Future<void> registerForRole(String role, String userId) async {
    if (!_initialized ||
        kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android ||
        userId.trim().isEmpty) {
      return;
    }
    final normalizedRole = _normalizeRole(role);
    if (!const {
      'ADMIN',
      'SALE',
      'TECHNICIAN',
      'CUSTOMER',
    }.contains(normalizedRole)) {
      return;
    }
    _activeRole = normalizedRole;
    _activeUserId = userId;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_backgroundRoleKey, normalizedRole);
    await preferences.setString(_backgroundUserKey, userId);

    final androidNotifications = _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final permission = await androidNotifications
        ?.requestNotificationsPermission();
    final enabled = await androidNotifications?.areNotificationsEnabled();
    _notificationPermissionGranted = permission != false && enabled != false;
    if (!_notificationPermissionGranted) {
      _foregroundTimer?.cancel();
      _foregroundTimer = null;
      return;
    }

    await _workmanager.registerPeriodicTask(
      _notificationTaskUniqueName,
      _notificationTaskName,
      frequency: const Duration(minutes: 15),
      constraints: Constraints(networkType: NetworkType.connected),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    );
    _startForegroundPolling();
  }

  /// Hủy đồng bộ của phiên hiện tại trước khi xóa access token.
  Future<void> unregisterCurrentSession() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    _foregroundTimer?.cancel();
    _foregroundTimer = null;
    _activeRole = null;
    _activeUserId = null;
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_backgroundRoleKey);
    await preferences.remove(_backgroundUserKey);
    await _workmanager.cancelByUniqueName(_notificationTaskUniqueName);
  }

  /// Dừng poll foreground khi app rời màn hình và bắt kịp khi quay lại.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startForegroundPolling();
      unawaited(_pollNow());
      return;
    }
    _foregroundTimer?.cancel();
    _foregroundTimer = null;
  }

  /// Dừng tài nguyên app-scoped khi root widget bị loại khỏi cây.
  Future<void> dispose() async {
    WidgetsBinding.instance.removeObserver(this);
    _foregroundTimer?.cancel();
    _foregroundTimer = null;
  }

  void _startForegroundPolling() {
    if (!_initialized ||
        !_notificationPermissionGranted ||
        _activeRole == null ||
        _activeUserId == null ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed ||
        _foregroundTimer != null) {
      return;
    }
    unawaited(_pollNow());
    _foregroundTimer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => unawaited(_pollNow()),
    );
  }

  Future<void> _pollNow() async {
    final role = _activeRole;
    final userId = _activeUserId;
    if (!_notificationPermissionGranted ||
        role == null ||
        userId == null ||
        _polling) {
      return;
    }
    _polling = true;
    try {
      final rows = await notificationLoader(role);
      await _deliverRows(
        localNotifications: _localNotifications,
        preferences: await SharedPreferences.getInstance(),
        role: role,
        userId: userId,
        rows: rows,
      );
    } catch (_) {
      // Mất mạng và lỗi tạm thời được thử lại ở lần poll kế tiếp.
    } finally {
      _polling = false;
    }
  }

  void _handleNotificationResponse(NotificationResponse response) {
    _handlePayload(response.payload);
  }

  void _handlePayload(String? rawPayload) {
    if (rawPayload == null || rawPayload.isEmpty) return;
    try {
      final decoded = jsonDecode(rawPayload);
      if (decoded is! Map) return;
      final data = <String, String>{
        for (final entry in decoded.entries)
          if (entry.value is String)
            entry.key.toString(): entry.value as String,
      };
      final handler = _openHandler;
      if (handler == null) {
        _pendingOpenData = data;
      } else {
        handler(data);
      }
    } on FormatException {
      // Payload hỏng không được phép làm gián đoạn khởi động ứng dụng.
    }
  }
}

/// Chạy poll nền 15 phút một lần theo lịch do Android quyết định.
@pragma('vm:entry-point')
void notificationBackgroundDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    if (task != _notificationTaskName) return true;
    try {
      return await _pollNotificationsInBackground();
    } catch (_) {
      return false;
    }
  });
}

Future<bool> _pollNotificationsInBackground() async {
  WidgetsFlutterBinding.ensureInitialized();
  ui.DartPluginRegistrant.ensureInitialized();
  await dotenv.load(fileName: '.env');
  const qaApiBaseUrl = String.fromEnvironment('METALIFT_QA_API_BASE_URL');
  const overrideApiBaseUrl = String.fromEnvironment('API_BASE_URL');
  final environment = Setting.resolveEnvironmentForBuild(
    environment: dotenv.env,
    isReleaseBuild: kReleaseMode,
    qaApiBaseUrl: qaApiBaseUrl,
    overrideApiBaseUrl: overrideApiBaseUrl,
  );
  final setting = Setting(environment: environment);
  final preferences = await SharedPreferences.getInstance();
  final role = _normalizeRole(preferences.getString(_backgroundRoleKey) ?? '');
  final userId = preferences.getString(_backgroundUserKey);
  if (role.isEmpty || userId == null || userId.isEmpty) return true;

  // Isolate nền dùng kết nối riêng để finally.close() không đóng DB của UI chính.
  final database = await AppDatabase.open(
    setting: setting,
    singleInstance: false,
  );
  final authServiceApi = ServiceApi(setting: setting);
  final auth = AuthModule(
    authServiceApi: authServiceApi,
    database: database,
    setting: setting,
  );
  final serviceApi = ServiceApi(setting: setting, authSession: auth.login);
  try {
    if (await auth.login.currentAccessToken() == null) return true;
    final shared = SharedModule(serviceApi: serviceApi, setting: setting);
    final adminNotifications = AdminNotificationsController(
      notificationsApi: GetAdminNotificationsApi(
        serviceApi: serviceApi,
        setting: setting,
      ),
      notificationReadApi: PostAdminNotificationReadApi(
        serviceApi: serviceApi,
        setting: setting,
      ),
    );
    final rows = await _loadNotificationsForRole(
      role,
      shared.notifications,
      adminNotifications,
    );
    final localNotifications = FlutterLocalNotificationsPlugin();
    await localNotifications.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('meta_lift_launcher'),
      ),
    );
    final androidNotifications = localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (await androidNotifications?.areNotificationsEnabled() == false) {
      return true;
    }
    await _deliverRows(
      localNotifications: localNotifications,
      preferences: preferences,
      role: role,
      userId: userId,
      rows: rows,
    );
    return true;
  } finally {
    serviceApi.close();
    authServiceApi.close();
    await database.close();
  }
}

Future<List<Map<String, Object?>>> _loadNotificationsForRole(
  String role,
  SharedNotificationsController sharedNotifications,
  AdminNotificationsController adminNotifications,
) async {
  if (role == 'ADMIN') {
    final rows = await adminNotifications.loadNotifications();
    return rows
        .map(
          (notification) => <String, Object?>{
            'notificationId': notification.notificationId,
            'kind': notification.kind,
            'message': notification.message,
            'createdAt': notification.createdAt,
            'readAt': notification.isRead
                ? (notification.createdAt ?? 'read')
                : null,
            'referenceType': notification.relatedEntityType,
            'referenceId': notification.relatedEntityId,
          },
        )
        .toList(growable: false);
  }
  final result = await sharedNotifications.loadNotifications(role);
  if (result.error != null) throw StateError('Không tải được hộp thư.');
  return result.notifications;
}

Future<void> _deliverRows({
  required FlutterLocalNotificationsPlugin localNotifications,
  required SharedPreferences preferences,
  required String role,
  required String userId,
  required List<Map<String, Object?>> rows,
}) async {
  final key = _deliveredIdsKey(role, userId);
  final deliveredIds = <String>{...preferences.getStringList(key) ?? const []};
  var changed = false;
  for (final row in rows.take(20)) {
    final notificationId = _rowString(row, 'notificationId', 'id');
    if (notificationId.isEmpty || _isRead(row)) continue;
    if (!deliveredIds.add(notificationId)) continue;
    final message = _rowString(row, 'message', 'title');
    final kind = _rowString(row, 'kind');
    final payload = jsonEncode({
      'role': role,
      'referenceType': _rowString(row, 'referenceType', 'relatedEntityType'),
      'referenceId': _rowString(row, 'referenceId', 'relatedEntityId'),
    });
    try {
      await localNotifications.show(
        id: _stableNotificationId('$role:$userId:$notificationId'),
        title: kind.isEmpty ? 'Thông báo Meta Lift' : _notificationTitle(kind),
        body: message.isEmpty ? 'Bạn có thông báo mới.' : message,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'metalift_server_notifications',
            'Thông báo Meta Lift',
            channelDescription: 'Cập nhật nghiệp vụ từ máy chủ Meta Lift.',
            importance: Importance.high,
            priority: Priority.high,
            visibility: NotificationVisibility.private,
          ),
        ),
        payload: payload,
      );
      changed = true;
    } catch (_) {
      deliveredIds.remove(notificationId);
    }
  }
  if (changed) {
    while (deliveredIds.length > 500) {
      deliveredIds.remove(deliveredIds.first);
    }
    await preferences.setStringList(key, deliveredIds.toList());
  }
}

String _rowString(
  Map<String, Object?> row,
  String primaryKey, [
  String? fallbackKey,
]) {
  final value =
      row[primaryKey] ?? (fallbackKey == null ? null : row[fallbackKey]);
  return value is String ? value.trim() : '';
}

bool _isRead(Map<String, Object?> row) {
  if (row['isRead'] == true) return true;
  final readAt = row['readAt'];
  return readAt != null && readAt.toString().isNotEmpty;
}

String _notificationTitle(String kind) {
  final words = kind.toLowerCase().split('_').where((word) => word.isNotEmpty);
  return words
      .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
      .join(' ');
}

String _normalizeRole(String role) {
  final normalized = role.trim().toUpperCase();
  return normalized == 'ENGINEER' ? 'TECHNICIAN' : normalized;
}

String _deliveredIdsKey(String role, String userId) =>
    'metalift.notification.delivered.$role.$userId';

int _stableNotificationId(String value) {
  var hash = 0x811c9dc5;
  for (final codeUnit in value.codeUnits) {
    hash ^= codeUnit;
    hash = (hash * 0x01000193) & 0x7fffffff;
  }
  return hash == 0 ? 1 : hash;
}

/// Lưu tap trước khi router được gắn để mở đúng hồ sơ sau xác thực.
typedef PushOpenHandler = void Function(Map<String, String> data);
