import 'package:metalift_mobile/modules/common/profile/model.dart';
import 'package:metalift_mobile/modules/shared/role_feature_controller.dart';

/// Điều phối endpoint và validation API cho feature common/profile.
class CommonProfileController extends RoleFeatureController {
  /// Tạo controller từ workflow API dùng chung.
  CommonProfileController({required super.api});

  @override
  Set<String> get readEndpointKeys => const {
    'admin.session',
    'sale.session',
    'engineer.session',
    'guest.session',
  };

  @override
  Set<String> get writeEndpointKeys => const {};

  /// Tải data đã unwrap và tạo state của module.
  @override
  Future<CommonProfileModel> loadFeature(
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
      return CommonProfileModel(data: data, records: rows(data));
    } catch (error) {
      return CommonProfileModel(error: error.toString());
    }
  }

  /// Gửi command của module và trả state đã chuẩn hóa cho UI.
  Future<CommonProfileModel> submitModel(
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
      return CommonProfileModel(data: response, records: rows(response));
    } catch (error) {
      return CommonProfileModel(error: error.toString());
    }
  }
}
