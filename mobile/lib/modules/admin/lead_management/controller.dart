import 'package:metalift_mobile/modules/admin/lead_management/model.dart';
import 'package:metalift_mobile/modules/shared/role_feature_controller.dart';

/// Điều phối endpoint và validation API cho feature admin/lead_management.
class AdminLeadManagementController extends RoleFeatureController {
  /// Tạo controller từ workflow API dùng chung.
  AdminLeadManagementController({required super.api});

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
  Set<String> get readEndpointKeys => const {'admin.leads'};

  @override
  Set<String> get writeEndpointKeys => const {};
}
