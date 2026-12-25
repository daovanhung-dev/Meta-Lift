import 'package:metalift_mobile/modules/engineer/projects/model.dart';
import 'package:metalift_mobile/modules/shared/role_feature_controller.dart';

/// Điều phối endpoint và validation API cho feature engineer/projects.
class EngineerProjectsController extends RoleFeatureController {
  /// Tạo controller từ workflow API dùng chung.
  EngineerProjectsController({required super.api});

  @override
  Set<String> get readEndpointKeys => const {
    'engineer.projects',
    'engineer.project.detail',
  };

  @override
  Set<String> get writeEndpointKeys => const {};

  /// Tải data đã unwrap và tạo state của module.
  @override
  Future<EngineerProjectsModel> loadFeature(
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
      return EngineerProjectsModel(data: data, records: rows(data));
    } catch (error) {
      return EngineerProjectsModel(error: error.toString());
    }
  }

  /// Gửi command của module và trả state đã chuẩn hóa cho UI.
  Future<EngineerProjectsModel> submitModel(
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
      return EngineerProjectsModel(data: response, records: rows(response));
    } catch (error) {
      return EngineerProjectsModel(error: error.toString());
    }
  }
}
