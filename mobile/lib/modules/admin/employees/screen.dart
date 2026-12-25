import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/modules/admin/admin_models.dart';
import 'package:metalift_mobile/modules/admin/employees/controller.dart';
import 'package:metalift_mobile/modules/admin/shared/widgets.dart';

/// Danh sách Sale và Kỹ thuật cùng điểm số lấy từ các API nghiệp vụ.
class AdminEmployeesScreen extends StatefulWidget {
  /// Tạo tab Nhân sự.
  const AdminEmployeesScreen({
    required this.controller,
    required this.session,
    this.onLogout,
    super.key,
  });

  /// Controller dữ liệu Admin.
  final AdminEmployeesController controller;

  /// Phiên Admin đã xác minh.
  final AdminSessionModel session;

  /// Thoát phiên Admin hiện tại.
  final VoidCallback? onLogout;

  @override
  State<AdminEmployeesScreen> createState() => _AdminEmployeesScreenState();
}

class _AdminEmployeesScreenState extends State<AdminEmployeesScreen> {
  final _searchController = TextEditingController();
  AdminEmployeesPageData? _data;
  String _role = 'ALL';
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
      final data = await widget.controller.loadEmployees(
        role: _role,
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

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final employees = data?.employees.items ?? const <AdminEmployeeModel>[];
    return AdminPageContainer(
      children: [
        AdminTopHeader(
          session: widget.session,
          onLogout: widget.onLogout,
          onNotifications: () => openAdminNotifications(context),
        ),
        const SizedBox(height: 20),
        const Text(
          'Nhân sự',
          style: TextStyle(
            color: AdminDesignColors.text,
            fontSize: 28,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Hiệu suất và khối lượng công việc từ dữ liệu đã ghi nhận.',
          style: TextStyle(
            color: AdminDesignColors.secondaryText,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 14),
        _AverageSummary(data: data),
        const SizedBox(height: 10),
        const AdminCard(
          padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Icon(
                Icons.person_add_alt_1_outlined,
                color: AdminDesignColors.gold,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Thêm nhân sự',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              OutlinedButton(onPressed: null, child: Text('Chưa hỗ trợ')),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.only(left: 4, top: 5),
          child: Text(
            'Backend chưa có API tạo tài khoản nhân sự.',
            style: TextStyle(
              color: AdminDesignColors.secondaryText,
              fontSize: 11,
            ),
          ),
        ),
        const SizedBox(height: 15),
        TextField(
          controller: _searchController,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _load(),
          decoration: InputDecoration(
            hintText: 'Tìm tên hoặc số điện thoại',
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
        const SizedBox(height: 12),
        _RoleFilter(selected: _role, onChanged: _selectRole),
        const SizedBox(height: 19),
        AdminSectionHeader(
          title: 'Danh sách nhân sự',
          trailing: data == null ? null : '${data.employees.total} người',
        ),
        if (_loading && data == null)
          const AdminStateMessage(message: 'Đang tải nhân sự…', isLoading: true)
        else if (_error != null && data == null)
          AdminStateMessage(message: _error!, onRetry: _load)
        else if (employees.isEmpty)
          const AdminStateMessage(message: 'Không có nhân sự khớp bộ lọc.')
        else ...[
          const SizedBox(height: 9),
          for (final employee in employees) ...[
            _EmployeeCard(
              employee: employee,
              onTap: () =>
                  context.push('/admin/employees/${employee.employeeId}'),
            ),
            const SizedBox(height: 9),
          ],
        ],
        if (_error != null && data != null) ...[
          const SizedBox(height: 8),
          Text(
            'Làm mới thất bại: $_error',
            style: const TextStyle(
              color: AdminDesignColors.danger,
              fontSize: 12,
            ),
          ),
        ],
        if (data != null && data.employees.totalPages > 1)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Đang hiển thị trang ${data.employees.page}/${data.employees.totalPages}.',
              style: const TextStyle(
                color: AdminDesignColors.secondaryText,
                fontSize: 11,
              ),
            ),
          ),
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

  void _selectRole(String role) {
    setState(() => _role = role);
    _load();
  }
}

class _AverageSummary extends StatelessWidget {
  const _AverageSummary({required this.data});

  final AdminEmployeesPageData? data;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final cardWidth = ((width > 632 ? 600 : width) - 48) / 2;
    return Wrap(
      spacing: 9,
      runSpacing: 9,
      children: [
        _AverageCard(
          width: cardWidth,
          label: 'Điểm chăm sóc Sale',
          value: _formatCareAverage(data?.saleAverage),
          icon: Icons.support_agent_outlined,
        ),
        _AverageCard(
          width: cardWidth,
          label: 'Đánh giá Kỹ thuật',
          value: _formatTechnicianAverage(data?.technicianAverage),
          icon: Icons.engineering_outlined,
        ),
      ],
    );
  }

  String _formatCareAverage(double? value) =>
      value == null ? 'Chưa có điểm' : '${value.toStringAsFixed(1)} điểm';

  String _formatTechnicianAverage(double? value) =>
      value == null ? 'Chưa có điểm' : '${value.toStringAsFixed(1)} / 5';
}

class _AverageCard extends StatelessWidget {
  const _AverageCard({
    required this.width,
    required this.label,
    required this.value,
    required this.icon,
  });

  final double width;
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: AdminCard(
      padding: const EdgeInsets.all(13),
      child: Row(
        children: [
          Icon(icon, color: AdminDesignColors.gold, size: 21),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AdminDesignColors.secondaryText,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: const TextStyle(
                    color: AdminDesignColors.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _RoleFilter extends StatelessWidget {
  const _RoleFilter({required this.selected, required this.onChanged});

  final String selected;
  final ValueChanged<String> onChanged;

  static const _options = [
    ('ALL', 'Tất cả'),
    ('SALE', 'Sale'),
    ('TECHNICIAN', 'Kỹ thuật'),
  ];

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: const Color(0xFFE4E4E9),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Row(
      children: [
        for (final option in _options)
          Expanded(
            child: GestureDetector(
              onTap: () => onChanged(option.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
                decoration: BoxDecoration(
                  color: selected == option.$1
                      ? AdminDesignColors.surface
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  option.$2,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AdminDesignColors.text,
                    fontSize: 12,
                    fontWeight: selected == option.$1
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

class _EmployeeCard extends StatelessWidget {
  const _EmployeeCard({required this.employee, required this.onTap});

  final AdminEmployeeModel employee;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isSale = employee.role == 'SALE';
    return AdminCard(
      onTap: onTap,
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: isSale
                ? const Color(0xFFFFF3D7)
                : const Color(0xFFE8F2FF),
            child: Icon(
              isSale ? Icons.support_agent : Icons.engineering_outlined,
              color: isSale ? const Color(0xFF9A6800) : AdminDesignColors.blue,
              size: 21,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        employee.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AdminDesignColors.text,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    AdminStatusBadge(
                      label: employee.isActive ? 'Đang hoạt động' : 'Đã khóa',
                      kind: employee.isActive
                          ? AdminStatusKind.success
                          : AdminStatusKind.neutral,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${isSale ? 'Sale' : 'Kỹ thuật'}${employee.phoneMasked == null ? '' : ' • ${employee.phoneMasked}'}',
                  style: const TextStyle(
                    color: AdminDesignColors.secondaryText,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    _EmployeeMetric(
                      icon: Icons.star_outline,
                      label: employee.averageScore == null
                          ? 'Chưa có đánh giá'
                          : '${employee.averageScore!.toStringAsFixed(1)} điểm · ${employee.scoreCount} đánh giá',
                    ),
                    _EmployeeMetric(
                      icon: Icons.apartment_outlined,
                      label: '${employee.activeProjectCount} dự án',
                    ),
                    if (!isSale)
                      _EmployeeMetric(
                        icon: Icons.event_available_outlined,
                        label: '${employee.upcomingVisitCount} lịch tới',
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: null,
                    icon: const Icon(Icons.lock_outline_rounded, size: 15),
                    label: Text(
                      employee.isActive
                          ? 'Khóa tài khoản chưa được hỗ trợ'
                          : 'Mở khóa chưa được hỗ trợ',
                    ),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          const Icon(
            Icons.chevron_right,
            color: AdminDesignColors.secondaryText,
          ),
        ],
      ),
    );
  }
}

class _EmployeeMetric extends StatelessWidget {
  const _EmployeeMetric({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 13, color: AdminDesignColors.secondaryText),
      const SizedBox(width: 4),
      Text(
        label,
        style: const TextStyle(
          color: AdminDesignColors.secondaryText,
          fontSize: 10,
        ),
      ),
    ],
  );
}
