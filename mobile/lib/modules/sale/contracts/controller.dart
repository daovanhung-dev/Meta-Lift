import 'package:metalift_mobile/modules/sale/contracts/model.dart';
import 'package:metalift_mobile/modules/shared/role_feature_controller.dart';

/// Điều phối endpoint và validation API cho feature sale/contracts.
class SaleContractsController extends RoleFeatureController {
  /// Tạo controller từ workflow API dùng chung.
  SaleContractsController({required super.api});

  @override
  Set<String> get readEndpointKeys => const {
    'sale.contract.requests',
    'sale.contract.request.detail',
    'sale.signing.records',
  };

  @override
  Set<String> get writeEndpointKeys => const {
    'sale.contract.request.resubmit',
    'sale.signing.record.create',
  };

  /// Tải data đã unwrap và tạo state của module.
  @override
  Future<SaleContractsModel> loadFeature(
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
      return SaleContractsModel(data: data, records: rows(data));
    } catch (error) {
      return SaleContractsModel(error: error.toString());
    }
  }

  /// Gửi command của module và trả state đã chuẩn hóa cho UI.
  Future<SaleContractsModel> submitModel(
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
      return SaleContractsModel(data: response, records: rows(response));
    } catch (error) {
      return SaleContractsModel(error: error.toString());
    }
  }
}
