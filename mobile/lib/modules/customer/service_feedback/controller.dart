import 'package:metalift_mobile/modules/customer/service_feedback/model.dart';
import 'package:metalift_mobile/modules/shared/role_feature_controller.dart';

/// Điều phối endpoint và validation API cho feature customer/service_feedback.
class CustomerServiceFeedbackController extends RoleFeatureController {
  /// Tạo controller từ workflow API dùng chung.
  CustomerServiceFeedbackController({required super.api});

  @override
  Set<String> get readEndpointKeys => const {'guest.site.visit.detail'};

  @override
  Set<String> get writeEndpointKeys => const {'guest.site.visit.feedback'};

  /// Tải data đã unwrap và tạo state của module.
  @override
  Future<CustomerServiceFeedbackModel> loadFeature(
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
      return CustomerServiceFeedbackModel(data: data, records: rows(data));
    } catch (error) {
      return CustomerServiceFeedbackModel(error: error.toString());
    }
  }

  /// Gửi command của module và trả state đã chuẩn hóa cho UI.
  Future<CustomerServiceFeedbackModel> submitModel(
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
      return CustomerServiceFeedbackModel(
        data: response,
        records: rows(response),
      );
    } catch (error) {
      return CustomerServiceFeedbackModel(error: error.toString());
    }
  }
}
