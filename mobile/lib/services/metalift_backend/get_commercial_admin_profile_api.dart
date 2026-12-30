import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/workflow_operation_api.dart';

/// Đọc hồ sơ pháp nhân và tài khoản nhận tiền.
class GetCommercialAdminProfileApi extends WorkflowOperationApi {
  /// Dựng endpoint đọc hồ sơ công ty.
  GetCommercialAdminProfileApi({
    required super.serviceApi,
    required Setting setting,
  }) : super(path: setting.metaLiftApi.commercialAdminProfile, method: 'GET');
}
