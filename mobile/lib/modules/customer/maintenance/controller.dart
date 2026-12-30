import 'package:metalift_mobile/modules/customer/maintenance/model.dart';
import 'package:metalift_mobile/modules/shared/role_feature_controller.dart';

/// Điều phối endpoint và validation API cho feature customer/maintenance.
class CustomerMaintenanceController extends RoleFeatureController {
  /// Tạo controller từ workflow API dùng chung.
  CustomerMaintenanceController({required super.api});

  @override
  Set<String> get readEndpointKeys => const {
    'guest.project.detail',
    'guest.projects',
    'guest.maintenance',
    'guest.maintenance.detail',
  };

  @override
  Set<String> get writeEndpointKeys => const {'guest.maintenance.feedback'};

  /// Tải data đã unwrap và tạo state của module.
  @override
  Future<CustomerMaintenanceModel> loadFeature(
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
      return CustomerMaintenanceModel(data: data, records: rows(data));
    } catch (error) {
      return CustomerMaintenanceModel(error: error.toString());
    }
  }

  /// Gửi command của module và trả state đã chuẩn hóa cho UI.
  Future<CustomerMaintenanceModel> submitModel(
    String endpointKey, {
    Map<String, String> pathParameters = const {},
    Map<String, Object?>? queryParameters,
    Object? data,
  }) async {
    try {
      final response = await submit(
        endpointKey,
        pathParameters: pathParameters,
        queryParameters: queryParameters,
        data: data,
      );
      return CustomerMaintenanceModel(data: response, records: rows(response));
    } catch (error) {
      return CustomerMaintenanceModel(error: error.toString());
    }
  }
}
