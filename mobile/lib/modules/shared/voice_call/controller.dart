import 'package:metalift_mobile/modules/shared/role_feature_controller.dart';
import 'package:metalift_mobile/modules/shared/voice_call/model.dart';

/// Điều phối endpoint và validation API cho feature shared/voice_call.
class SharedVoiceCallController extends RoleFeatureController {
  /// Tạo controller từ workflow API dùng chung.
  SharedVoiceCallController({required super.api});

  @override
  Set<String> get readEndpointKeys => const {
    'guest.project.technician',
    'sale.lead.detail',
  };

  @override
  Set<String> get writeEndpointKeys => const {};

  /// Tải data đã unwrap và tạo state của module.
  @override
  Future<SharedVoiceCallModel> loadFeature(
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
      return SharedVoiceCallModel(data: data, records: rows(data));
    } catch (error) {
      return SharedVoiceCallModel(error: error.toString());
    }
  }

  /// Gửi command của module và trả state đã chuẩn hóa cho UI.
  Future<SharedVoiceCallModel> submitModel(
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
      return SharedVoiceCallModel(data: response, records: rows(response));
    } catch (error) {
      return SharedVoiceCallModel(error: error.toString());
    }
  }
}
