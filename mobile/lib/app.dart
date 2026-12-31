import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/core/database.dart';
import 'package:metalift_mobile/core/router.dart';
import 'package:metalift_mobile/core/service_api.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/admin/admin_models.dart';
import 'package:metalift_mobile/modules/admin/init.dart';
import 'package:metalift_mobile/modules/auth/init.dart';
import 'package:metalift_mobile/modules/auth/login/model.dart';
import 'package:metalift_mobile/modules/common/init.dart';
import 'package:metalift_mobile/modules/customer/init.dart';
import 'package:metalift_mobile/modules/engineer/init.dart';
import 'package:metalift_mobile/modules/sale/init.dart';
import 'package:metalift_mobile/modules/shared/init.dart';
import 'package:metalift_mobile/modules/shared/notifications/notification_routing.dart';
import 'package:metalift_mobile/modules/shared/role_workspace_controller.dart';
import 'package:metalift_mobile/services/push/android_push_notifications.dart';

/// Root widget của Meta Lift, kết nối các module đã được khởi tạo ở `main`.
class MetaLiftApp extends StatefulWidget {
  /// Tạo app từ cấu hình, tài nguyên dùng chung và controller theo module.
  const MetaLiftApp({
    required this.setting,
    required this.database,
    required this.authServiceApi,
    required this.serviceApi,
    required this.admin,
    required this.auth,
    required this.common,
    required this.customer,
    required this.engineer,
    required this.sale,
    required this.shared,
    required this.pushNotifications,
    this.appearancePreferences = const MlAppearancePreferences(),
    this.initialAppearance = const MlAppearanceSettings(),
    this.glassCapabilities = const MlGlassCapabilities.fallback(),
    super.key,
  });

  /// Cấu hình môi trường và chuỗi hiển thị của app.
  final Setting setting;

  /// Database app-scoped được đóng khi widget bị hủy.
  final AppDatabase database;

  /// Client riêng dùng cho đăng nhập và làm mới token.
  final ServiceApi authServiceApi;

  /// Client nghiệp vụ có gắn phiên xác thực.
  final ServiceApi serviceApi;

  /// Controller và API dành cho Admin.
  final AdminModule admin;

  /// Controller đăng nhập và lưu token.
  final AuthModule auth;

  /// Controller dùng chung cho hồ sơ và kích hoạt tài khoản.
  final CommonModule common;

  /// Controller của không gian Khách hàng.
  final CustomerModule customer;

  /// Controller của không gian Kỹ thuật.
  final EngineerModule engineer;

  /// Controller của không gian Sale.
  final SaleModule sale;

  /// API role workflow, session coordinator và controller dùng chung.
  final SharedModule shared;

  /// Đồng bộ hộp thư máy chủ với thông báo cục bộ trên Android.
  final AndroidPushNotifications pushNotifications;

  /// Lưu và đọc cấu hình giao diện Sáng/Tối và chất lượng Liquid Glass.
  final MlAppearancePreferences appearancePreferences;

  /// Snapshot hiển thị đã nạp ở composition root.
  final MlAppearanceSettings initialAppearance;

  /// Năng lực shader Impeller và hồ sơ hiệu năng Liquid Glass của thiết bị.
  final MlGlassCapabilities glassCapabilities;

  /// Tạo state quản lý session và vòng đời router.
  @override
  State<MetaLiftApp> createState() => _MetaLiftAppState();
}

/// Quản lý bootstrap, xác thực và tài nguyên app-scoped.
class _MetaLiftAppState extends State<MetaLiftApp> {
  // Router được tạo một lần; callback đọc snapshot session hiện tại.
  late final GoRouter _router = createMetaLiftRouter(
    MetaLiftRouterDependencies(
      setting: widget.setting,
      auth: widget.auth,
      admin: widget.admin,
      common: widget.common,
      customer: widget.customer,
      engineer: widget.engineer,
      sale: widget.sale,
      shared: widget.shared,
      readState: () => MetaLiftRouterState(
        bootstrapComplete: _bootstrapComplete,
        authorized: _authorized,
        homePath: _homePath,
        adminSession: _session,
        workspaceSession: _workspaceSession,
        loginNotice: _loginNotice,
        bootstrapError: _bootstrapError,
        checkingSession: _checkingSession,
      ),
      onRetryBootstrap: _restoreRememberedSession,
      onUseAnotherAccount: _showLogin,
      onAuthenticated: _acceptLogin,
      onLogout: _logout,
    ),
  );

  /// Phiên Admin đã được API xác minh; null khi app dùng role workspace khác.
  AdminSessionModel? _session;

  /// Phiên Sale, Kỹ thuật hoặc Khách hàng đã được xác minh.
  WorkspaceSession? _workspaceSession;

  /// Thông báo sẽ hiển thị lại trên màn đăng nhập sau bootstrap hoặc login lỗi.
  String? _loginNotice;

  /// Lỗi khôi phục phiên, dùng để hiển thị trạng thái và nút thử lại.
  String? _bootstrapError;

  /// Đã hoàn tất bước khởi động và kiểm tra phiên được lưu trên thiết bị.
  bool _bootstrapComplete = false;

  /// Có session hợp lệ cho một role được ứng dụng hỗ trợ.
  bool _authorized = false;

  /// Đang gọi API để khôi phục session; ngăn gửi yêu cầu trùng lặp.
  bool _checkingSession = false;

  /// Cờ chống xử lý trùng lặp khi nhiều request cùng gặp 401 hết phiên.
  bool _handlingSessionExpiry = false;

  /// Cấu hình giao diện Sáng/Tối và chất lượng Liquid Glass hiện hành.
  late MlAppearanceSettings _appearance = widget.initialAppearance;

  void _updateAppearance(MlAppearanceSettings next) {
    if (!mounted) return;
    setState(() => _appearance = next);
    unawaited(widget.appearancePreferences.save(next));
  }

  /// Route trang chính dựa trên loại session đã xác minh.
  String get _homePath =>
      _session != null ? '/admin' : _workspaceSession?.homePath ?? '/login';

  /// Bắt đầu khôi phục phiên đã lưu khi app khởi chạy.
  @override
  void initState() {
    super.initState();
    widget.auth.login.setSessionExpiredHandler(_handleSessionExpired);
    widget.pushNotifications.setOpenHandler(_onPushOpened);
    unawaited(widget.pushNotifications.deliverPendingOpen());
    unawaited(_restoreRememberedSession());
  }

  /// Đóng router, HTTP clients và database khi app bị loại khỏi cây widget.
  @override
  void dispose() {
    widget.auth.login.setSessionExpiredHandler(null);
    _router.dispose();
    widget.authServiceApi.close();
    widget.serviceApi.close();
    unawaited(widget.database.close());
    unawaited(widget.pushNotifications.dispose());
    super.dispose();
  }

  /// Xác minh token đã lưu với Admin rồi thử các endpoint session role khác.
  Future<void> _restoreRememberedSession() async {
    if (_checkingSession) {
      return;
    }
    setState(() {
      _checkingSession = true;
      _bootstrapError = null;
    });
    try {
      final token = await widget.auth.login.currentAccessToken();
      if (token == null) {
        _completeBootstrap(authorized: false);
        return;
      }
      try {
        final session = await widget.admin.dashboard.loadSession();
        if (!_isSupportedAdmin(session)) {
          await _clearSessionSafely();
          _loginNotice = _unsupportedRoleMessage(
            session.role,
            session.adminScope,
          );
          _completeBootstrap(authorized: false);
          return;
        }
        _session = session;
        _workspaceSession = null;
        _completeBootstrap(authorized: true);
        return;
      } on AdminApiException catch (error) {
        if (error.statusCode == 401) {
          await _clearSessionSafely();
          _loginNotice = 'Phiên đăng nhập đã hết hạn. Hãy đăng nhập lại.';
          _completeBootstrap(authorized: false);
          return;
        }
        if (error.statusCode != 403) rethrow;
      }

      // Admin 403 nghĩa là token có thể thuộc một role khác; thử các session
      // endpoint được mobile hỗ trợ trước khi kết luận phiên không hợp lệ.
      for (final role in const ['SALE', 'TECHNICIAN', 'CUSTOMER']) {
        try {
          _workspaceSession = await widget.shared.roleWorkspace.loadSession(
            role,
          );
          _session = null;
          _completeBootstrap(authorized: true);
          return;
        } on WorkspaceApiException catch (error) {
          if (error.statusCode == 401) {
            await _clearSessionSafely();
            _loginNotice = 'Phiên đăng nhập đã hết hạn. Hãy đăng nhập lại.';
            _completeBootstrap(authorized: false);
            return;
          }
          if (error.statusCode != 403 && error.statusCode != 404) rethrow;
        }
      }
      await _clearSessionSafely();
      _loginNotice =
          'Vai trò tài khoản chưa được hỗ trợ trong ứng dụng mobile.';
      _completeBootstrap(authorized: false);
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _bootstrapError = error.toString();
        _bootstrapComplete = true;
      });
      _router.go('/bootstrap');
    } finally {
      if (mounted) {
        setState(() => _checkingSession = false);
      }
    }
  }

  /// Xác minh role sau login và điều hướng tới workspace tương ứng.
  Future<void> _acceptLogin(LoginResult result) async {
    final role = result.user.role.toUpperCase();
    final isAdmin = role == 'ADMIN';
    if (!isAdmin &&
        role != 'SALE' &&
        role != 'TECHNICIAN' &&
        role != 'ENGINEER' &&
        role != 'CUSTOMER') {
      await _clearSessionSafely();
      if (mounted) {
        setState(() {
          _loginNotice = _unsupportedRoleMessage(role, null);
          _authorized = false;
        });
      }
      _router.go('/login');
      return;
    }
    try {
      String destination;
      if (isAdmin) {
        final session = await widget.admin.dashboard.loadSession();
        if (!_isSupportedAdmin(session)) {
          await _clearSessionSafely();
          _loginNotice = _unsupportedRoleMessage(
            session.role,
            session.adminScope,
          );
          _authorized = false;
          _router.go('/login');
          return;
        }
        _session = session;
        _workspaceSession = null;
        destination = '/admin';
      } else {
        _workspaceSession = await widget.shared.roleWorkspace.loadSession(role);
        _session = null;
        destination = _workspaceSession!.homePath;
      }
      if (mounted) {
        setState(() {
          _loginNotice = null;
          _authorized = true;
        });
      }
      _router.go(destination);
      unawaited(widget.pushNotifications.registerForRole(role, result.user.id));
      _routeAfterPushOpen();
    } catch (error) {
      String notice;
      if (error is AdminApiException &&
          (error.statusCode == 401 || error.statusCode == 403)) {
        await _clearSessionSafely();
        notice = error.statusCode == 403
            ? 'Tài khoản này chưa được hỗ trợ trong ứng dụng Admin.'
            : 'Phiên đăng nhập không hợp lệ. Hãy đăng nhập lại.';
      } else if (error is WorkspaceApiException &&
          (error.statusCode == 401 || error.statusCode == 403)) {
        await _clearSessionSafely();
        notice = error.statusCode == 403
            ? 'Vai trò tài khoản chưa được cấp quyền vào ứng dụng mobile.'
            : 'Phiên đăng nhập không hợp lệ. Hãy đăng nhập lại.';
      } else {
        notice = 'Chưa thể xác minh quyền truy cập. ${error.toString()}';
      }
      if (mounted) {
        setState(() {
          _loginNotice = notice;
          _authorized = false;
        });
      }
      _router.go('/login');
    }
  }

  /// Chỉ chấp nhận Admin toàn cục trong workspace Admin mobile.
  bool _isSupportedAdmin(AdminSessionModel session) =>
      session.role.toUpperCase() == 'ADMIN' &&
      session.adminScope.toUpperCase() == 'GLOBAL';

  /// Tạo thông báo cho role hoặc phạm vi Admin chưa được app hỗ trợ.
  String _unsupportedRoleMessage(String role, String? scope) {
    final roleLabel = role.isEmpty ? 'Tài khoản' : role;
    final scopeLabel = scope == null || scope.isEmpty ? '' : ' ($scope)';
    return '$roleLabel$scopeLabel chưa được hỗ trợ trong ứng dụng này. '
        'Phiên đăng nhập đã được xóa.';
  }

  /// Xóa session an toàn; lỗi SQLite được xử lý ở lần khởi động kế tiếp.
  Future<void> _clearSessionSafely() async {
    try {
      await widget.auth.login.clearSession();
    } catch (_) {
      // Phiên trong bộ nhớ đã bị xóa; SQLite được thử lại ở lần khởi động sau.
    }
  }

  /// Xóa session hiện tại và đưa người dùng về màn đăng nhập.
  Future<void> _logout() async {
    await widget.pushNotifications.unregisterCurrentSession();
    await _clearSessionSafely();
    if (!mounted) {
      return;
    }
    setState(() {
      _session = null;
      _workspaceSession = null;
      _authorized = false;
      _loginNotice = null;
    });
    _router.go('/login');
  }

  /// Hoàn tất bootstrap và điều hướng theo kết quả xác minh session.
  void _completeBootstrap({required bool authorized}) {
    if (!mounted) {
      return;
    }
    setState(() {
      _authorized = authorized;
      _bootstrapComplete = true;
      _bootstrapError = null;
    });
    _router.go(authorized ? _homePath : '/login');
    if (authorized) {
      final role = _session?.role ?? _workspaceSession?.role;
      if (role != null) {
        final userId = _session?.adminId ?? _workspaceSession?.userId ?? '';
        unawaited(widget.pushNotifications.registerForRole(role, userId));
      }
      _routeAfterPushOpen();
    }
  }

  /// Đưa người dùng về màn đăng nhập rõ ràng khi token hết hạn không thể gia hạn.
  void _handleSessionExpired() {
    if (!_authorized || _handlingSessionExpiry || !mounted) {
      return;
    }
    _handlingSessionExpiry = true;
    unawaited(widget.pushNotifications.unregisterCurrentSession());
    unawaited(_clearSessionSafely());
    setState(() {
      _session = null;
      _workspaceSession = null;
      _authorized = false;
      _bootstrapComplete = true;
      _loginNotice = 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.';
    });
    _router.go('/login');
    _handlingSessionExpiry = false;
  }

  /// Hủy trạng thái phiên trong bộ nhớ để dùng tài khoản khác.
  void _showLogin() {
    unawaited(widget.pushNotifications.unregisterCurrentSession());
    setState(() {
      _authorized = false;
      _session = null;
      _workspaceSession = null;
      _bootstrapComplete = true;
      _bootstrapError = null;
    });
    _router.go('/login');
  }

  /// Ghi nhận chạm notification để điều hướng sau khi phiên đã được xác minh.
  void _onPushOpened(Map<String, String> data) {
    if (!_authorized) {
      _pushOpenPendingData = data;
      return;
    }
    _routeToNotificationTarget(data);
  }

  Map<String, String>? _pushOpenPendingData;

  /// Điều hướng push tới inbox thuộc đúng phiên đang mở trên thiết bị.
  void _routeAfterPushOpen() {
    final data = _pushOpenPendingData;
    if (data == null || !_authorized) return;
    _pushOpenPendingData = null;
    _routeToNotificationTarget(data);
  }

  /// Mở hồ sơ từ push khi vai trò trên payload khớp phiên đã xác thực.
  void _routeToNotificationTarget(Map<String, String> data) {
    final rawSessionRole = (_session?.role ?? _workspaceSession?.role ?? '')
        .toUpperCase();
    final sessionRole = rawSessionRole == 'ENGINEER'
        ? 'TECHNICIAN'
        : rawSessionRole;
    final payloadRole = (data['role'] ?? '').toUpperCase();
    if (sessionRole != payloadRole) {
      _routeToNotificationInbox();
      return;
    }
    final target = resolveNotificationTargetRoute(
      role: sessionRole,
      referenceType: data['referenceType'],
      referenceId: data['referenceId'],
    );
    _router.go(target ?? _notificationInboxPath());
  }

  /// Mở inbox thông báo theo role đã được API xác thực.
  void _routeToNotificationInbox() {
    _router.go(_notificationInboxPath());
  }

  /// Trả đường dẫn inbox phù hợp phiên hiện tại khi push không trỏ được hồ sơ.
  String _notificationInboxPath() {
    if (_session != null) return '/admin/notifications';
    final role = _workspaceSession?.role.toUpperCase();
    return role == null ? '/login' : '/shared/notifications?role=$role';
  }

  /// Dựng Material app dùng router và Meta Lift Apple Liquid Glass Design System.
  @override
  Widget build(BuildContext context) => MlDesignScope(
    settings: _appearance,
    capabilities: widget.glassCapabilities,
    onSettingsChanged: _updateAppearance,
    child: MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: widget.setting.strings.appName,
      themeMode: _appearance.themeMode,
      theme: MlThemeFactory.light(),
      darkTheme: MlThemeFactory.dark(),
      highContrastTheme: MlThemeFactory.highContrastLight(),
      highContrastDarkTheme: MlThemeFactory.highContrastDark(),
      routerConfig: _router,
      builder: (context, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final overlayStyle = isDark
            ? SystemUiOverlayStyle.light.copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: Colors.transparent,
                systemNavigationBarDividerColor: Colors.transparent,
                systemNavigationBarIconBrightness: Brightness.light,
              )
            : SystemUiOverlayStyle.dark.copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: Colors.transparent,
                systemNavigationBarDividerColor: Colors.transparent,
                systemNavigationBarIconBrightness: Brightness.dark,
              );
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: overlayStyle,
          child: child ?? const SizedBox.shrink(),
        );
      },
    ),
  );
}
