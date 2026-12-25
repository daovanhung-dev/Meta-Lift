import 'package:metalift_mobile/modules/sale/customers/model.dart';
import 'package:metalift_mobile/modules/shared/role_feature_controller.dart';

/// Điều phối endpoint và validation API cho feature sale/customers.
class SaleCustomersController extends RoleFeatureController {
  /// Tạo controller từ workflow API dùng chung.
  SaleCustomersController({required super.api});

  @override
  Set<String> get readEndpointKeys => const {'sale.leads'};

  @override
  Set<String> get writeEndpointKeys => const {};

  /// Tải data đã unwrap và tạo state của module.
  @override
  Future<SaleCustomersModel> loadFeature(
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
      return SaleCustomersModel(data: data, records: rows(data));
    } catch (error) {
      return SaleCustomersModel(error: error.toString());
    }
  }

  /// Gửi command của module và trả state đã chuẩn hóa cho UI.
  Future<SaleCustomersModel> submitModel(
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
      return SaleCustomersModel(data: response, records: rows(response));
    } catch (error) {
      return SaleCustomersModel(error: error.toString());
    }
  }
}
