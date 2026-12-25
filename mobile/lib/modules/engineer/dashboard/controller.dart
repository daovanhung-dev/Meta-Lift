import 'package:metalift_mobile/modules/engineer/dashboard/model.dart';
import 'package:metalift_mobile/modules/shared/role_feature_controller.dart';

/// Điều phối endpoint và validation API cho feature engineer/dashboard.
class EngineerDashboardController extends RoleFeatureController {
  /// Tạo controller từ workflow API dùng chung.
  EngineerDashboardController({required super.api});

  @override
  Set<String> get readEndpointKeys => const {'engineer.overview'};

  @override
  Set<String> get writeEndpointKeys => const {};

  /// Tải data đã unwrap và tạo state của module.
  @override
  Future<EngineerDashboardModel> loadFeature(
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
      return EngineerDashboardModel(data: data, records: rows(data));
    } catch (error) {
      return EngineerDashboardModel(error: error.toString());
    }
  }

  /// Gửi command của module và trả state đã chuẩn hóa cho UI.
  Future<EngineerDashboardModel> submitModel(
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
      return EngineerDashboardModel(data: response, records: rows(response));
    } catch (error) {
      return EngineerDashboardModel(error: error.toString());
    }
  }
}
