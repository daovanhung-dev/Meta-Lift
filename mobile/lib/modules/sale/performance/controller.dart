import 'package:metalift_mobile/modules/sale/performance/model.dart';
import 'package:metalift_mobile/modules/shared/role_feature_controller.dart';

/// Điều phối endpoint và validation API cho feature sale/performance.
class SalePerformanceController extends RoleFeatureController {
  /// Tạo controller từ workflow API dùng chung.
  SalePerformanceController({required super.api});

  @override
  Set<String> get readEndpointKeys => const {'sale.overview'};

  @override
  Set<String> get writeEndpointKeys => const {};

  /// Tải data đã unwrap và tạo state của module.
  @override
  Future<SalePerformanceModel> loadFeature(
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
      return SalePerformanceModel(data: data, records: rows(data));
    } catch (error) {
      return SalePerformanceModel(error: error.toString());
    }
  }

  /// Gửi command của module và trả state đã chuẩn hóa cho UI.
  Future<SalePerformanceModel> submitModel(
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
      return SalePerformanceModel(data: response, records: rows(response));
    } catch (error) {
      return SalePerformanceModel(error: error.toString());
    }
  }
}
