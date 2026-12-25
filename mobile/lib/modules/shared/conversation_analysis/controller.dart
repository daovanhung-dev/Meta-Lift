import 'package:metalift_mobile/modules/shared/conversation_analysis/model.dart';
import 'package:metalift_mobile/modules/shared/role_feature_controller.dart';

/// Điều phối endpoint và validation API cho feature shared/conversation_analysis.
class SharedConversationAnalysisController extends RoleFeatureController {
  /// Tạo controller từ workflow API dùng chung.
  SharedConversationAnalysisController({required super.api});

  @override
  Set<String> get readEndpointKeys => const {
    'sale.lead.care',
    'sale.lead.insights',
  };

  @override
  Set<String> get writeEndpointKeys => const {};

  /// Tải data đã unwrap và tạo state của module.
  @override
  Future<SharedConversationAnalysisModel> loadFeature(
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
      return SharedConversationAnalysisModel(data: data, records: rows(data));
    } catch (error) {
      return SharedConversationAnalysisModel(error: error.toString());
    }
  }

  /// Gửi command của module và trả state đã chuẩn hóa cho UI.
  Future<SharedConversationAnalysisModel> submitModel(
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
      return SharedConversationAnalysisModel(
        data: response,
        records: rows(response),
      );
    } catch (error) {
      return SharedConversationAnalysisModel(error: error.toString());
    }
  }
}
