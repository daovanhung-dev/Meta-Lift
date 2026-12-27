import 'package:metalift_mobile/modules/engineer/maintenance_execution/model.dart';
import 'package:metalift_mobile/modules/shared/role_feature_controller.dart';

/// Điều phối endpoint và validation API cho feature engineer/maintenance_execution.
class EngineerMaintenanceExecutionController extends RoleFeatureController {
  /// Tạo controller từ workflow API dùng chung.
  EngineerMaintenanceExecutionController({required super.api});

  @override
  Set<String> get readEndpointKeys => const {
    'engineer.service.schedule.detail',
  };

  @override
  Set<String> get writeEndpointKeys => const {
    'engineer.service.checkin',
    'engineer.service.complete',
    'engineer.service.reschedule',
    'workflow.evidence.upload',
  };

  /// Tải data đã unwrap và tạo state của module.
  @override
  Future<EngineerMaintenanceExecutionModel> loadFeature(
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
      return EngineerMaintenanceExecutionModel(data: data, records: rows(data));
    } catch (error) {
      return EngineerMaintenanceExecutionModel(error: error.toString());
    }
  }

  /// Gửi command của module và trả state đã chuẩn hóa cho UI.
  Future<EngineerMaintenanceExecutionModel> submitModel(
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
      return EngineerMaintenanceExecutionModel(
        data: response,
        records: rows(response),
      );
    } catch (error) {
      return EngineerMaintenanceExecutionModel(error: error.toString());
    }
  }
}
