import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/engineer/survey_schedule/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// Lên lịch khảo sát theo API và các trường nghiệp vụ được hỗ trợ.
class EngineerSurveyScheduleScreen extends StatelessWidget {
  const EngineerSurveyScheduleScreen({
    required this.controller,
    required this.projectId,
    required this.onOpenSchedule,
    super.key,
  });
  final EngineerSurveyScheduleController controller;
  final String projectId;
  final ValueChanged<String> onOpenSchedule;

  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: controller,
    title: 'Lên lịch khảo sát',
    subtitle: 'Project $projectId',
    screenId: 'E07',
    stickyAction: true,
    endpointKey: 'engineer.visit.schedules',
    pathParameters: {'projectId': projectId},
    queryParameters: const {'page': 1, 'pageSize': 100},
    onOpenRecord: (row) {
      final id = WorkspaceData.idFrom(row, 'scheduleId');
      if (id.isNotEmpty) onOpenSchedule(id);
    },
    action: WorkspaceFormAction(
      label: 'Xác nhận lịch',
      endpointKey: 'engineer.visit.schedule.create',
      pathParameters: {'projectId': projectId},
      icon: Icons.event_available_rounded,
      fields: const [
        WorkspaceFormField(
          keyName: 'siteId',
          label: 'Mã công trình',
          required: true,
        ),
        WorkspaceFormField(
          keyName: 'scheduledAt',
          label: 'Ngày và giờ khảo sát',
          dateTime: true,
          required: true,
        ),
        WorkspaceFormField(
          keyName: 'purpose',
          label: 'Loại khảo sát',
          required: true,
          initialValue: 'INITIAL_SURVEY',
          options: [
            ('INITIAL_SURVEY', 'Khảo sát ban đầu'),
            ('PIT', 'Kiểm tra hố PIT'),
            ('CONSTRUCTION_CHECK', 'Kiểm tra công trình'),
          ],
        ),
      ],
      notice: 'Backend tạo chuỗi nhắc lịch; client không tự tạo nhắc ngoài máy chủ.',
    ),
  );
}

/// Chi tiết lịch khảo sát; đổi hoặc hủy lịch bằng yêu cầu chờ Admin.

/// Chi tiết lịch khảo sát; đổi hoặc hủy lịch bằng yêu cầu chờ Admin.
class EngineerVisitScheduleDetailScreen extends StatelessWidget {
  /// Tạo màn lịch cùng callback mở check-in của lịch này.
  const EngineerVisitScheduleDetailScreen({
    required this.controller,
    required this.scheduleId,
    required this.onCheckIn,
    super.key,
  });

  final EngineerSurveyScheduleController controller;
  final String scheduleId;
  final VoidCallback onCheckIn;

  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: controller,
    title: 'Chi tiết lịch khảo sát',
    subtitle: 'Lịch $scheduleId',
    screenId: 'E07',
    stickyAction: true,
    endpointKey: 'engineer.visit.schedule.detail',
    pathParameters: {'scheduleId': scheduleId},
    action: WorkspaceFormAction(
      label: 'Gửi yêu cầu đổi hoặc hủy lịch',
      endpointKey: 'engineer.visit.schedule.change.request',
      pathParameters: {'scheduleId': scheduleId},
      icon: Icons.edit_calendar_outlined,
      fields: const [
        WorkspaceFormField(
          keyName: 'requestedAction',
          label: 'Yêu cầu',
          required: true,
          initialValue: 'RESCHEDULE',
          options: [('RESCHEDULE', 'Đổi lịch'), ('CANCEL', 'Hủy lịch')],
        ),
        WorkspaceFormField(
          keyName: 'reason',
          label: 'Lý do',
          required: true,
          multiline: true,
        ),
        WorkspaceFormField(
          keyName: 'requestedDateTime',
          label: 'Ngày và giờ mới (khi đổi lịch)',
          dateTime: true,
        ),
      ],
      notice:
          'Yêu cầu không thay đổi lịch hiện tại cho tới khi Admin quyết định.',
    ),
    footerWidgets: [
      const SizedBox(height: 10),
      OutlinedButton.icon(
        onPressed: onCheckIn,
        icon: const Icon(Icons.my_location_outlined),
        label: const Text('Mở check-in và khảo sát'),
      ),
    ],
  );
}

/// Báo cáo OH đi qua endpoint construction-report gắn với SiteVisit.
