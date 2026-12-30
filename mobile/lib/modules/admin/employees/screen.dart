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
  bool _creating = false;
  final Set<String> _updatingStatusFor = {};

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

  Future<void> _createEmployee() async {
    final draft = await showDialog<_EmployeeCreateDraft>(
      context: context,
      builder: (context) => const _EmployeeCreateDialog(),
    );
    if (draft == null || !mounted) return;

    setState(() => _creating = true);
    try {
      final created = await widget.controller.createEmployee(
        displayName: draft.displayName,
        role: draft.role,
        username: draft.username,
        phone: draft.phone,
        password: draft.password,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Đã tạo tài khoản ${created['displayName'] ?? draft.displayName}.',
          ),
        ),
      );
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _updateEmployeeStatus(AdminEmployeeModel employee) async {
    final isActive = !employee.isActive;
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => _EmployeeStatusDialog(isActive: isActive),
    );
    if (reason == null || !mounted) return;

    setState(() => _updatingStatusFor.add(employee.employeeId));
    try {
      final updated = await widget.controller.updateEmployeeStatus(
        employeeId: employee.employeeId,
        isActive: isActive,
        reason: reason,
      );
      if (!mounted) return;
      final sessionsRevoked = updated['sessionsRevoked'] is num
          ? (updated['sessionsRevoked'] as num).toInt()
          : 0;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isActive
                ? 'Đã mở khóa tài khoản ${employee.displayName}.'
                : sessionsRevoked > 0
                ? 'Đã khóa tài khoản ${employee.displayName} và thu hồi $sessionsRevoked phiên đăng nhập.'
                : 'Đã khóa tài khoản ${employee.displayName}. Không có phiên đăng nhập cần thu hồi.',
          ),
        ),
      );
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) {
        setState(() => _updatingStatusFor.remove(employee.employeeId));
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
        AdminCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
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
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Tạo tài khoản cho nhân viên Sale hoặc Kỹ thuật.',
                style: TextStyle(
                  color: AdminDesignColors.secondaryText,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: _creating ? null : _createEmployee,
                  icon: _creating
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.person_add_alt_1),
                  label: Text(_creating ? 'Đang tạo…' : 'Thêm nhân sự'),
                ),
              ),
            ],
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
              statusUpdating: _updatingStatusFor.contains(employee.employeeId),
              onToggleStatus: () => _updateEmployeeStatus(employee),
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

class _EmployeeCreateDraft {
  const _EmployeeCreateDraft({
    required this.displayName,
    required this.role,
    required this.password,
    this.username,
    this.phone,
  });

  final String displayName;
  final String role;
  final String password;
  final String? username;
  final String? phone;
}

class _EmployeeCreateDialog extends StatefulWidget {
  const _EmployeeCreateDialog();

  @override
  State<_EmployeeCreateDialog> createState() => _EmployeeCreateDialogState();
}

class _EmployeeCreateDialogState extends State<_EmployeeCreateDialog> {
  final _formKey = GlobalKey<FormState>();
  final _displayNameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  String _role = 'SALE';
  bool _showPassword = false;

  @override
  void dispose() {
    _displayNameController.dispose();
    _usernameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tạo tài khoản nhân sự'),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _displayNameController,
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  maxLength: 255,
                  decoration: const InputDecoration(labelText: 'Họ và tên *'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Nhập họ và tên.'
                      : null,
                ),
                DropdownButtonFormField<String>(
                  initialValue: _role,
                  decoration: const InputDecoration(labelText: 'Vai trò *'),
                  items: const [
                    DropdownMenuItem(value: 'SALE', child: Text('Sale')),
                    DropdownMenuItem(
                      value: 'TECHNICIAN',
                      child: Text('Kỹ thuật'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _role = value);
                  },
                ),
                TextFormField(
                  controller: _usernameController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Tên đăng nhập',
                    helperText: 'Nhập tên đăng nhập hoặc số điện thoại.',
                  ),
                  validator: (value) {
                    if ((value == null || value.trim().isEmpty) &&
                        _phoneController.text.trim().isEmpty) {
                      return 'Cần có tên đăng nhập hoặc số điện thoại.';
                    }
                    return null;
                  },
                ),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Số điện thoại',
                    helperText: 'Tùy chọn nếu đã nhập tên đăng nhập.',
                  ),
                ),
                TextFormField(
                  controller: _passwordController,
                  obscureText: !_showPassword,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.newPassword],
                  decoration: InputDecoration(
                    labelText: 'Mật khẩu khởi tạo *',
                    helperText: 'Tối thiểu 12 ký tự.',
                    suffixIcon: IconButton(
                      tooltip: _showPassword ? 'Ẩn mật khẩu' : 'Hiện mật khẩu',
                      onPressed: () =>
                          setState(() => _showPassword = !_showPassword),
                      icon: Icon(
                        _showPassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                    ),
                  ),
                  validator: (value) => value == null || value.length < 12
                      ? 'Mật khẩu cần ít nhất 12 ký tự.'
                      : null,
                ),
                TextFormField(
                  controller: _confirmPasswordController,
                  obscureText: !_showPassword,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Nhập lại mật khẩu *',
                  ),
                  validator: (value) => value != _passwordController.text
                      ? 'Mật khẩu nhập lại chưa khớp.'
                      : null,
                  onFieldSubmitted: (_) => _submit(),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Tạo tài khoản')),
      ],
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      _EmployeeCreateDraft(
        displayName: _displayNameController.text.trim(),
        role: _role,
        username: _usernameController.text.trim(),
        phone: _phoneController.text.trim(),
        password: _passwordController.text,
      ),
    );
  }
}

class _EmployeeStatusDialog extends StatefulWidget {
  const _EmployeeStatusDialog({required this.isActive});

  final bool isActive;

  @override
  State<_EmployeeStatusDialog> createState() => _EmployeeStatusDialogState();
}

class _EmployeeStatusDialogState extends State<_EmployeeStatusDialog> {
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final action = widget.isActive ? 'Mở khóa' : 'Khóa';
    return AlertDialog(
      title: Text('$action tài khoản?'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.isActive
                    ? 'Tài khoản sẽ đăng nhập lại được sau khi mở khóa.'
                    : 'Hệ thống sẽ thu hồi các phiên đăng nhập hiện tại. Nếu nhân viên còn công việc đang mở, máy chủ sẽ từ chối thao tác.',
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _reasonController,
                autofocus: true,
                maxLength: 1000,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Lý do *',
                  hintText: 'Nhập lý do thay đổi trạng thái tài khoản.',
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Nhập lý do trước khi tiếp tục.'
                    : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(widget.isActive ? 'Mở khóa tài khoản' : 'Khóa tài khoản'),
        ),
      ],
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, _reasonController.text.trim());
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
  const _EmployeeCard({
    required this.employee,
    required this.onTap,
    required this.onToggleStatus,
    required this.statusUpdating,
  });

  final AdminEmployeeModel employee;
  final VoidCallback onTap;
  final VoidCallback onToggleStatus;
  final bool statusUpdating;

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
                    onPressed: statusUpdating ? null : onToggleStatus,
                    icon: statusUpdating
                        ? const SizedBox(
                            width: 15,
                            height: 15,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            employee.isActive
                                ? Icons.lock_outline_rounded
                                : Icons.lock_open_outlined,
                            size: 15,
                          ),
                    label: Text(
                      statusUpdating
                          ? 'Đang cập nhật…'
                          : employee.isActive
                          ? 'Khóa tài khoản'
                          : 'Mở khóa tài khoản',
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
