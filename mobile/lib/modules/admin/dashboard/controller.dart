import 'package:metalift_mobile/modules/admin/admin_models.dart';
import 'package:metalift_mobile/modules/admin/shared/controller_support.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_overview_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_session_api.dart';

/// Điều phối session và số liệu tổng quan Admin.
class AdminDashboardController extends AdminControllerSupport {
  /// Gắn các endpoint của dashboard Admin.
  AdminDashboardController({
    required this.sessionApi,
    required this.overviewApi,
  });

  final GetAdminSessionApi sessionApi;
  final GetAdminOverviewApi overviewApi;
  AdminSessionModel? _cachedSession;

  /// Phiên hiện tại đã được xác thực gần nhất.
  AdminSessionModel? get currentSession => _cachedSession;

  /// Đọc phiên Admin hiện tại.
  Future<AdminSessionModel> loadSession() async {
    final data = await readData(sessionApi.call());
    final session = AdminSessionModel.fromJson(data);
    _cachedSession = session;
    return session;
  }

  /// Đọc số liệu tổng quan Admin.
  Future<AdminOverviewModel> loadOverview() async {
    final data = await readData(overviewApi.call());
    return AdminOverviewModel.fromJson(data);
  }
}
