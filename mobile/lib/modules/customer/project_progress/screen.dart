import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/customer/project_progress/controller.dart';
import 'package:metalift_mobile/modules/shared/site_workflow_controller.dart';
import 'package:metalift_mobile/modules/shared/site_workflow_sites_panel.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// Tiến độ dự án chỉ đọc các mốc được Guest API cho phép.
class CustomerProjectProgressScreen extends StatelessWidget {
  const CustomerProjectProgressScreen({
    required this.controller,
    this.projectId,
    required this.onOpenProject,
    required this.onOpenFeedback,
    required this.siteWorkflow,
    required this.onOpenWorkflow,
    super.key,
  });
  final CustomerProjectProgressController controller;
  final String? projectId;
  final ValueChanged<String> onOpenProject;
  final ValueChanged<String> onOpenFeedback;
  final SiteWorkflowController siteWorkflow;
  final ValueChanged<Map<String, Object?>> onOpenWorkflow;

  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: controller,
    title: 'Tiến độ dự án',
    screenId: 'G02',
    headerWidgets: [
      if (projectId != null)
        AddressPanel(controller: controller, id: projectId!),
      if (projectId != null)
        _CustomerVisitSchedulesPanel(
          controller: controller,
          projectId: projectId!,
        ),
      if (projectId != null)
        SiteWorkflowSitesPanel(
          controller: siteWorkflow,
          projectId: projectId!,
          onOpenSite: onOpenWorkflow,
        ),
    ],
    endpointKey: projectId == null
        ? 'guest.projects'
        : 'guest.project.progress',
    pathParameters: projectId == null ? const {} : {'projectId': projectId!},
    queryParameters: const {'page': 1, 'pageSize': 100},
    emptyTitle: projectId == null ? 'Chọn dự án' : 'Chưa có mốc tiến độ',
    emptyMessage: projectId == null
        ? 'Chọn một dự án được liên kết để xem tiến độ.'
        : 'Chưa có cập nhật tiến độ được chia sẻ cho khách hàng.',
    onOpenRecord: projectId == null
        ? (row) {
            final id = WorkspaceData.idFrom(row, 'projectId');
            if (id.isNotEmpty) onOpenProject(id);
          }
        : (row) {
            final siteVisitId = WorkspaceData.idFrom(row, 'siteVisitId');
            final feedbackStatus = WorkspaceData.firstValue(row, const [
              'feedbackStatus',
            ]);
            if (siteVisitId.isNotEmpty &&
                feedbackStatus.toUpperCase() != 'SUBMITTED') {
              onOpenFeedback(siteVisitId);
            }
          },
  );
}

/// Hiển thị danh sách lịch khảo sát công trình cho khách hàng (SV-07).
class _CustomerVisitSchedulesPanel extends StatefulWidget {
  const _CustomerVisitSchedulesPanel({
    required this.controller,
    required this.projectId,
  });

  final CustomerProjectProgressController controller;
  final String projectId;

  @override
  State<_CustomerVisitSchedulesPanel> createState() =>
      _CustomerVisitSchedulesPanelState();
}

class _CustomerVisitSchedulesPanelState
    extends State<_CustomerVisitSchedulesPanel> {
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
      final result = await widget.controller.loadFeature(
        'guest.visit.schedules',
        pathParameters: {'projectId': widget.projectId},
        queryParameters: const {'page': 1, 'pageSize': 50},
      );
      if (mounted) {
        setState(() {
          _schedules = result.records;
          _error = result.error;
        });
      }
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
              const Text('Chưa có lịch khảo sát nào cho công trình này.')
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
                    '${WorkspaceData.firstValue(item, const ['siteAddress']).isNotEmpty ? ' • ${WorkspaceData.firstValue(item, const ['siteAddress'])}' : ''}',
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

/// Thông tin kỹ thuật hiện hành lấy từ assignment ACTIVE.

class AddressPanel extends StatefulWidget {
  const AddressPanel({super.key, required this.controller, required this.id});
  final CustomerProjectProgressController controller;
  final String id;
  @override
  State<AddressPanel> createState() => _AddressPanelState();
}

class _AddressPanelState extends State<AddressPanel> {
  late final params = {'projectId': widget.id};
  late var request = widget.controller.loadFeature(
    'guest.address',
    pathParameters: params,
  );
  bool busy = false;
  Future<void> decide(int revision, bool confirmed) async {
    String? note;
    if (!confirmed) {
      final input = TextEditingController();
      note = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Địa chỉ cần sửa'),
          content: TextField(controller: input),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, input.text.trim()),
              child: const Text('Gửi'),
            ),
          ],
        ),
      );
      input.dispose();
      if (!mounted || note == null || note.isEmpty) return;
    }
    setState(() => busy = true);
    final result = await widget.controller.submitModel(
      'guest.address.decision',
      pathParameters: params,
      data: {'revision': revision, 'confirmed': confirmed, 'note': note ?? ''},
    );
    if (!mounted) return;
    if (result.error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(result.error!)));
    }
    setState(() {
      busy = false;
      request = widget.controller.loadFeature(
        'guest.address',
        pathParameters: params,
      );
    });
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: request,
    builder: (context, snapshot) {
      final result = snapshot.data;
      if (result == null) return const LinearProgressIndicator();
      if (result.error != null) return Text(result.error!);
      final row = result.data as Map;
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Địa chỉ công trình'),
              Text(row['address'].toString()),
              if (row['status'] == 'PENDING')
                Wrap(
                  children: [
                    FilledButton(
                      onPressed: busy
                          ? null
                          : () => decide(row['revision'] as int, true),
                      child: const Text('Xác nhận'),
                    ),
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => decide(row['revision'] as int, false),
                      child: const Text('Yêu cầu sửa'),
                    ),
                  ],
                )
              else if (row['status'] == 'CHANGES_REQUESTED')
                const Text('Đang chờ Sale cập nhật')
              else if (row['status'] == 'CONFIRMED')
                const Text('Đã xác nhận'),
            ],
          ),
        ),
      );
    },
  );
}
