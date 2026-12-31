import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/admin/admin_models.dart';
import 'package:metalift_mobile/modules/admin/projects/controller.dart';
import 'package:metalift_mobile/modules/admin/shared/widgets.dart';

/// Danh sách dự án, yêu cầu bàn giao và bộ lọc đa chiều chuẩn Apple Liquid Glass.
class AdminProjectsScreen extends StatefulWidget {
  /// Tạo tab Dự án.
  const AdminProjectsScreen({
    required this.controller,
    required this.session,
    this.onLogout,
    super.key,
  });

  final AdminProjectsController controller;
  final AdminSessionModel session;
  final VoidCallback? onLogout;

  @override
  State<AdminProjectsScreen> createState() => _AdminProjectsScreenState();
}

class _AdminProjectsScreenState extends State<AdminProjectsScreen> {
  static const _stageOptions = [
    MlSegmentOption(value: 'ALL', label: 'Tất cả'),
    MlSegmentOption(value: 'CONSTRUCTION_TO_OH', label: 'Hố pit & OH'),
    MlSegmentOption(value: 'INSTALLATION', label: 'Lắp đặt'),
    MlSegmentOption(value: 'OVERDUE', label: 'Quá hạn'),
  ];

  final _searchController = TextEditingController();
  AdminProjectsPageData? _data;
  String _stage = 'ALL';
  String _technician = 'Tất cả';
  String _sale = 'Tất cả';
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.controller.loadProjects(
        query: _searchController.text,
      );
      if (mounted) setState(() => _data = data);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openAssignment(String requestId) async {
    final assigned = await context.push<bool>(
      '/admin/projects/assignment/$requestId',
    );
    if (assigned == true && mounted) await _load();
  }

  Future<void> _openProject(String projectId) async {
    final changed = await context.push<bool>('/admin/projects/$projectId');
    if (changed == true && mounted) await _load();
  }

  void _setStage(String stage) {
    setState(() => _stage = stage);
    unawaited(_load());
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final requests = data?.requests ?? const <AdminProjectRequestModel>[];
    final projects = data?.projects ?? const <AdminProjectModel>[];
    final technicians =
        projects
            .map((project) => project.technicianName)
            .whereType<String>()
            .where((name) => name.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    final sales =
        projects
            .map((project) => project.saleName)
            .whereType<String>()
            .where((name) => name.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    final filteredProjects = projects
        .where((project) {
          final matchesStage = switch (_stage) {
            'OVERDUE' => project.isOverdue,
            'ALL' => true,
            _ => project.stage == _stage,
          };
          final matchesTechnician =
              _technician == 'Tất cả' || project.technicianName == _technician;
          final matchesSale = _sale == 'Tất cả' || project.saleName == _sale;
          return matchesStage && matchesTechnician && matchesSale;
        })
        .toList(growable: false);
    final requestByProject = {
      for (final request in requests) request.projectId: request,
    };

    return MlPageScaffold(
      title: 'Dự án',
      subtitle:
          '${widget.session.displayName} • Theo dõi bàn giao và tiến độ thi công.',
      showBackButton: false,
      onRefresh: _load,
      actions: [
        MlIconChip(
          icon: Icons.notifications_none_rounded,
          tooltip: 'Thông báo',
          onPressed: () => openAdminNotifications(context),
        ),
        if (widget.onLogout != null)
          MlGlassMenuButton<String>(
            tooltip: 'Tài khoản',
            items: const [
              MlMenuItem(
                value: 'chat',
                label: 'Tin nhắn',
                icon: Icons.chat_bubble_outline_rounded,
              ),
              MlMenuItem(
                value: 'profile',
                label: 'Hồ sơ cá nhân',
                icon: Icons.person_outline_rounded,
              ),
              MlMenuItem(
                value: 'logout',
                label: 'Đăng xuất',
                icon: Icons.logout_rounded,
                destructive: true,
              ),
            ],
            onSelected: (value) {
              if (value == 'chat') context.push('/shared/chat');
              if (value == 'profile') context.go('/admin/profile');
              if (value == 'logout') widget.onLogout!();
            },
          ),
      ],
      children: [
        MlSearchField(
          controller: _searchController,
          hintText: 'Tìm dự án, chủ nhà hoặc Sale',
          onSubmitted: (_) => _load(),
          onClear: _load,
        ),
        const SizedBox(height: MlSpacing.md),
        MlSegmentedControl<String>(
          options: _stageOptions,
          selected: _stage,
          onChanged: _setStage,
        ),
        if (technicians.isNotEmpty) ...[
          const SizedBox(height: MlSpacing.sm),
          MlFilterBar<String>(
            label: 'Kỹ thuật',
            options: [
              for (final name in ['Tất cả', ...technicians])
                MlSegmentOption(value: name, label: name),
            ],
            selected: _technician,
            onChanged: (value) => setState(() => _technician = value),
          ),
        ],
        if (sales.isNotEmpty) ...[
          const SizedBox(height: MlSpacing.xs),
          MlFilterBar<String>(
            label: 'Sale',
            options: [
              for (final name in ['Tất cả', ...sales])
                MlSegmentOption(value: name, label: name),
            ],
            selected: _sale,
            onChanged: (value) => setState(() => _sale = value),
          ),
        ],
        if (_error != null && data != null) ...[
          const SizedBox(height: MlSpacing.md),
          MlBanner(
            message: 'Làm mới thất bại: $_error',
            kind: MlStatusKind.error,
          ),
        ],
        const SizedBox(height: MlSpacing.lg),
        MlSectionHeader(
          'Chờ giao kỹ thuật',
          trailingText: data == null ? null : '${requests.length} yêu cầu',
        ),
        if (_loading && data == null)
          const MlLoadingState(label: 'Đang tải yêu cầu bàn giao…')
        else if (_error != null && data == null)
          MlErrorState(message: _error!, onRetry: _load)
        else if (requests.isEmpty)
          const MlEmptyState(
            title: 'Không có yêu cầu chờ',
            message: 'Tất cả hồ sơ bàn giao hiện đã được phân công kỹ thuật.',
            icon: Icons.assignment_turned_in_outlined,
          )
        else
          for (final request in requests) ...[
            _ProjectRequestCard(
              request: request,
              onAssign: () => _openAssignment(request.requestId),
              onOpen: () => _openProject(request.projectId),
            ),
            const SizedBox(height: MlSpacing.md),
          ],
        const SizedBox(height: MlSpacing.lg),
        MlSectionHeader(
          'Đang triển khai',
          trailingText: data == null
              ? null
              : '${filteredProjects.length} dự án',
        ),
        if (_loading && data == null)
          const MlLoadingState(label: 'Đang tải danh sách dự án…')
        else if (filteredProjects.isEmpty)
          const MlEmptyState(
            title: 'Không có dự án phù hợp',
            message: 'Thử thay đổi bộ lọc giai đoạn hoặc từ khóa tìm kiếm.',
            icon: Icons.apartment_outlined,
          )
        else
          for (final project in filteredProjects) ...[
            _ProjectCard(
              project: project,
              request: requestByProject[project.projectId],
              onTap: () => _openProject(project.projectId),
            ),
            const SizedBox(height: MlSpacing.md),
          ],
      ],
    );
  }
}

class _ProjectRequestCard extends StatelessWidget {
  const _ProjectRequestCard({
    required this.request,
    required this.onAssign,
    required this.onOpen,
  });

  final AdminProjectRequestModel request;
  final VoidCallback onAssign;
  final VoidCallback onOpen;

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
                  request.ownerName.isEmpty
                      ? 'Chủ nhà chưa cập nhật'
                      : request.ownerName,
                  style: theme.typography.headline.copyWith(
                    color: colors.label,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const MlStatusBadge(label: 'Chờ thợ', kind: MlStatusKind.warning),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            [
              if (request.address.isNotEmpty) request.address,
              if (request.saleName != null) 'Sale ${request.saleName}',
            ].join(' • '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.typography.footnote.copyWith(
              color: colors.secondaryLabel,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Hồ sơ bàn giao đã sẵn sàng — chọn kỹ thuật viên phụ trách để bắt đầu khảo sát.',
            style: theme.typography.caption1.copyWith(
              color: colors.tertiaryLabel,
            ),
          ),
          const SizedBox(height: MlSpacing.md),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: MlButton(
                  label: 'Giao kỹ thuật',
                  icon: Icons.assignment_ind_outlined,
                  size: MlButtonSize.compact,
                  onPressed: onAssign,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: MlButton(
                  label: 'Hồ sơ',
                  variant: MlButtonVariant.secondary,
                  size: MlButtonSize.compact,
                  onPressed: onOpen,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({
    required this.project,
    required this.request,
    required this.onTap,
  });

  final AdminProjectModel project;
  final AdminProjectRequestModel? request;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final name = project.ownerName ?? request?.ownerName;
    final detail = [
      if (project.technicianName != null) 'Kỹ thuật: ${project.technicianName}',
      if (project.saleName != null) 'Sale: ${project.saleName}',
      '${project.siteCount} công trình',
    ].join(' • ');

    return MlCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  name == null || name.isEmpty ? 'Dự án thi công' : name,
                  style: theme.typography.headline.copyWith(
                    color: colors.label,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              MlStatusBadge(
                label: project.isOverdue
                    ? 'Quá hạn lịch'
                    : adminStageLabel(project.stage),
                kind: _stageKind(project.stage, isOverdue: project.isOverdue),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            detail,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.typography.footnote.copyWith(
              color: colors.secondaryLabel,
            ),
          ),
          if (project.nextVisitAt != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.event_outlined,
                  size: 14,
                  color: project.isOverdue ? colors.error : colors.accent,
                ),
                const SizedBox(width: 5),
                Text(
                  'Lịch kế tiếp: ${adminFormatDate(project.nextVisitAt)}',
                  style: theme.typography.caption1Emphasized.tabular.copyWith(
                    color: project.isOverdue
                        ? colors.error
                        : colors.secondaryLabel,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: MlSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                'Mở hồ sơ dự án',
                style: theme.typography.caption1Emphasized.copyWith(
                  color: colors.accent,
                ),
              ),
              const SizedBox(width: 2),
              Icon(Icons.chevron_right_rounded, size: 17, color: colors.accent),
            ],
          ),
        ],
      ),
    );
  }
}

MlStatusKind _stageKind(String stage, {required bool isOverdue}) {
  if (isOverdue) return MlStatusKind.error;
  return switch (stage) {
    'COMPLETED' => MlStatusKind.success,
    'INSTALLATION' => MlStatusKind.info,
    'CONSTRUCTION_TO_OH' => MlStatusKind.warning,
    _ => MlStatusKind.neutral,
  };
}
