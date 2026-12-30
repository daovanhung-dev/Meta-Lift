import 'package:dio/dio.dart';
import 'package:metalift_mobile/modules/shared/role_feature_controller.dart';
import 'package:metalift_mobile/modules/shared/role_workspace_controller.dart';
import 'package:metalift_mobile/services/metalift_backend/role_workflow_api.dart';

/// Cấp quyền gọi API bảng giá, báo giá, tài liệu và đề nghị thanh toán.
class CommercialController extends RoleFeatureController {
  /// Gắn controller với transport workflow đã xác thực.
  CommercialController({required this.api}) : super(api: api);

  final RoleWorkflowApi api;

  @override
  Set<String> get readEndpointKeys => const {
    'sale.leads',
    'commercial.active_price_book',
    'commercial.admin.price_books',
    'commercial.admin.profile',
    'commercial.quotations',
    'commercial.quotation',
    'commercial.quotation.documents',
    'commercial.proposal.detail',
    'commercial.proposals',
    'commercial.proposal.drawings',
    'commercial.contract.payment_requests',
    'commercial.contracts',
    'commercial.document',
    'workflow.my.responsibilities',
  };

  @override
  Set<String> get writeEndpointKeys => const {
    'commercial.admin.price_book.create',
    'commercial.admin.price_book.publish',
    'commercial.admin.profile.update',
    'commercial.proposal.create',
    'commercial.proposal.update',
    'commercial.quotation.create',
    'commercial.quotation.submit',
    'commercial.quotation.accept',
    'commercial.quotation.decision',
    'commercial.payment_request.issue',
    'commercial.document.delivery',
    'sale.contract.request.create',
  };

  /// Tải tệp Word hoặc PDF theo quyền đã kiểm tra ở backend.
  Future<List<int>> downloadDocument(String documentId, String format) async {
    try {
      return await api.downloadCommercialDocument(documentId, format);
    } on DioException {
      throw const WorkspaceApiException(
        'Không tải được tài liệu. Hãy kiểm tra quyền truy cập và thử lại.',
      );
    }
  }
}
