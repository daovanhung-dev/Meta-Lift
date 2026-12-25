import 'package:metalift_mobile/modules/sale/contract_confirmation/model.dart';
import 'package:metalift_mobile/modules/shared/role_feature_controller.dart';

/// Điều phối endpoint và validation API cho feature sale/contract_confirmation.
class SaleContractConfirmationController extends RoleFeatureController {
  /// Tạo controller từ workflow API dùng chung.
  SaleContractConfirmationController({required super.api});

  @override
  Set<String> get readEndpointKeys => const {'sale.signing.record.detail'};

  @override
  Set<String> get writeEndpointKeys => const {
    'sale.signing.photo',
    'sale.signing.confirm',
  };

  /// Tải data đã unwrap và tạo state của module.
  @override
  Future<SaleContractConfirmationModel> loadFeature(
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
      return SaleContractConfirmationModel(data: data, records: rows(data));
    } catch (error) {
      return SaleContractConfirmationModel(error: error.toString());
    }
  }

  /// Gửi command của module và trả state đã chuẩn hóa cho UI.
  Future<SaleContractConfirmationModel> submitModel(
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
      return SaleContractConfirmationModel(
        data: response,
        records: rows(response),
      );
    } catch (error) {
      return SaleContractConfirmationModel(error: error.toString());
    }
  }
}
