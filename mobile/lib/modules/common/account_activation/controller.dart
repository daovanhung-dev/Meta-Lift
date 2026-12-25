import 'package:metalift_mobile/modules/common/account_activation/model.dart';
import 'package:metalift_mobile/modules/shared/role_feature_controller.dart';

/// Điều phối endpoint và validation API cho feature common/account_activation.
class CommonAccountActivationController extends RoleFeatureController {
  /// Tạo controller từ workflow API dùng chung.
  CommonAccountActivationController({required super.api});

  @override
  Set<String> get readEndpointKeys => const {
    'guest.registration.create',
    'guest.registration.verify',
    'guest.registration.resend',
  };

  @override
  Set<String> get writeEndpointKeys => const {
    'guest.registration.create',
    'guest.registration.verify',
    'guest.registration.resend',
  };

  /// Tải data đã unwrap và tạo state của module.
  @override
  Future<CommonAccountActivationModel> loadFeature(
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
      return CommonAccountActivationModel(data: data, records: rows(data));
    } catch (error) {
      return CommonAccountActivationModel(error: error.toString());
    }
  }

  /// Gửi command của module và trả state đã chuẩn hóa cho UI.
  Future<CommonAccountActivationModel> submitModel(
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
      return CommonAccountActivationModel(
        data: response,
        records: rows(response),
      );
    } catch (error) {
      return CommonAccountActivationModel(error: error.toString());
    }
  }
}
