import 'package:metalift_mobile/modules/engineer/construction_report/model.dart';
import 'package:metalift_mobile/modules/shared/role_feature_controller.dart';

/// Điều phối endpoint và validation API cho feature engineer/construction_report.
class EngineerConstructionReportController extends RoleFeatureController {
  /// Tạo controller từ workflow API dùng chung.
  EngineerConstructionReportController({required super.api});

  @override
  Set<String> get readEndpointKeys => const {'engineer.site.visit.detail'};

  @override
  Set<String> get writeEndpointKeys => const {
    'engineer.construction.report.create',
  };

  /// Tải data đã unwrap và tạo state của module.
  @override
  Future<EngineerConstructionReportModel> loadFeature(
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
      return EngineerConstructionReportModel(data: data, records: rows(data));
    } catch (error) {
      return EngineerConstructionReportModel(error: error.toString());
    }
  }

  /// Gửi command của module và trả state đã chuẩn hóa cho UI.
  Future<EngineerConstructionReportModel> submitModel(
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
      return EngineerConstructionReportModel(
        data: response,
        records: rows(response),
      );
    } catch (error) {
      return EngineerConstructionReportModel(error: error.toString());
    }
  }
}
