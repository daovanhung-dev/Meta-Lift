import 'package:metalift_mobile/modules/sale/crm_detail/model.dart';
import 'package:metalift_mobile/modules/shared/role_feature_controller.dart';

/// Điều phối endpoint và validation API cho feature sale/crm_detail.
class SaleCrmDetailController extends RoleFeatureController {
  /// Tạo controller từ workflow API dùng chung.
  SaleCrmDetailController({required super.api});

  @override
  Set<String> get readEndpointKeys => const {
    'sale.lead.detail',
    'sale.lead.conversations',
    'sale.conversation.detail',
    'sale.lead.care',
    'sale.lead.follow_ups',
  };

  @override
  Set<String> get writeEndpointKeys => const {
    'sale.conversation.create',
    'sale.contract.request.create',
    'sale.lead.update',
    'sale.lead.follow_up.create',
    'sale.follow_up.update',
  };

  /// Tải data đã unwrap và tạo state của module.
  @override
  Future<SaleCrmDetailModel> loadFeature(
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
      return SaleCrmDetailModel(data: data, records: rows(data));
    } catch (error) {
      return SaleCrmDetailModel(error: error.toString());
    }
  }

  /// Gửi command của module và trả state đã chuẩn hóa cho UI.
  Future<SaleCrmDetailModel> submitModel(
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
      return SaleCrmDetailModel(data: response, records: rows(response));
    } catch (error) {
      return SaleCrmDetailModel(error: error.toString());
    }
  }
}
