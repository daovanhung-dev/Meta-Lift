import 'package:metalift_mobile/modules/shared/role_feature_controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_state.dart';

/// Điều phối đọc và ghi QT-KT-01 cho các vai trò được phép.
class SiteWorkflowController extends RoleFeatureController {
  /// Tạo controller từ API workflow dùng chung và kiểm soát allowlist.
  SiteWorkflowController({required super.api});

  @override
  Set<String> get readEndpointKeys => const {
    'workflow.site',
    'workflow.project.sites',
    'workflow.my.sites',
    'workflow.maintenance.template',
    'workflow.maintenance.templates.list',
    'workflow.maintenance.technicians',
    'workflow.technical.technicians',
    'workflow.contract.payments',
    'workflow.my.responsibilities',
  };

  @override
  Set<String> get writeEndpointKeys => const {
    'workflow.evidence.upload',
    'workflow.form.save',
    'workflow.form.decision',
    'workflow.step.complete',
    'workflow.assignment',
    'workflow.reconcile',
    'workflow.notice',
    'workflow.delivery',
    'workflow.issue.create',
    'workflow.issue.update',
    'workflow.issue.review',
    'workflow.issue.gap-decision',
    'workflow.task.create',
    'workflow.task.sent',
    'workflow.measurement-plan',
    'workflow.maintenance.acceptance',
    'workflow.maintenance.template.create',
    'workflow.maintenance.template.decision',
    'workflow.contract.amount',
    'workflow.contract.payment.record',
    'workflow.contract.payment.confirm',
    'workflow.staff.responsibilities',
    'workflow.staff.responsibilities.revoke',
  };

  /// Tải workflow đã chuẩn hóa và giữ lỗi trong state.
  @override
  Future<RoleFeatureState> loadFeature(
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
      return RoleFeatureState(data: data, records: rows(data));
    } catch (error) {
      return RoleFeatureState(error: error.toString());
    }
  }
}
