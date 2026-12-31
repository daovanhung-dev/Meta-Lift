import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/admin/admin_models.dart';
import 'package:metalift_mobile/modules/admin/employees/controller.dart';
import 'package:metalift_mobile/modules/admin/shared/widgets.dart';

/// Danh sách Sale và Kỹ thuật kèm chỉ số hiệu suất chuẩn Apple Liquid Glass.
class AdminEmployeesScreen extends StatefulWidget {
  /// Tạo tab Nhân sự.
  const AdminEmployeesScreen({
    required this.controller,
    required this.session,
    this.onLogout,
    super.key,
  });

  final AdminEmployeesController controller;
  final AdminSessionModel session;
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
      final data = await widget.controller.loadEmployees(
        role: _role,
        query: _searchController.text,
      );
      if (mounted) setState(() => _data = data);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createEmployee() async {
    final draft = await showMlGlassSheet<_EmployeeCreateDraft>(
      context: context,
      title: 'Tạo tài khoản nhân sự',
      subtitle: 'Cấp tài khoản đăng nhập cho nhân viên Sale hoặc Kỹ thuật.',
      builder: (_) => const _EmployeeCreateSheet(),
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
      showMlToast(
        context,
        'Đã tạo tài khoản ${created['displayName'] ?? draft.displayName}.',
        kind: MlStatusKind.success,
      );
      await _load();
    } catch (error) {
      if (mounted) {
        showMlToast(context, error.toString(), kind: MlStatusKind.error);
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _updateEmployeeStatus(AdminEmployeeModel employee) async {
    final isActive = !employee.isActive;
    final reason = await showMlGlassSheet<String>(
      context: context,
      title: isActive ? 'Mở khóa tài khoản?' : 'Khóa tài khoản?',
      subtitle: employee.displayName,
      builder: (_) => _EmployeeStatusSheet(isActive: isActive),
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
      showMlToast(
        context,
        isActive
            ? 'Đã mở khóa tài khoản ${employee.displayName}.'
            : sessionsRevoked > 0
            ? 'Đã khóa tài khoản ${employee.displayName} và thu hồi $sessionsRevoked phiên đăng nhập.'
            : 'Đã khóa tài khoản ${employee.displayName}.',
        kind: MlStatusKind.success,
      );
      await _load();
    } catch (error) {
      if (mounted) {
        showMlToast(context, error.toString(), kind: MlStatusKind.error);
      }
    } finally {
      if (mounted) {
        setState(() => _updatingStatusFor.remove(employee.employeeId));
      }
    }
  }

  void _selectRole(String role) {
    setState(() => _role = role);
    unawaited(_load());
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.ml.colors;
    final data = _data;
    final employees = data?.employees.items ?? const <AdminEmployeeModel>[];

    return MlPageScaffold(
      title: 'Nhân sự',
      subtitle: 'Hiệu suất, đánh giá và khối lượng công việc đội ngũ.',
      showBackButton: false,
      onRefresh: _load,
      actions: [
        MlIconChip(
          icon: Icons.person_add_alt_1_rounded,
          tooltip: 'Thêm nhân sự',
          tinted: true,
          onPressed: _creating ? null : _createEmployee,
        ),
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
        MlMetricGrid(
          maxColumns: 2,
          items: [
            MlMetricData(
              label: 'Điểm chăm sóc Sale',
              value: data?.saleAverage == null
                  ? '—'
                  : '${data!.saleAverage!.toStringAsFixed(1)} điểm',
              icon: Icons.support_agent_outlined,
              accentColor: colors.gold,
            ),
            MlMetricData(
              label: 'Đánh giá Kỹ thuật',
              value: data?.technicianAverage == null
                  ? '—'
                  : '${data!.technicianAverage!.toStringAsFixed(1)} / 5',
              icon: Icons.engineering_outlined,
              accentColor: colors.accent,
            ),
          ],
        ),
        const SizedBox(height: MlSpacing.md),
        MlSearchField(
          controller: _searchController,
          hintText: 'Tìm tên hoặc số điện thoại',
          onSubmitted: (_) => _load(),
          onClear: _load,
        ),
        const SizedBox(height: MlSpacing.md),
        MlSegmentedControl<String>(
          options: const [
            MlSegmentOption(value: 'ALL', label: 'Tất cả'),
            MlSegmentOption(value: 'SALE', label: 'Sale'),
            MlSegmentOption(value: 'TECHNICIAN', label: 'Kỹ thuật'),
          ],
          selected: _role,
          onChanged: _selectRole,
        ),
        if (_error != null && data != null) ...[
          const SizedBox(height: MlSpacing.md),
          MlBanner(
            message: 'Làm mới thất bại: $_error',
            kind: MlStatusKind.error,
          ),
        ],
        const SizedBox(height: MlSpacing.lg),
        MlSectionHeader(
          'Danh sách nhân sự',
          trailingText: data == null ? null : '${data.employees.total} người',
        ),
        if (_loading && data == null)
          const MlLoadingState(label: 'Đang tải danh sách nhân sự…')
        else if (_error != null && data == null)
          MlErrorState(message: _error!, onRetry: _load)
        else if (employees.isEmpty)
          const MlEmptyState(
            title: 'Không có nhân sự khớp bộ lọc',
            message: 'Hãy đổi từ khóa hoặc chọn lại nhóm vai trò.',
            icon: Icons.groups_outlined,
          )
        else ...[
          for (final employee in employees) ...[
            _EmployeeCard(
              employee: employee,
              statusUpdating: _updatingStatusFor.contains(employee.employeeId),
              onToggleStatus: () => _updateEmployeeStatus(employee),
              onTap: () =>
                  context.push('/admin/employees/${employee.employeeId}'),
            ),
            const SizedBox(height: MlSpacing.sm),
          ],
          if (data != null && data.employees.totalPages > 1)
            Padding(
              padding: const EdgeInsets.only(top: MlSpacing.sm),
              child: Text(
                'Đang hiển thị trang ${data.employees.page}/${data.employees.totalPages}.',
                textAlign: TextAlign.center,
                style: context.ml.typography.caption1.copyWith(
                  color: colors.tertiaryLabel,
                ),
              ),
            ),
        ],
      ],
    );
  }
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
    final theme = context.ml;
    final colors = theme.colors;
    final isSale = employee.role == 'SALE';

    return MlCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              MlAvatar(
                initials: MlAvatar.initialsFrom(employee.displayName),
                size: 42,
                backgroundColor: isSale ? colors.goldSoft : colors.accentSoft,
                foregroundColor: isSale ? colors.gold : colors.accent,
              ),
              const SizedBox(width: MlSpacing.md),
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
                            style: theme.typography.headline.copyWith(
                              color: colors.label,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        MlStatusBadge(
                          label: employee.isActive ? 'Hoạt động' : 'Đã khóa',
                          kind: employee.isActive
                              ? MlStatusKind.success
                              : MlStatusKind.neutral,
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${isSale ? 'Sale' : 'Kỹ thuật'}${employee.phoneMasked == null ? '' : ' • ${employee.phoneMasked}'}',
                      style: theme.typography.caption1.copyWith(
                        color: colors.secondaryLabel,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: colors.tertiaryLabel,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              _MiniStat(
                icon: Icons.star_outline_rounded,
                label: employee.averageScore == null
                    ? 'Chưa có đánh giá'
                    : '${employee.averageScore!.toStringAsFixed(1)} điểm · ${employee.scoreCount} lượt',
              ),
              _MiniStat(
                icon: Icons.apartment_outlined,
                label: '${employee.activeProjectCount} dự án',
              ),
              if (!isSale)
                _MiniStat(
                  icon: Icons.event_available_outlined,
                  label: '${employee.upcomingVisitCount} lịch tới',
                ),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: MlButton(
              label: employee.isActive ? 'Khóa tài khoản' : 'Mở khóa tài khoản',
              icon: employee.isActive
                  ? Icons.lock_outline_rounded
                  : Icons.lock_open_rounded,
              variant: employee.isActive
                  ? MlButtonVariant.destructive
                  : MlButtonVariant.tonal,
              size: MlButtonSize.compact,
              isBusy: statusUpdating,
              onPressed: onToggleStatus,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.ml.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: colors.secondaryLabel),
        const SizedBox(width: 4),
        Text(
          label,
          style: context.ml.typography.caption1.tabular.copyWith(
            color: colors.secondaryLabel,
          ),
        ),
      ],
    );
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

class _EmployeeCreateSheet extends StatefulWidget {
  const _EmployeeCreateSheet();

  @override
  State<_EmployeeCreateSheet> createState() => _EmployeeCreateSheetState();
}

class _EmployeeCreateSheetState extends State<_EmployeeCreateSheet> {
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

  @override
  Widget build(BuildContext context) {
    final colors = context.ml.colors;
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MlSegmentedControl<String>(
            options: const [
              MlSegmentOption(value: 'SALE', label: 'Nhân viên Sale'),
              MlSegmentOption(value: 'TECHNICIAN', label: 'Kỹ thuật viên'),
            ],
            selected: _role,
            onChanged: (value) => setState(() => _role = value),
          ),
          const SizedBox(height: MlSpacing.md),
          MlTextField(
            controller: _displayNameController,
            label: 'Họ và tên *',
            textInputAction: TextInputAction.next,
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Nhập họ và tên.'
                : null,
          ),
          const SizedBox(height: MlSpacing.sm),
          MlTextField(
            controller: _usernameController,
            label: 'Tên đăng nhập',
            hint: 'Nhập tên đăng nhập hoặc số điện thoại',
            textInputAction: TextInputAction.next,
            autocorrect: false,
            enableSuggestions: false,
            validator: (value) {
              if ((value == null || value.trim().isEmpty) &&
                  _phoneController.text.trim().isEmpty) {
                return 'Cần có tên đăng nhập hoặc số điện thoại.';
              }
              return null;
            },
          ),
          const SizedBox(height: MlSpacing.sm),
          MlTextField(
            controller: _phoneController,
            label: 'Số điện thoại',
            hint: 'Tùy chọn nếu đã nhập tên đăng nhập',
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: MlSpacing.sm),
          MlTextField(
            controller: _passwordController,
            label: 'Mật khẩu khởi tạo *',
            hint: 'Tối thiểu 12 ký tự',
            obscureText: !_showPassword,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.newPassword],
            suffixIcon: IconButton(
              tooltip: _showPassword ? 'Ẩn mật khẩu' : 'Hiện mật khẩu',
              onPressed: () => setState(() => _showPassword = !_showPassword),
              icon: Icon(
                _showPassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: colors.secondaryLabel,
              ),
            ),
            validator: (value) => value == null || value.length < 12
                ? 'Mật khẩu cần ít nhất 12 ký tự.'
                : null,
          ),
          const SizedBox(height: MlSpacing.sm),
          MlTextField(
            controller: _confirmPasswordController,
            label: 'Nhập lại mật khẩu *',
            obscureText: !_showPassword,
            textInputAction: TextInputAction.done,
            validator: (value) => value != _passwordController.text
                ? 'Mật khẩu nhập lại chưa khớp.'
                : null,
            onFieldSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: MlSpacing.lg),
          Row(
            children: [
              Expanded(
                child: MlButton(
                  label: 'Hủy',
                  variant: MlButtonVariant.secondary,
                  onPressed: () => Navigator.pop(context),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: MlButton(
                  label: 'Tạo tài khoản',
                  icon: Icons.check_rounded,
                  onPressed: _submit,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmployeeStatusSheet extends StatefulWidget {
  const _EmployeeStatusSheet({required this.isActive});

  final bool isActive;

  @override
  State<_EmployeeStatusSheet> createState() => _EmployeeStatusSheetState();
}

class _EmployeeStatusSheetState extends State<_EmployeeStatusSheet> {
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, _reasonController.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MlBanner(
            message: widget.isActive
                ? 'Tài khoản sẽ đăng nhập lại được sau khi mở khóa.'
                : 'Hệ thống sẽ thu hồi các phiên đăng nhập hiện tại. Nếu nhân viên còn công việc đang mở, máy chủ sẽ từ chối thao tác.',
            kind: widget.isActive ? MlStatusKind.info : MlStatusKind.warning,
          ),
          const SizedBox(height: MlSpacing.md),
          MlTextField(
            controller: _reasonController,
            label: 'Lý do *',
            hint: 'Nhập lý do thay đổi trạng thái tài khoản.',
            maxLines: 3,
            minLines: 2,
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Nhập lý do trước khi tiếp tục.'
                : null,
          ),
          const SizedBox(height: MlSpacing.lg),
          Row(
            children: [
              Expanded(
                child: MlButton(
                  label: 'Hủy',
                  variant: MlButtonVariant.secondary,
                  onPressed: () => Navigator.pop(context),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: MlButton(
                  label: widget.isActive
                      ? 'Mở khóa tài khoản'
                      : 'Khóa tài khoản',
                  variant: widget.isActive
                      ? MlButtonVariant.primary
                      : MlButtonVariant.destructive,
                  onPressed: _submit,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
