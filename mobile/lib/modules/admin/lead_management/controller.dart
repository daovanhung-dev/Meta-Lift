import 'package:metalift_mobile/modules/admin/lead_management/model.dart';
import 'package:metalift_mobile/modules/shared/role_feature_controller.dart';

/// Điều phối endpoint và validation API cho feature admin/lead_management.
class AdminLeadManagementController extends RoleFeatureController {
  /// Tạo controller từ workflow API dùng chung.
  AdminLeadManagementController({required super.api});

  /// Tải danh sách Sale dùng trong form phân công.
  Future<List<Map<String, Object?>>> loadSales() async => rows(
    await read(
      'admin.sales',
      queryParameters: const {'page': 1, 'pageSize': 100},
    ),
  );

  /// Tải danh sách yêu cầu tự đăng ký của khách hàng chờ duyệt hoặc đã xử lý.
  Future<List<Map<String, Object?>>> loadCustomerRegistrations() async => rows(
    await read(
      'admin.customer.registrations',
      queryParameters: const {'page': 1, 'pageSize': 100},
    ),
  );

  /// Duyệt yêu cầu tự đăng ký kèm phân công Sale hoặc từ chối kèm lý do.
  Future<Map<String, Object?>> decideCustomerRegistration({
    required String registrationId,
    required String decision,
    String? saleId,
    String? reason,
  }) async {
    final data = <String, Object?>{
      'decision': decision,
      if (saleId != null && saleId.isNotEmpty) 'saleId': saleId,
      if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
    };
    final response = await submit(
      'admin.customer.registration.decision',
      pathParameters: {'registrationId': registrationId},
      data: data,
      idempotent: true,
    );
    return response is Map
        ? {
            for (final entry in response.entries)
              entry.key.toString(): entry.value,
          }
        : const {};
  }

  /// Gửi nhiều dòng Lead mới và trả kết quả riêng cho từng dòng.
  Future<Map<String, Object?>> importRows(
    List<Map<String, Object?>> rows,
  ) async {
    final response = await submit(
      'admin.leads.bulk',
      data: {'rows': rows},
      idempotent: true,
    );
    return response is Map
        ? {
            for (final entry in response.entries)
              entry.key.toString(): entry.value,
          }
        : const {};
  }

  /// Giao các Lead chưa phân công cho cùng một Sale.
  Future<Map<String, Object?>> assignLeads({
    required List<String> leadIds,
    required String saleId,
  }) async {
    final response = await submit(
      'admin.leads.assign',
      data: {'leadIds': leadIds, 'saleId': saleId},
      idempotent: true,
    );
    return response is Map
        ? {
            for (final entry in response.entries)
              entry.key.toString(): entry.value,
          }
        : const {};
  }

  @override
  Future<AdminLeadManagementModel> loadFeature(
    String endpointKey, {
    Map<String, String> pathParameters = const {},
    Map<String, Object?>? queryParameters,
  }) async {
    try {
      final data = await read(
        endpointKey,
        pathParameters: pathParameters,
        queryParameters: queryParameters,
      );
      return AdminLeadManagementModel(data: data, records: rows(data));
    } catch (error) {
      return AdminLeadManagementModel(error: error.toString());
    }
  }

  @override
  Set<String> get readEndpointKeys => const {
    'admin.leads',
    'admin.sales',
    'admin.customer.registrations',
  };

  @override
  Set<String> get writeEndpointKeys => const {
    'admin.leads.bulk',
    'admin.leads.assign',
    'admin.customer.registration.decision',
  };
}
