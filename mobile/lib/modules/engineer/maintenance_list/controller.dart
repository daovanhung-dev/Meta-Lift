import 'package:metalift_mobile/modules/engineer/maintenance_list/model.dart';
import 'package:metalift_mobile/modules/shared/role_feature_controller.dart';

/// Điều phối endpoint và validation API cho feature engineer/maintenance_list.
class EngineerMaintenanceListController extends RoleFeatureController {
  /// Tạo controller từ workflow API dùng chung.
  EngineerMaintenanceListController({required super.api});

  @override
  Set<String> get readEndpointKeys => const {'engineer.service.schedules'};

  @override
  Set<String> get writeEndpointKeys => const {};

  /// Tải data đã unwrap và tạo state của module.
  @override
  Future<EngineerMaintenanceListModel> loadFeature(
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
      return EngineerMaintenanceListModel(data: data, records: rows(data));
    } catch (error) {
      return EngineerMaintenanceListModel(error: error.toString());
    }
  }

  /// Gửi command của module và trả state đã chuẩn hóa cho UI.
  Future<EngineerMaintenanceListModel> submitModel(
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
      return EngineerMaintenanceListModel(
        data: response,
        records: rows(response),
      );
    } catch (error) {
      return EngineerMaintenanceListModel(error: error.toString());
    }
  }
}
