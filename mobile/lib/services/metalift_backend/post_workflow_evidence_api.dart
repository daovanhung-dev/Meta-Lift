import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/services/metalift_backend/metalift_backend_endpoint.dart';

/// Tải ảnh, chữ ký hoặc minh chứng thuộc một công trình.
class PostWorkflowEvidenceApi extends MetaliftBackendEndpoint {
  /// Tạo client upload bằng transport và cấu hình Meta Lift hiện hành.
  PostWorkflowEvidenceApi({required super.serviceApi, required Setting setting})
    : super(path: setting.metaLiftApi.workflowEvidenceUpload, method: 'POST');
}
