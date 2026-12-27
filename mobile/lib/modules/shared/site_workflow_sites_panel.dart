import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/shared/role_feature_controller.dart';
import 'package:metalift_mobile/modules/shared/site_workflow_controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';

/// Liệt kê các công trình QT-KT-01 trong phạm vi của dự án hiện tại.
class SiteWorkflowSitesPanel extends StatefulWidget {
  /// Tạo danh sách công trình và chuyển người dùng tới hồ sơ đã chọn.
  const SiteWorkflowSitesPanel({
    required this.controller,
    required this.projectId,
    required this.onOpenSite,
    super.key,
  });

  final SiteWorkflowController controller;
  final String projectId;
  final ValueChanged<Map<String, Object?>> onOpenSite;

  @override
  State<SiteWorkflowSitesPanel> createState() => _SiteWorkflowSitesPanelState();
}

/// Tải site list riêng và hiển thị trạng thái chờ, lỗi hoặc kết quả.
class _SiteWorkflowSitesPanelState extends State<SiteWorkflowSitesPanel> {
  late Future<Object?> _request;

  @override
  void initState() {
    super.initState();
    _request = _load();
  }

  @override
  void didUpdateWidget(covariant SiteWorkflowSitesPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.projectId != widget.projectId ||
        oldWidget.controller != widget.controller) {
      _request = _load();
    }
  }

  /// Tải danh sách bằng endpoint có kiểm tra phạm vi phía backend.
  Future<Object?> _load() => widget.controller.read(
    'workflow.project.sites',
    pathParameters: {'projectId': widget.projectId},
  );

  @override
  Widget build(BuildContext context) => FutureBuilder<Object?>(
    future: _request,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: LinearProgressIndicator(),
          ),
        );
      }
      if (snapshot.hasError) {
        return Card(
          child: ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('Quy trình công trình'),
            subtitle: Text(snapshot.error.toString()),
          ),
        );
      }
      final rows = snapshot.data is List
          ? (snapshot.data as List)
                .map(WorkspaceData.asMap)
                .toList(growable: false)
          : const <Map<String, Object?>>[];
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Quy trình kỹ thuật',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              if (rows.isEmpty)
                const Text('Chưa có công trình trong dự án này.')
              else
                for (final site in rows) ...[
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.location_on_outlined),
                    title: Text(
                      WorkspaceData.firstValue(site, const [
                        'siteAddress',
                      ]).ifEmpty('Địa chỉ công trình'),
                    ),
                    subtitle: Text(
                      'Bước ${WorkspaceData.firstValue(site, const ['currentStep'])}/16 · ${WorkspaceData.firstValue(site, const ['completedStepCount'])} bước hoàn tất',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => widget.onOpenSite(site),
                  ),
                  if (site != rows.last) const Divider(height: 1),
                ],
            ],
          ),
        ),
      );
    },
  );
}

/// Hiển thị hộp thư công trình theo quyền của tài khoản đang đăng nhập.
class MySiteWorkflowPanel extends StatefulWidget {
  /// Tạo danh sách site và mở hồ sơ đã được backend cấp quyền.
  const MySiteWorkflowPanel({
    required this.controller,
    required this.onOpenSite,
    super.key,
  });

  final SiteWorkflowController controller;
  final ValueChanged<Map<String, Object?>> onOpenSite;

  @override
  State<MySiteWorkflowPanel> createState() => _MySiteWorkflowPanelState();
}

/// Tải hộp thư một lần và giữ trạng thái rõ ràng khi lỗi hoặc chưa có công trình.
class _MySiteWorkflowPanelState extends State<MySiteWorkflowPanel> {
  late Future<Object?> _request;

  @override
  void initState() {
    super.initState();
    _request = widget.controller.read('workflow.my.sites');
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Object?>(
    future: _request,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: LinearProgressIndicator(),
          ),
        );
      }
      if (snapshot.hasError) {
        return Card(
          child: ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('Công trình QT-KT-01'),
            subtitle: Text(snapshot.error.toString()),
          ),
        );
      }
      final sites = snapshot.data is List
          ? (snapshot.data as List)
                .map(WorkspaceData.asMap)
                .toList(growable: false)
          : const <Map<String, Object?>>[];
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Công trình QT-KT-01',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              if (sites.isEmpty)
                const Text('Chưa có công trình trong phạm vi tài khoản.')
              else
                for (var index = 0; index < sites.length; index++) ...[
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.apartment_outlined),
                    title: Text(
                      WorkspaceData.firstValue(sites[index], const [
                        'siteAddress',
                      ]).ifEmpty('Công trình'),
                    ),
                    subtitle: Text(
                      'Bước ${WorkspaceData.firstValue(sites[index], const ['currentStep'])}/16 · ${WorkspaceData.firstValue(sites[index], const ['elevatorType'])}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => widget.onOpenSite(sites[index]),
                  ),
                  if (index < sites.length - 1) const Divider(height: 1),
                ],
            ],
          ),
        ),
      );
    },
  );
}

/// Tìm projectId của yêu cầu bàn giao Sale rồi liệt kê các công trình của nó.
class SaleRequestSiteWorkflowPanel extends StatefulWidget {
  /// Tạo panel QT-KT-01 trong chi tiết yêu cầu bàn giao của Sale.
  const SaleRequestSiteWorkflowPanel({
    required this.requestController,
    required this.workflowController,
    required this.requestId,
    required this.onOpenSite,
    super.key,
  });

  final RoleFeatureController requestController;
  final SiteWorkflowController workflowController;
  final String requestId;
  final ValueChanged<Map<String, Object?>> onOpenSite;

  @override
  State<SaleRequestSiteWorkflowPanel> createState() =>
      _SaleRequestSiteWorkflowPanelState();
}

/// Đọc yêu cầu bàn giao và chỉ dựng site list khi có mã dự án hợp lệ.
class _SaleRequestSiteWorkflowPanelState
    extends State<SaleRequestSiteWorkflowPanel> {
  late Future<Object?> _request;

  @override
  void initState() {
    super.initState();
    _request = widget.requestController.read(
      'sale.project.request.detail',
      pathParameters: {'requestId': widget.requestId},
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Object?>(
    future: _request,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: LinearProgressIndicator(),
          ),
        );
      }
      if (snapshot.hasError) {
        return Card(
          child: ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('Quy trình kỹ thuật'),
            subtitle: Text(snapshot.error.toString()),
          ),
        );
      }
      final projectId = WorkspaceData.firstValue(
        WorkspaceData.asMap(snapshot.data),
        const ['projectId'],
      );
      if (projectId.isEmpty) {
        return const Card(
          child: ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('Quy trình kỹ thuật'),
            subtitle: Text('Yêu cầu chưa gắn với dự án.'),
          ),
        );
      }
      return SiteWorkflowSitesPanel(
        controller: widget.workflowController,
        projectId: projectId,
        onOpenSite: widget.onOpenSite,
      );
    },
  );
}

extension on String {
  /// Dùng nhãn dự phòng cho giá trị API trống.
  String ifEmpty(String fallback) => isEmpty ? fallback : this;
}
