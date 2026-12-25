import 'package:metalift_mobile/modules/customer/dashboard/model.dart';
import 'package:metalift_mobile/modules/shared/role_feature_controller.dart';

/// Điều phối endpoint và validation API cho feature customer/dashboard.
class CustomerDashboardController extends RoleFeatureController {
  /// Tạo controller từ workflow API dùng chung.
  CustomerDashboardController({required super.api});

  @override
  Set<String> get readEndpointKeys => const {'guest.projects'};

  @override
  Set<String> get writeEndpointKeys => const {};

  /// Tải data đã unwrap và tạo state của module.
  @override
  Future<CustomerDashboardModel> loadFeature(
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
      return CustomerDashboardModel(data: data, records: rows(data));
    } catch (error) {
      return CustomerDashboardModel(error: error.toString());
    }
  }

  /// Gửi command của module và trả state đã chuẩn hóa cho UI.
  Future<CustomerDashboardModel> submitModel(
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
      return CustomerDashboardModel(data: response, records: rows(response));
    } catch (error) {
      return CustomerDashboardModel(error: error.toString());
    }
  }
}
