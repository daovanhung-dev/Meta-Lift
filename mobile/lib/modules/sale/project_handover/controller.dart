import 'package:metalift_mobile/modules/sale/project_handover/model.dart';
import 'package:metalift_mobile/modules/shared/role_feature_controller.dart';

/// Điều phối endpoint và validation API cho feature sale/project_handover.
class SaleProjectHandoverController extends RoleFeatureController {
  /// Tạo controller từ workflow API dùng chung.
  SaleProjectHandoverController({required super.api});

  @override
  Set<String> get readEndpointKeys => const {
    'sale.projects',
    'sale.project.detail',
    'sale.project.requests',
    'sale.project.request.detail',
    'sale.project.visit_schedules',
  };

  @override
  Set<String> get writeEndpointKeys => const {
    'sale.owner',
    'sale.project.request.create',
  };

  /// Tải data đã unwrap và tạo state của module.
  @override
  Future<SaleProjectHandoverModel> loadFeature(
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
      return SaleProjectHandoverModel(data: data, records: rows(data));
    } catch (error) {
      return SaleProjectHandoverModel(error: error.toString());
    }
  }

  /// Gửi command của module và trả state đã chuẩn hóa cho UI.
  Future<SaleProjectHandoverModel> submitModel(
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
      return SaleProjectHandoverModel(data: response, records: rows(response));
    } catch (error) {
      return SaleProjectHandoverModel(error: error.toString());
    }
  }
}
