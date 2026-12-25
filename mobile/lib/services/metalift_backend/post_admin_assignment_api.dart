import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Gửi request POST /api/v1/admin/project-requests/{requestId}/assignments.
class PostAdminAssignmentApi extends MetaliftBackendEndpoint {
  /// Tạo client cho lệnh phân công kỹ thuật.
  PostAdminAssignmentApi({required super.serviceApi, required Setting setting})
    : super(path: setting.metaLiftApi.adminAssignments, method: 'POST');
}
