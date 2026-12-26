import 'package:metalift_mobile/modules/engineer/survey_checkin/model.dart';
import 'package:metalift_mobile/modules/shared/role_feature_controller.dart';

/// Điều phối endpoint và validation API cho feature engineer/survey_checkin.
class EngineerSurveyCheckinController extends RoleFeatureController {
  /// Tạo controller từ workflow API dùng chung.
  EngineerSurveyCheckinController({required super.api});

  @override
  Set<String> get readEndpointKeys => const {
    'engineer.visit.schedule.detail',
    'engineer.site.visit.detail',
    'engineer.site.location.read',
  };

  @override
  Set<String> get writeEndpointKeys => const {
    'engineer.site.visit.create',
    'engineer.location.check.create',
    'engineer.site.location.update',
    'engineer.site.condition.update',
  };

  /// Tải data đã unwrap và tạo state của module.
  @override
  Future<EngineerSurveyCheckinModel> loadFeature(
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
      return EngineerSurveyCheckinModel(data: data, records: rows(data));
    } catch (error) {
      return EngineerSurveyCheckinModel(error: error.toString());
    }
  }

  /// Gửi command của module và trả state đã chuẩn hóa cho UI.
  Future<EngineerSurveyCheckinModel> submitModel(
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
      return EngineerSurveyCheckinModel(
        data: response,
        records: rows(response),
      );
    } catch (error) {
      return EngineerSurveyCheckinModel(error: error.toString());
    }
  }
}
