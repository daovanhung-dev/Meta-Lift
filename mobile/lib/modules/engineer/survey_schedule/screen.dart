import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/engineer/survey_schedule/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// Lên lịch khảo sát công trình cho Kỹ thuật viên.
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
    subtitle: 'Tạo và quản lý lịch hẹn khảo sát, kiểm tra hố pit và hiện trạng.',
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
      notice:
          'Hệ thống tự động thiết lập chuỗi nhắc lịch cho bạn và khách hàng.',
    ),
  );
}

/// Chi tiết lịch khảo sát kèm nút mở check-in GPS và gửi yêu cầu đổi/hủy lịch.
class EngineerVisitScheduleDetailScreen extends StatelessWidget {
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
    subtitle: 'Check-in tại công trình hoặc gửi yêu cầu điều chỉnh lịch hẹn.',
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
          'Lịch hẹn hiện tại vẫn giữ nguyên cho đến khi Admin phê duyệt yêu cầu.',
    ),
    footerWidgets: [
      const SizedBox(height: MlSpacing.md),
      MlButton(
        label: 'Mở check-in và khảo sát',
        icon: Icons.my_location_rounded,
        variant: MlButtonVariant.tonal,
        expand: true,
        onPressed: onCheckIn,
      ),
    ],
  );
}
