import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/sale/project_handover/controller.dart';
import 'package:metalift_mobile/modules/shared/site_workflow_controller.dart';
import 'package:metalift_mobile/modules/shared/site_workflow_sites_panel.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// Bàn giao dự án dùng danh sách và yêu cầu bàn giao có thật.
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
    subtitle: 'Theo dõi project và yêu cầu đã gửi Admin.',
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
      notice: 'Khách cần xác nhận địa chỉ trước khi bàn giao.',
    ),
    footerWidgets: [
      MySiteWorkflowPanel(controller: siteWorkflow, onOpenSite: onOpenWorkflow),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        onPressed: onLinkCustomer,
        icon: const Icon(Icons.link_rounded),
        label: const Text('Tạo tài khoản và chốt địa chỉ'),
      ),
    ],
  );
}

class SaleProjectRequestDetailScreen extends StatelessWidget {
  /// Tạo màn đọc ProjectRequest trong phạm vi Sale hiện tại.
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
    subtitle: 'Yêu cầu bàn giao $requestId',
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
      const SizedBox(height: 10),
      _SaleVisitSchedulesPanel(
        controller: controller,
        requestId: requestId,
      ),
    ],
    unavailableMessage:
        'Trạng thái phân công và kết nối kỹ thuật do backend cập nhật.',
  );
}

/// Hiển thị danh sách lịch khảo sát công trình cho Sale phụ trách dự án (SV-07).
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
    _load();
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
      if (mounted) {
        setState(() => _schedules = widget.controller.rows(raw));
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Lịch khảo sát công trình',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                ),
                IconButton(
                  tooltip: 'Làm mới lịch khảo sát',
                  onPressed: _loading ? null : _load,
                  icon: const Icon(Icons.refresh, size: 18),
                ),
              ],
            ),
            if (_loading)
              const LinearProgressIndicator()
            else if (_error != null)
              Text(_error!)
            else if (_schedules.isEmpty)
              const Text('Kỹ thuật chưa lên lịch khảo sát nào cho dự án này.')
            else
              for (final item in _schedules)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event_note_outlined),
                  title: Text(
                    '${WorkspaceData.humanizeValue(item['purpose'])} • ${WorkspaceData.humanizeValue(item['scheduledAt'])}',
                  ),
                  subtitle: Text(
                    'Trạng thái: ${WorkspaceData.humanizeValue(item['status'])}'
                    '${WorkspaceData.firstValue(item, const ['technicianName']).isNotEmpty ? ' • KT: ${WorkspaceData.firstValue(item, const ['technicianName'])}' : ''}',
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

/// Form tạo Lead theo đúng body POST /sale/leads.
