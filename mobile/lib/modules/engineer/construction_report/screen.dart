import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/engineer/construction_report/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// Báo cáo nghiệm thu hoàn thiện hố thang OH gắn với lượt khảo sát công trình.
class EngineerOhCompletionReportScreen extends StatelessWidget {
  const EngineerOhCompletionReportScreen({
    required this.controller,
    required this.siteVisitId,
    super.key,
  });

  final EngineerConstructionReportController controller;
  final String siteVisitId;

  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: controller,
    title: 'Báo cáo hoàn thiện OH',
    subtitle: 'Ghi nhận thời điểm hoàn thiện hố thang OH và kết luận kiểm tra.',
    screenId: 'E08',
    stickyAction: true,
    endpointKey: 'engineer.site.visit.detail',
    pathParameters: {'siteVisitId': siteVisitId},
    action: WorkspaceFormAction(
      label: 'Gửi báo cáo OH',
      endpointKey: 'engineer.construction.report.create',
      pathParameters: {'siteVisitId': siteVisitId},
      icon: Icons.assignment_turned_in_outlined,
      fields: const [
        WorkspaceFormField(
          keyName: 'ohCompletedAt',
          label: 'Ngày và giờ hoàn thiện OH',
          dateTime: true,
          required: true,
        ),
        WorkspaceFormField(
          keyName: 'reportContent',
          label: 'Kết luận và tồn tại',
          required: true,
          multiline: true,
        ),
      ],
    ),
  );
}
