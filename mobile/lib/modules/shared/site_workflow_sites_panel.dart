import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/shared/role_feature_controller.dart';
import 'package:metalift_mobile/modules/shared/site_workflow_controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';

/// Liệt kê các công trình QT-KT-01 thuộc một dự án với tiến độ X/16 bước trực quan.
class SiteWorkflowSitesPanel extends StatefulWidget {
  /// Tạo danh sách công trình và chuyển người dùng tới hồ sơ QT-KT-01 đã chọn.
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

  Future<Object?> _load() => widget.controller.read(
    'workflow.project.sites',
    pathParameters: {'projectId': widget.projectId},
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.ml.colors;
    return FutureBuilder<Object?>(
      future: _request,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const MlLoadingState(
            label: 'Đang tải quy trình kỹ thuật…',
            skeletonCount: 0,
          );
        }
        if (snapshot.hasError) {
          return MlBanner(
            title: 'Quy trình công trình',
            message: snapshot.error.toString(),
            kind: MlStatusKind.warning,
          );
        }
        final rows = snapshot.data is List
            ? (snapshot.data! as List)
                  .map(WorkspaceData.asMap)
                  .toList(growable: false)
            : const <Map<String, Object?>>[];
        if (rows.isEmpty) {
          return const MlEmptyState(
            title: 'Quy trình kỹ thuật',
            message: 'Chưa có công trình trong dự án này.',
            icon: Icons.alt_route_rounded,
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const MlSectionHeader('Quy trình kỹ thuật QT-KT-01'),
            MlInsetGroup(
              children: [
                for (final site in rows)
                  MlListRow(
                    title: WorkspaceData.firstValue(site, const [
                      'siteAddress',
                    ]).ifEmpty('Địa chỉ công trình'),
                    subtitle:
                        'Bước ${WorkspaceData.firstValue(site, const ['currentStep'])}/16 • '
                        '${WorkspaceData.firstValue(site, const ['completedStepCount'])} bước hoàn tất',
                    icon: Icons.alt_route_rounded,
                    iconColor: colors.accent,
                    iconBackground: colors.accentSoft,
                    onTap: () => widget.onOpenSite(site),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// Hiển thị hộp thư công trình QT-KT-01 theo quyền tài khoản đang đăng nhập.
class MySiteWorkflowPanel extends StatefulWidget {
  /// Tạo danh sách công trình QT-KT-01 của tài khoản hiện tại.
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

class _MySiteWorkflowPanelState extends State<MySiteWorkflowPanel> {
  late Future<Object?> _request;

  @override
  void initState() {
    super.initState();
    _request = widget.controller.read('workflow.my.sites');
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.ml.colors;
    return FutureBuilder<Object?>(
      future: _request,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const MlLoadingState(
            label: 'Đang tải công trình QT-KT-01…',
            skeletonCount: 0,
          );
        }
        if (snapshot.hasError) {
          return MlBanner(
            title: 'Công trình QT-KT-01',
            message: snapshot.error.toString(),
            kind: MlStatusKind.warning,
          );
        }
        final sites = snapshot.data is List
            ? (snapshot.data! as List)
                  .map(WorkspaceData.asMap)
                  .toList(growable: false)
            : const <Map<String, Object?>>[];
        if (sites.isEmpty) {
          return const MlEmptyState(
            title: 'Công trình QT-KT-01',
            message: 'Chưa có công trình trong phạm vi tài khoản.',
            icon: Icons.apartment_rounded,
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MlSectionHeader(
              'Công trình QT-KT-01',
              trailingText: '${sites.length} công trình',
            ),
            MlInsetGroup(
              children: [
                for (final site in sites)
                  MlListRow(
                    title: WorkspaceData.firstValue(site, const [
                      'siteAddress',
                    ]).ifEmpty('Công trình'),
                    subtitle:
                        'Bước ${WorkspaceData.firstValue(site, const ['currentStep'])}/16 • '
                        '${WorkspaceData.humanizeValue(site['elevatorType'])}',
                    icon: Icons.apartment_rounded,
                    iconColor: colors.gold,
                    iconBackground: colors.goldSoft,
                    onTap: () => widget.onOpenSite(site),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// Tìm projectId của yêu cầu bàn giao Sale rồi liệt kê các công trình QT-KT-01 của nó.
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
        return const MlLoadingState(
          label: 'Đang tải quy trình kỹ thuật…',
          skeletonCount: 0,
        );
      }
      if (snapshot.hasError) {
        return MlBanner(
          title: 'Quy trình kỹ thuật',
          message: snapshot.error.toString(),
          kind: MlStatusKind.warning,
        );
      }
      final projectId = WorkspaceData.firstValue(
        WorkspaceData.asMap(snapshot.data),
        const ['projectId'],
      );
      if (projectId.isEmpty) {
        return const MlBanner(
          title: 'Quy trình kỹ thuật',
          message: 'Yêu cầu chưa gắn với dự án.',
          kind: MlStatusKind.neutral,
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
  String ifEmpty(String fallback) => isEmpty ? fallback : this;
}
