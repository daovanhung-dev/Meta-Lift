import 'package:metalift_mobile/modules/sale/lead_intake/model.dart';
import 'package:metalift_mobile/modules/shared/role_feature_controller.dart';

/// Điều phối endpoint và validation API cho feature sale/lead_intake.
class SaleLeadIntakeController extends RoleFeatureController {
  /// Tạo controller từ workflow API dùng chung.
  SaleLeadIntakeController({required super.api});

  @override
  Set<String> get readEndpointKeys => const {};

  @override
  Set<String> get writeEndpointKeys => const {'sale.lead.create'};

  /// Tải data đã unwrap và tạo state của module.
  @override
  Future<SaleLeadIntakeModel> loadFeature(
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
      return SaleLeadIntakeModel(data: data, records: rows(data));
    } catch (error) {
      return SaleLeadIntakeModel(error: error.toString());
    }
  }

  /// Gửi command của module và trả state đã chuẩn hóa cho UI.
  Future<SaleLeadIntakeModel> submitModel(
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
      return SaleLeadIntakeModel(data: response, records: rows(response));
    } catch (error) {
      return SaleLeadIntakeModel(error: error.toString());
    }
  }
}
