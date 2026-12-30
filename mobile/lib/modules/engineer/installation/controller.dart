import 'package:metalift_mobile/modules/engineer/installation/model.dart';
import 'package:metalift_mobile/modules/shared/role_feature_controller.dart';

/// Điều phối endpoint và validation API cho feature engineer/installation.
class EngineerInstallationController extends RoleFeatureController {
  /// Tạo controller từ workflow API dùng chung.
  EngineerInstallationController({required super.api});

  @override
  Set<String> get readEndpointKeys => const {
    'engineer.installation.plan',
    'engineer.project.detail',
  };

  @override
  Set<String> get writeEndpointKeys => const {
    'engineer.installation.agreement.update',
    'engineer.installation.progress.create',
    'engineer.installation.checklist.complete',
    'engineer.installation.milestone.complete',
    'engineer.installation.plan.complete',
    'workflow.evidence.upload',
  };

  /// Tải data đã unwrap và tạo state của module.
  @override
  Future<EngineerInstallationModel> loadFeature(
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
      return EngineerInstallationModel(data: data, records: rows(data));
    } catch (error) {
      return EngineerInstallationModel(error: error.toString());
    }
  }

  /// Gửi command của module và trả state đã chuẩn hóa cho UI.
  Future<EngineerInstallationModel> submitModel(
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
      return EngineerInstallationModel(data: response, records: rows(response));
    } catch (error) {
      return EngineerInstallationModel(error: error.toString());
    }
  }
}
