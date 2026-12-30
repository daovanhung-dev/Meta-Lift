import 'dart:async';

import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/sale/project_handover/controller.dart';
import 'package:metalift_mobile/modules/shared/site_workflow_controller.dart';
import 'package:metalift_mobile/modules/shared/site_workflow_sites_panel.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// Bàn giao dự án từ Sale sang bộ phận Kỹ thuật và Admin.
class SaleProjectHandoverScreen extends StatelessWidget {
  const SaleProjectHandoverScreen({
    required this.controller,
    required this.siteWorkflow,
    required this.onOpenRequest,
    required this.onLinkCustomer,
    required this.onOpenWorkflow,
    super.key,
  });

  final SaleProjectHandoverController controller;
  final SiteWorkflowController siteWorkflow;
  final ValueChanged<String> onOpenRequest;
  final VoidCallback onLinkCustomer;
  final ValueChanged<Map<String, Object?>> onOpenWorkflow;

  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: controller,
    title: 'Bàn giao dự án',
    subtitle: 'Theo dõi hồ sơ bàn giao và quy trình công trình QT-KT-01.',
    screenId: 'S06',
    endpointKey: 'sale.project.requests',
    queryParameters: const {'page': 1, 'pageSize': 100},
    onOpenRecord: (row) {
      final id = WorkspaceData.idFrom(row, 'requestId');
      if (id.isNotEmpty) onOpenRequest(id);
    },
    action: WorkspaceFormAction(
      label: 'Gửi yêu cầu bàn giao',
      endpointKey: 'sale.project.request.create',
      icon: Icons.outbox_outlined,
      fields: const [
        WorkspaceFormField(
          keyName: 'projectId',
          label: 'Mã dự án',
          required: true,
          autocorrect: false,
          enableSuggestions: false,
        ),
        WorkspaceFormField(
          keyName: 'fullName',
          label: 'Họ tên chủ nhà',
          required: true,
        ),
        WorkspaceFormField(
          keyName: 'phone',
          label: 'Số điện thoại',
          required: true,
          keyboardType: TextInputType.phone,
        ),
        WorkspaceFormField(
          keyName: 'address',
          label: 'Địa chỉ công trình',
          required: true,
        ),
        WorkspaceFormField(
          keyName: 'age',
          label: 'Tuổi chủ nhà',
          keyboardType: TextInputType.number,
        ),
        WorkspaceFormField(keyName: 'nationalId', label: 'CCCD'),
        WorkspaceFormField(keyName: 'serviceName', label: 'Loại thang'),
        WorkspaceFormField(keyName: 'notes', label: 'Ghi chú', multiline: true),
      ],
      mapValues: (values) => {
        'projectId': values['projectId'],
        'ownerDetails': {
          for (final key in const [
            'fullName',
            'phone',
            'address',
            'age',
            'nationalId',
            'serviceName',
            'notes',
          ])
            if (values[key] != null) key: values[key],
        },
      },
      notice: 'Khách hàng cần xác nhận địa chỉ công trình trước khi bàn giao.',
    ),
    footerWidgets: [
      const SizedBox(height: MlSpacing.lg),
      MySiteWorkflowPanel(controller: siteWorkflow, onOpenSite: onOpenWorkflow),
      const SizedBox(height: MlSpacing.md),
      MlButton(
        label: 'Tạo tài khoản và chốt địa chỉ',
        icon: Icons.link_rounded,
        variant: MlButtonVariant.secondary,
        expand: true,
        onPressed: onLinkCustomer,
      ),
    ],
  );
}

/// Theo dõi chi tiết yêu cầu bàn giao và lịch khảo sát kỹ thuật.
class SaleProjectRequestDetailScreen extends StatelessWidget {
  const SaleProjectRequestDetailScreen({
    required this.controller,
    required this.siteWorkflow,
    required this.requestId,
    required this.onOpenWorkflow,
    super.key,
  });

  final SaleProjectHandoverController controller;
  final SiteWorkflowController siteWorkflow;
  final String requestId;
  final ValueChanged<Map<String, Object?>> onOpenWorkflow;

  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: controller,
    title: 'Theo dõi phân công kỹ thuật',
    subtitle: 'Trạng thái phân công kỹ thuật và lịch khảo sát công trình.',
    screenId: 'S06',
    endpointKey: 'sale.project.request.detail',
    pathParameters: {'requestId': requestId},
    headerWidgets: [
      SaleRequestSiteWorkflowPanel(
        requestController: controller,
        workflowController: siteWorkflow,
        requestId: requestId,
        onOpenSite: onOpenWorkflow,
      ),
      const SizedBox(height: MlSpacing.md),
      _SaleVisitSchedulesPanel(controller: controller, requestId: requestId),
      const SizedBox(height: MlSpacing.md),
    ],
  );
}

class _SaleVisitSchedulesPanel extends StatefulWidget {
  const _SaleVisitSchedulesPanel({
    required this.controller,
    required this.requestId,
  });

  final SaleProjectHandoverController controller;
  final String requestId;

  @override
  State<_SaleVisitSchedulesPanel> createState() =>
      _SaleVisitSchedulesPanelState();
}

class _SaleVisitSchedulesPanelState extends State<_SaleVisitSchedulesPanel> {
  List<Map<String, Object?>> _schedules = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final detail = WorkspaceData.asMap(
        await widget.controller.read(
          'sale.project.request.detail',
          pathParameters: {'requestId': widget.requestId},
        ),
      );
      final projectId = WorkspaceData.firstValue(detail, const ['projectId']);
      if (projectId.isEmpty) {
        if (mounted) setState(() => _loading = false);
        return;
      }
      final raw = await widget.controller.read(
        'sale.project.visit_schedules',
        pathParameters: {'projectId': projectId},
        queryParameters: const {'page': 1, 'pageSize': 50},
      );
      if (mounted) setState(() => _schedules = widget.controller.rows(raw));
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    return MlCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Lịch khảo sát công trình',
                  style: theme.typography.headline.copyWith(
                    color: colors.label,
                  ),
                ),
              ),
              MlIconChip(
                icon: Icons.refresh_rounded,
                tooltip: 'Làm mới lịch khảo sát',
                useGlass: false,
                onPressed: _loading ? null : _load,
              ),
            ],
          ),
          const SizedBox(height: MlSpacing.sm),
          if (_loading)
            const MlLoadingState(label: 'Đang tải lịch khảo sát…')
          else if (_error != null)
            MlBanner(message: _error!, kind: MlStatusKind.error)
          else if (_schedules.isEmpty)
            Text(
              'Kỹ thuật chưa lên lịch khảo sát nào cho dự án này.',
              style: theme.typography.footnote.copyWith(
                color: colors.secondaryLabel,
              ),
            )
          else
            MlInsetGroup(
              children: [
                for (final item in _schedules)
                  MlListRow(
                    title:
                        '${WorkspaceData.humanizeValue(item['purpose'])} • ${WorkspaceData.humanizeValue(item['scheduledAt'])}',
                    subtitle: [
                      WorkspaceData.humanizeValue(item['status']),
                      if (WorkspaceData.firstValue(item, const [
                        'technicianName',
                      ]).isNotEmpty)
                        'KT: ${WorkspaceData.firstValue(item, const ['technicianName'])}',
                    ].join(' • '),
                    leading: Icon(
                      Icons.event_note_outlined,
                      color: colors.accent,
                      size: 20,
                    ),
                    showChevron: false,
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
