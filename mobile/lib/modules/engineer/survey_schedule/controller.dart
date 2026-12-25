import 'package:metalift_mobile/modules/engineer/survey_schedule/model.dart';
import 'package:metalift_mobile/modules/shared/role_feature_controller.dart';

/// Điều phối endpoint và validation API cho feature engineer/survey_schedule.
class EngineerSurveyScheduleController extends RoleFeatureController {
  /// Tạo controller từ workflow API dùng chung.
  EngineerSurveyScheduleController({required super.api});

  @override
  Set<String> get readEndpointKeys => const {
    'engineer.visit.schedules',
    'engineer.visit.schedule.detail',
  };

  @override
  Set<String> get writeEndpointKeys => const {
    'engineer.visit.schedule.create',
    'engineer.visit.schedule.change.request',
  };

  /// Tải data đã unwrap và tạo state của module.
  @override
  Future<EngineerSurveyScheduleModel> loadFeature(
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
      return EngineerSurveyScheduleModel(data: data, records: rows(data));
    } catch (error) {
      return EngineerSurveyScheduleModel(error: error.toString());
    }
  }

  /// Gửi command của module và trả state đã chuẩn hóa cho UI.
  Future<EngineerSurveyScheduleModel> submitModel(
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
      return EngineerSurveyScheduleModel(
        data: response,
        records: rows(response),
      );
    } catch (error) {
      return EngineerSurveyScheduleModel(error: error.toString());
    }
  }
}
