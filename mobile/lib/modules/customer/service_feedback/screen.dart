import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/customer/service_feedback/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// Form đánh giá gắn chính xác với SiteVisit đã hoàn tất.
class CustomerServiceFeedbackScreen extends StatelessWidget {
  const CustomerServiceFeedbackScreen({
    required this.controller,
    required this.projectId,
    required this.siteVisitId,
    super.key,
  });
  final CustomerServiceFeedbackController controller;
  final String projectId;
  final String siteVisitId;

  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: controller,
    title: 'Đánh giá dịch vụ',
    subtitle: 'Buổi làm việc $siteVisitId',
    screenId: 'G04',
    stickyAction: true,
    endpointKey: 'guest.site.visit.detail',
    pathParameters: {'projectId': projectId, 'siteVisitId': siteVisitId},
    action: WorkspaceFormAction(
      label: 'Gửi đánh giá',
      endpointKey: 'guest.site.visit.feedback',
      pathParameters: {'projectId': projectId, 'siteVisitId': siteVisitId},
      icon: Icons.star_outline_rounded,
      fields: const [
        WorkspaceFormField(
          keyName: 'rating',
          label: 'Mức hài lòng (1–5)',
          required: true,
          keyboardType: TextInputType.number,
        ),
        WorkspaceFormField(
          keyName: 'comment',
          label: 'Nhận xét',
          multiline: true,
        ),
      ],
      notice:
          'Mỗi khách chỉ được gửi một đánh giá cho mỗi SiteVisit đã hoàn tất.',
    ),
  );
}
