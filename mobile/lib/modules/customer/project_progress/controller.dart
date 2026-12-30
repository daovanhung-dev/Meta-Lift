import 'package:metalift_mobile/modules/customer/project_progress/model.dart';
import 'package:metalift_mobile/modules/shared/role_feature_controller.dart';

/// Điều phối endpoint và validation API cho feature customer/project_progress.
class CustomerProjectProgressController extends RoleFeatureController {
  /// Tạo controller từ workflow API dùng chung.
  CustomerProjectProgressController({required super.api});

  @override
  Set<String> get readEndpointKeys => const {
    'guest.project.progress',
    'guest.projects',
    'guest.address',
    'guest.visit.schedules',
  };

  @override
  Set<String> get writeEndpointKeys => const {'guest.address.decision'};

  /// Tải data đã unwrap và tạo state của module.
  @override
  Future<CustomerProjectProgressModel> loadFeature(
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
      return CustomerProjectProgressModel(data: data, records: rows(data));
    } catch (error) {
      return CustomerProjectProgressModel(error: error.toString());
    }
  }

  /// Gửi command của module và trả state đã chuẩn hóa cho UI.
  Future<CustomerProjectProgressModel> submitModel(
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
      return CustomerProjectProgressModel(
        data: response,
        records: rows(response),
      );
    } catch (error) {
      return CustomerProjectProgressModel(error: error.toString());
    }
  }
}
