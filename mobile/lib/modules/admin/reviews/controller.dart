import 'package:metalift_mobile/modules/admin/shared/controller_support.dart';
import 'package:metalift_mobile/modules/admin/shared/model.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_location_review_detail_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_location_reviews_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_schedule_change_request_detail_api.dart';
import 'package:metalift_mobile/services/metalift_backend/get_admin_schedule_change_requests_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_location_review_decision_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_maintenance_checkin_review_api.dart';
import 'package:metalift_mobile/services/metalift_backend/post_admin_schedule_change_decision_api.dart';

/// Điều phối duyệt ngoại lệ vị trí GPS và yêu cầu đổi/hủy lịch khảo sát.
class AdminReviewsController extends AdminControllerSupport {
  /// Khởi tạo controller từ các endpoint AD14–AD19 và duyệt check-in bảo trì.
  AdminReviewsController({
    required this.locationReviewsApi,
    required this.locationReviewDetailApi,
    required this.locationReviewDecisionApi,
    required this.scheduleChangeRequestsApi,
    required this.scheduleChangeRequestDetailApi,
    required this.scheduleChangeDecisionApi,
    required this.maintenanceCheckinReviewApi,
  });

  final GetAdminLocationReviewsApi locationReviewsApi;
  final GetAdminLocationReviewDetailApi locationReviewDetailApi;
  final PostAdminLocationReviewDecisionApi locationReviewDecisionApi;
  final GetAdminScheduleChangeRequestsApi scheduleChangeRequestsApi;
  final GetAdminScheduleChangeRequestDetailApi scheduleChangeRequestDetailApi;
  final PostAdminScheduleChangeDecisionApi scheduleChangeDecisionApi;
  final PostAdminMaintenanceCheckinReviewApi maintenanceCheckinReviewApi;

  /// Tải danh sách ngoại lệ vị trí GPS khảo sát (mặc định đang chờ duyệt).
  Future<List<AdminJson>> loadLocationReviews({
    String? reviewStatus = 'PENDING',
  }) async {
    final query = <String, Object?>{'page': 1, 'pageSize': 50};
    if (reviewStatus != null && reviewStatus.isNotEmpty) {
      query['reviewStatus'] = reviewStatus;
    }
    return readList(locationReviewsApi.call(queryParameters: query));
  }

  /// Tải chi tiết bằng chứng vị trí GPS của một buổi khảo sát.
  Future<AdminJson> loadLocationReviewDetail(String siteVisitId) => readData(
    locationReviewDetailApi.call(pathParameters: {'siteVisitId': siteVisitId}),
  );

  /// Gửi quyết định duyệt, ghi đè hoặc từ chối ngoại lệ vị trí GPS.
  Future<AdminJson> decideLocationReview({
    required String siteVisitId,
    required String decision,
    String? reason,
  }) async {
    final trimmed = reason?.trim();
    final payload = <String, Object?>{
      'decision': decision,
      if (trimmed != null && trimmed.isNotEmpty) 'reason': trimmed,
    };
    final operation = 'location-review:$siteVisitId';
    final key = idempotencyKey(operation, payload);
    final result = await readData(
      locationReviewDecisionApi.call(
        pathParameters: {'siteVisitId': siteVisitId},
        data: payload,
        headers: {'Idempotency-Key': key},
      ),
    );
    forgetIdempotencyKey(operation, payload);
    return result;
  }

  /// Tải danh sách yêu cầu đổi hoặc hủy lịch khảo sát.
  Future<List<AdminJson>> loadScheduleChangeRequests({
    String? status = 'PENDING',
  }) async {
    final query = <String, Object?>{'page': 1, 'pageSize': 50};
    if (status != null && status.isNotEmpty) {
      query['status'] = status;
    }
    return readList(scheduleChangeRequestsApi.call(queryParameters: query));
  }

  /// Tải chi tiết một yêu cầu đổi hoặc hủy lịch khảo sát.
  Future<AdminJson> loadScheduleChangeRequestDetail(String requestId) =>
      readData(
        scheduleChangeRequestDetailApi.call(
          pathParameters: {'requestId': requestId},
        ),
      );

  /// Duyệt hoặc từ chối yêu cầu đổi/hủy lịch khảo sát.
  Future<AdminJson> decideScheduleChange({
    required String requestId,
    required String decision,
    String? reason,
    String? replacementScheduledAt,
    String? replacementPurpose,
  }) async {
    final trimmed = reason?.trim();
    final payload = <String, Object?>{
      'decision': decision,
      if (trimmed != null && trimmed.isNotEmpty) 'reason': trimmed,
      if (decision == 'APPROVE' &&
          replacementScheduledAt != null &&
          replacementPurpose != null)
        'replacementSchedule': {
          'scheduledAt': replacementScheduledAt,
          'purpose': replacementPurpose,
        },
    };
    final operation = 'schedule-change:$requestId';
    final key = idempotencyKey(operation, payload);
    final result = await readData(
      scheduleChangeDecisionApi.call(
        pathParameters: {'requestId': requestId},
        data: payload,
        headers: {'Idempotency-Key': key},
      ),
    );
    forgetIdempotencyKey(operation, payload);
    return result;
  }

  /// Duyệt hoặc từ chối ngoại lệ check-in bảo trì có ảnh.
  Future<AdminJson> decideMaintenanceCheckin({
    required String scheduleId,
    required bool approved,
  }) => readData(
    maintenanceCheckinReviewApi.call(
      pathParameters: {'scheduleId': scheduleId},
      queryParameters: {'approved': approved},
    ),
  );
}
