import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/modules/admin/admin_models.dart';
import 'package:metalift_mobile/modules/admin/projects/controller.dart';
import 'package:metalift_mobile/modules/admin/shared/widgets.dart';

/// Danh sách dự án, yêu cầu bàn giao và bộ lọc theo stage.
class AdminProjectsScreen extends StatefulWidget {
  /// Tạo tab Dự án.
  const AdminProjectsScreen({
    required this.controller,
    required this.session,
    this.onLogout,
    super.key,
  });

  /// Controller API Admin.
  final AdminProjectsController controller;

  /// Phiên Admin hiện tại.
  final AdminSessionModel session;

  /// Thoát phiên Admin hiện tại.
  final VoidCallback? onLogout;

  @override
  State<AdminProjectsScreen> createState() => _AdminProjectsScreenState();
}

class _AdminProjectsScreenState extends State<AdminProjectsScreen> {
  static const _filters = [
    ('ALL', 'Tất cả'),
    ('CONSTRUCTION_TO_OH', 'Hố PIT & OH'),
    ('INSTALLATION', 'Lắp đặt'),
    ('OVERDUE', 'Quá hạn'),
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
    _load();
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
      if (mounted) {
        setState(() => _data = data);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = error.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  /// Tải lại danh sách sau khi hồ sơ assignment báo đã lưu thành công.
  Future<void> _openAssignment(String requestId) async {
    final assigned = await context.push<bool>(
      '/admin/projects/assignment/$requestId',
    );
    if (assigned == true && mounted) await _load();
  }

  /// Làm mới danh sách khi chi tiết dự án lưu thay đổi kỹ thuật.
  Future<void> _openProject(String projectId) async {
    final changed = await context.push<bool>('/admin/projects/$projectId');
    if (changed == true && mounted) await _load();
  }

  void _setStage(String stage) {
    setState(() => _stage = stage);
    _load();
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
    return AdminPageContainer(
      children: [
        AdminTopHeader(
          session: widget.session,
          onLogout: widget.onLogout,
          onNotifications: () => openAdminNotifications(context),
        ),
        const SizedBox(height: 20),
        const Text(
          'Dự án',
          style: TextStyle(
            color: AdminDesignColors.text,
            fontSize: 28,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 13),
        _ProjectFilterBar(
          selected: _stage,
          filters: _filters,
          onChanged: _setStage,
        ),
        if (technicians.isNotEmpty) ...[
          const SizedBox(height: 8),
          _ProjectPeopleFilter(
            label: 'Kỹ thuật',
            names: technicians,
            selected: _technician,
            onChanged: (value) => setState(() => _technician = value),
          ),
        ],
        if (sales.isNotEmpty) ...[
          const SizedBox(height: 6),
          _ProjectPeopleFilter(
            label: 'Sale',
            names: sales,
            selected: _sale,
            onChanged: (value) => setState(() => _sale = value),
          ),
        ],
        const SizedBox(height: 12),
        TextField(
          controller: _searchController,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _load(),
          decoration: InputDecoration(
            hintText: 'Tìm dự án, chủ nhà hoặc Sale',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: IconButton(
              tooltip: 'Tìm kiếm',
              onPressed: _load,
              icon: const Icon(Icons.arrow_forward),
            ),
            filled: true,
            fillColor: AdminDesignColors.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AdminDesignColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AdminDesignColors.border),
            ),
          ),
        ),
        const SizedBox(height: 22),
        AdminSectionHeader(
          title: 'Chờ giao kỹ thuật',
          trailing: data == null ? null : '${requests.length} yêu cầu',
        ),
        if (_loading && data == null)
          const AdminStateMessage(message: 'Đang tải yêu cầu…', isLoading: true)
        else if (_error != null && data == null)
          AdminStateMessage(message: _error!, onRetry: _load)
        else if (requests.isEmpty)
          const AdminStateMessage(
            message: 'Không có yêu cầu bàn giao đang chờ.',
          )
        else ...[
          const SizedBox(height: 10),
          for (final request in requests) ...[
            _ProjectRequestCard(
              request: request,
              onAssign: () => _openAssignment(request.requestId),
              onOpen: () => _openProject(request.projectId),
            ),
            const SizedBox(height: 10),
          ],
        ],
        const SizedBox(height: 18),
        AdminSectionHeader(
          title: 'Đang triển khai',
          trailing: data == null ? null : '${filteredProjects.length} dự án',
        ),
        if (_loading && data == null)
          const AdminStateMessage(message: 'Đang tải dự án…', isLoading: true)
        else if (filteredProjects.isEmpty)
          const AdminStateMessage(message: 'Không có dự án khớp bộ lọc này.')
        else ...[
          const SizedBox(height: 10),
          for (final project in filteredProjects) ...[
            _ProjectCard(
              project: project,
              request: requestByProject[project.projectId],
              onTap: () => _openProject(project.projectId),
            ),
            const SizedBox(height: 10),
          ],
        ],
        if (_error != null && data != null) ...[
          const SizedBox(height: 12),
          Text(
            'Làm mới thất bại: $_error',
            style: const TextStyle(color: AdminDesignColors.danger),
          ),
        ],
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: _load,
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Làm mới'),
          ),
        ),
      ],
    );
  }
}

class _ProjectFilterBar extends StatelessWidget {
  const _ProjectFilterBar({
    required this.selected,
    required this.filters,
    required this.onChanged,
  });

  final String selected;
  final List<(String, String)> filters;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFE4E4E9),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          for (final filter in filters)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(filter.$1),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(
                    vertical: 9,
                    horizontal: 6,
                  ),
                  decoration: BoxDecoration(
                    color: selected == filter.$1
                        ? AdminDesignColors.surface
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    filter.$2,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    style: TextStyle(
                      color: AdminDesignColors.text,
                      fontSize: 12,
                      fontWeight: selected == filter.$1
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ProjectPeopleFilter extends StatelessWidget {
  const _ProjectPeopleFilter({
    required this.label,
    required this.names,
    required this.selected,
    required this.onChanged,
  });

  final String label;
  final List<String> names;
  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      SizedBox(
        width: 72,
        child: Text(
          label,
          style: const TextStyle(
            color: AdminDesignColors.secondaryText,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      Expanded(
        child: SizedBox(
          height: 35,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final name in ['Tất cả', ...names])
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(name),
                    selected: selected == name,
                    onSelected: (_) => onChanged(name),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
            ],
          ),
        ),
      ),
    ],
  );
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
    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Project ${_shortId(request.projectId)}',
                  style: const TextStyle(
                    color: Color(0xFF9A6800),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const AdminStatusBadge(
                label: 'Chờ thợ',
                kind: AdminStatusKind.warning,
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            request.ownerName.isEmpty
                ? 'Chủ nhà chưa cập nhật'
                : request.ownerName,
            style: const TextStyle(
              color: AdminDesignColors.text,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            [
              request.address,
              if (request.saleName != null) 'Sale ${request.saleName}',
            ].where((value) => value.isNotEmpty).join(' • '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AdminDesignColors.secondaryText,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 11),
          const Text(
            'Hồ sơ bàn giao đã gửi; cần chọn Kỹ thuật phụ trách.',
            style: TextStyle(
              color: AdminDesignColors.secondaryText,
              fontSize: 12,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: FilledButton.icon(
                  onPressed: onAssign,
                  style: FilledButton.styleFrom(
                    backgroundColor: AdminDesignColors.darkSurface,
                    foregroundColor: Colors.white,
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.assignment_ind_outlined, size: 17),
                  label: const Text('Giao kỹ thuật'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: onOpen,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AdminDesignColors.text,
                    side: const BorderSide(color: AdminDesignColors.border),
                    shape: const StadiumBorder(),
                  ),
                  child: const Text('Hồ sơ'),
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
    final name = project.ownerName ?? request?.ownerName;
    final detail = [
      if (project.technicianName != null) 'Kỹ thuật: ${project.technicianName}',
      if (project.saleName != null) 'Sale: ${project.saleName}',
      '${project.siteCount} công trình',
    ].join(' • ');
    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Project ${_shortId(project.projectId)}',
                  style: const TextStyle(
                    color: AdminDesignColors.blue,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              AdminStatusBadge(
                label: project.isOverdue
                    ? 'Quá hạn lịch'
                    : adminStageLabel(project.stage),
                kind: adminStageKind(
                  project.stage,
                  isOverdue: project.isOverdue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            name == null || name.isEmpty
                ? 'Dự án ${_shortId(project.projectId)}'
                : name,
            style: const TextStyle(
              color: AdminDesignColors.text,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            detail,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AdminDesignColors.secondaryText,
              fontSize: 12,
            ),
          ),
          if (project.nextVisitAt != null) ...[
            const SizedBox(height: 7),
            Text(
              'Lịch kế tiếp: ${adminFormatDate(project.nextVisitAt)}',
              style: const TextStyle(
                color: AdminDesignColors.secondaryText,
                fontSize: 11,
              ),
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onTap,
              style: FilledButton.styleFrom(
                backgroundColor: AdminDesignColors.darkSurface,
                foregroundColor: Colors.white,
                shape: const StadiumBorder(),
              ),
              icon: const Icon(Icons.arrow_forward_rounded, size: 17),
              label: const Text('Mở hồ sơ dự án'),
            ),
          ),
        ],
      ),
    );
  }
}

String _shortId(String value) {
  if (value.length <= 8) {
    return value;
  }
  return value.substring(value.length - 8).toUpperCase();
}
