import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:metalift_mobile/core/back_navigation.dart';
import 'package:metalift_mobile/core/constants/meta_lift_design_tokens.dart';
import 'package:metalift_mobile/modules/admin/admin_models.dart';

/// Nền và card dùng chung theo bộ thiết kế Admin Meta Lift.
class AdminDesignColors {
  /// Nền màn hình.
  static const background = MetaLiftDesignTokens.background;

  /// Nền card.
  static const surface = MetaLiftDesignTokens.surface;

  /// Màu chữ chính.
  static const text = MetaLiftDesignTokens.text;

  /// Màu chữ phụ.
  static const secondaryText = MetaLiftDesignTokens.secondaryText;

  /// Màu nhấn vàng.
  static const gold = MetaLiftDesignTokens.gold;

  /// Màu viền card.
  static const border = MetaLiftDesignTokens.border;

  /// Màu lỗi.
  static const danger = MetaLiftDesignTokens.error;

  /// Màu thành công.
  static const success = MetaLiftDesignTokens.success;

  /// Màu xanh.
  static const blue = MetaLiftDesignTokens.link;

  /// Surface tối dùng cho thẻ nổi bật.
  static const darkSurface = MetaLiftDesignTokens.obsidian;
}

/// Shell điều hướng bốn tab Admin, luôn giữ điều hướng ở cuối màn hình.
class AdminWorkspaceShell extends StatelessWidget {
  /// Tạo shell với StatefulNavigationShell của go_router.
  const AdminWorkspaceShell({
    required this.navigationShell,
    required this.currentLocation,
    super.key,
  });

  /// Navigator shell có trạng thái riêng cho từng tab.
  final StatefulNavigationShell navigationShell;

  /// Path hiện tại để phân biệt route gốc và màn hình con.
  final String currentLocation;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < 800;
    final extended = width >= 1200;
    const destinations = [
      NavigationRailDestination(
        icon: Icon(Icons.dashboard_outlined),
        selectedIcon: Icon(Icons.dashboard),
        label: Text('Tổng quan'),
      ),
      NavigationRailDestination(
        icon: Icon(Icons.apartment_outlined),
        selectedIcon: Icon(Icons.apartment),
        label: Text('Dự án'),
      ),
      NavigationRailDestination(
        icon: Icon(Icons.groups_outlined),
        selectedIcon: Icon(Icons.groups),
        label: Text('Nhân sự'),
      ),
      NavigationRailDestination(
        icon: Icon(Icons.smart_toy_outlined),
        selectedIcon: Icon(Icons.smart_toy),
        label: Text('Trợ lý AI'),
      ),
      NavigationRailDestination(
        icon: Icon(Icons.apps_outlined),
        selectedIcon: Icon(Icons.apps_rounded),
        label: Text('Tính năng'),
      ),
    ];
    return WorkspaceBackNavigation(
      currentIndex: navigationShell.currentIndex,
      onGoBranch: (index, {required initialLocation}) =>
          navigationShell.goBranch(index, initialLocation: initialLocation),
      currentLocation: currentLocation,
      branchRootPaths: const [
        '/admin',
        '/admin/projects',
        '/admin/employees',
        '/admin/ai',
        '/admin/features',
      ],
      builder: (context, onSelectBranch) => Scaffold(
        backgroundColor: AdminDesignColors.background,
        body: Row(
          children: [
            if (!compact)
              DecoratedBox(
                decoration: const BoxDecoration(
                  border: Border(
                    right: BorderSide(color: AdminDesignColors.border),
                  ),
                ),
                child: NavigationRail(
                  selectedIndex: navigationShell.currentIndex,
                  onDestinationSelected: onSelectBranch,
                  extended: extended,
                  labelType: extended ? null : NavigationRailLabelType.selected,
                  minExtendedWidth: 224,
                  backgroundColor: AdminDesignColors.surface,
                  indicatorColor: const Color(0xFFE8E8EB),
                  groupAlignment: -0.8,
                  leading: extended
                      ? const Padding(
                          padding: EdgeInsets.fromLTRB(18, 22, 18, 28),
                          child: Row(
                            children: [
                              Icon(
                                Icons.elevator_rounded,
                                color: AdminDesignColors.gold,
                              ),
                              SizedBox(width: 10),
                              Text('META LIFT'),
                            ],
                          ),
                        )
                      : null,
                  destinations: destinations,
                ),
              ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1600),
                  child: navigationShell,
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: compact
            ? DecoratedBox(
                decoration: const BoxDecoration(
                  color: AdminDesignColors.surface,
                  border: Border(
                    top: BorderSide(color: AdminDesignColors.border),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: NavigationBar(
                    selectedIndex: navigationShell.currentIndex,
                    backgroundColor: AdminDesignColors.surface,
                    indicatorColor: const Color(0xFFE8E8EB),
                    height: 68,
                    onDestinationSelected: onSelectBranch,
                    destinations: const [
                      NavigationDestination(
                        icon: Icon(Icons.dashboard_outlined),
                        selectedIcon: Icon(Icons.dashboard),
                        label: 'Tổng quan',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.apartment_outlined),
                        selectedIcon: Icon(Icons.apartment),
                        label: 'Dự án',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.groups_outlined),
                        selectedIcon: Icon(Icons.groups),
                        label: 'Nhân sự',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.smart_toy_outlined),
                        selectedIcon: Icon(Icons.smart_toy),
                        label: 'Trợ lý AI',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.apps_outlined),
                        selectedIcon: Icon(Icons.apps_rounded),
                        label: 'Tính năng',
                      ),
                    ],
                  ),
                ),
              )
            : null,
      ),
    );
  }
}

/// Giới hạn chiều rộng, cuộn nội dung và giữ padding của màn mobile.
class AdminPageContainer extends StatelessWidget {
  /// Tạo vùng nội dung cuộn có chiều rộng phù hợp mobile/tablet.
  const AdminPageContainer({required this.children, super.key});

  /// Các section trên màn.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1440),
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              MediaQuery.sizeOf(context).width >= 1200 ? 32 : 16,
              14,
              MediaQuery.sizeOf(context).width >= 1200 ? 32 : 16,
              26,
            ),
            children: children,
          ),
        ),
      ),
    );
  }
}

/// Header gốc dùng tên Admin và lối tắt thông báo.
class AdminTopHeader extends StatelessWidget {
  /// Tạo header của các tab gốc.
  const AdminTopHeader({
    required this.session,
    required this.onNotifications,
    this.onLogout,
    this.unreadCount,
    super.key,
  });

  /// Phiên Admin đã xác thực.
  final AdminSessionModel session;

  /// Mở màn Thông báo.
  final VoidCallback onNotifications;

  /// Xóa phiên và quay lại đăng nhập.
  final VoidCallback? onLogout;

  /// Số thông báo chưa đọc nếu đã có dữ liệu.
  final int? unreadCount;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AdminDesignColors.darkSurface,
            shape: BoxShape.circle,
          ),
          child: const Text(
            'ML',
            style: TextStyle(
              color: AdminDesignColors.gold,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            '${session.displayName} • Admin',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AdminDesignColors.secondaryText,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Stack(
          clipBehavior: Clip.none,
          children: [
            Material(
              color: AdminDesignColors.surface,
              shape: const CircleBorder(
                side: BorderSide(color: AdminDesignColors.border),
              ),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onNotifications,
                child: const SizedBox(
                  width: 38,
                  height: 38,
                  child: Icon(
                    Icons.notifications_none,
                    size: 21,
                    color: AdminDesignColors.text,
                  ),
                ),
              ),
            ),
            if ((unreadCount ?? 0) > 0)
              Positioned(
                right: -3,
                top: -3,
                child: Container(
                  constraints: const BoxConstraints(
                    minWidth: 17,
                    minHeight: 17,
                  ),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: const BoxDecoration(
                    color: AdminDesignColors.danger,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    unreadCount! > 99 ? '99+' : '$unreadCount',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        ),
        if (onLogout != null)
          PopupMenuButton<String>(
            tooltip: 'Tài khoản',
            onSelected: (value) {
              if (value == 'chat') context.push('/shared/chat');
              if (value == 'profile') context.go('/admin/profile');
              if (value == 'logout') {
                onLogout!();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem<String>(value: 'chat', child: Text('Tin nhắn')),
              PopupMenuItem<String>(
                value: 'profile',
                child: Row(
                  children: [
                    Icon(Icons.person_outline_rounded, size: 18),
                    SizedBox(width: 9),
                    Text('Hồ sơ cá nhân'),
                  ],
                ),
              ),
              PopupMenuItem<String>(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout, size: 18),
                    SizedBox(width: 9),
                    Text('Đăng xuất'),
                  ],
                ),
              ),
            ],
            icon: const Icon(Icons.more_vert, color: AdminDesignColors.text),
          ),
      ],
    );
  }
}

/// Header gọn cho màn chi tiết và màn thông báo.
class AdminDetailHeader extends StatelessWidget {
  /// Tạo hàng nút quay lại và trạng thái bên phải.
  const AdminDetailHeader({required this.onBack, this.trailing, super.key});

  /// Quay về màn trước.
  final VoidCallback onBack;

  /// Badge hoặc action phụ.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Material(
          color: AdminDesignColors.surface,
          shape: const CircleBorder(
            side: BorderSide(color: AdminDesignColors.border),
          ),
          child: IconButton(
            tooltip: 'Quay lại',
            onPressed: onBack,
            icon: const Icon(Icons.chevron_left),
            visualDensity: VisualDensity.compact,
          ),
        ),
        const Spacer(),
        ?trailing,
      ],
    );
  }
}

/// Tiêu đề section có thể kèm mô tả phụ hoặc thao tác.
class AdminSectionHeader extends StatelessWidget {
  /// Tạo tiêu đề section.
  const AdminSectionHeader({
    required this.title,
    this.trailing,
    this.subtitle,
    super.key,
  });

  /// Tên section.
  final String title;

  /// Văn bản ngắn ở mép phải.
  final String? trailing;

  /// Mô tả tùy chọn.
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AdminDesignColors.text,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 3),
                Text(
                  subtitle!,
                  style: const TextStyle(
                    color: AdminDesignColors.secondaryText,
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null)
          Text(
            trailing!,
            style: const TextStyle(
              color: AdminDesignColors.secondaryText,
              fontSize: 12,
            ),
          ),
      ],
    );
  }
}

/// Card trắng viền mảnh dùng chung trong các màn Admin.
class AdminCard extends StatelessWidget {
  /// Tạo card có padding mặc định.
  const AdminCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    super.key,
  });

  /// Nội dung card.
  final Widget child;

  /// Padding bên trong.
  final EdgeInsetsGeometry padding;

  /// Hành động tùy chọn khi chạm.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AdminDesignColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AdminDesignColors.border),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0A000000),
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Badge trạng thái có màu theo loại.
class AdminStatusBadge extends StatelessWidget {
  /// Tạo badge với màu nền và chữ.
  const AdminStatusBadge({
    required this.label,
    this.kind = AdminStatusKind.neutral,
    super.key,
  });

  /// Nhãn hiển thị.
  final String label;

  /// Nhóm màu trạng thái.
  final AdminStatusKind kind;

  @override
  Widget build(BuildContext context) {
    final colors = switch (kind) {
      AdminStatusKind.success => (
        const Color(0xFFE8F8EE),
        AdminDesignColors.success,
      ),
      AdminStatusKind.warning => (
        const Color(0xFFFEF7E6),
        const Color(0xFF8A5A00),
      ),
      AdminStatusKind.danger => (
        const Color(0xFFFFE5E7),
        AdminDesignColors.danger,
      ),
      AdminStatusKind.info => (const Color(0xFFE8F2FF), AdminDesignColors.blue),
      AdminStatusKind.neutral => (
        const Color(0xFFEFEFF2),
        AdminDesignColors.secondaryText,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colors.$1,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: colors.$2,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Nhóm loại badge trạng thái.
enum AdminStatusKind { neutral, success, warning, danger, info }

/// Khối loading, lỗi hoặc danh sách trống.
class AdminStateMessage extends StatelessWidget {
  /// Tạo trạng thái có thể retry.
  const AdminStateMessage({
    required this.message,
    this.isLoading = false,
    this.onRetry,
    super.key,
  });

  /// Mô tả trạng thái.
  final String message;

  /// Đang chờ dữ liệu.
  final bool isLoading;

  /// Thử tải lại.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 44, horizontal: 20),
      child: Column(
        children: [
          if (isLoading)
            const CircularProgressIndicator(strokeWidth: 2.5)
          else
            Icon(
              onRetry == null ? Icons.inbox_outlined : Icons.cloud_off_outlined,
              size: 32,
              color: AdminDesignColors.secondaryText,
            ),
          const SizedBox(height: 14),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AdminDesignColors.secondaryText,
              fontSize: 14,
              height: 1.4,
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Thử lại'),
            ),
          ],
        ],
      ),
    );
  }
}

/// Nút đen bo tròn theo bộ thiết kế Admin.
class AdminPrimaryButton extends StatelessWidget {
  /// Tạo nút chính.
  const AdminPrimaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    super.key,
  });

  /// Nội dung nút.
  final String label;

  /// Thao tác khi nhấn.
  final VoidCallback? onPressed;

  /// Icon đầu nút.
  final IconData? icon;

  /// Đang gửi request.
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: isLoading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AdminDesignColors.darkSurface,
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0xFF77777B),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          shape: const StadiumBorder(),
        ),
        icon: isLoading
            ? const SizedBox(
                width: 17,
                height: 17,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Icon(icon ?? Icons.check_circle_outline, size: 18),
        label: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      ),
    );
  }
}

/// Định dạng thời điểm backend theo giờ thiết bị.
String adminFormatDate(String? raw, {String pattern = 'dd/MM/yyyy • HH:mm'}) {
  if (raw == null || raw.isEmpty) {
    return 'Chưa có thời điểm';
  }
  final date = DateTime.tryParse(raw);
  if (date == null) {
    return raw;
  }
  return DateFormat(pattern).format(date.toLocal());
}

/// Tên tiếng Việt của các stage dự án backend.
String adminStageLabel(String stage) => switch (stage) {
  'HANDOVER' => 'Chờ phân công',
  'INITIAL_SURVEY' => 'Khảo sát đầu tiên',
  'CONSTRUCTION_TO_OH' => 'Hố pit & OH',
  'INSTALLATION' => 'Đang lắp đặt',
  'COMPLETED' => 'Hoàn thành',
  _ => 'Chưa phân loại',
};

/// Màu phù hợp với stage dự án.
AdminStatusKind adminStageKind(String stage, {required bool isOverdue}) {
  if (isOverdue) {
    return AdminStatusKind.danger;
  }
  return switch (stage) {
    'COMPLETED' => AdminStatusKind.success,
    'INSTALLATION' => AdminStatusKind.info,
    'CONSTRUCTION_TO_OH' => AdminStatusKind.warning,
    _ => AdminStatusKind.neutral,
  };
}

/// Tên hiển thị của loại nhân sự backend.
String adminEmployeeRoleLabel(String role) => switch (role) {
  'SALE' => 'Sale',
  'TECHNICIAN' => 'Kỹ thuật',
  _ => 'Nhân sự',
};

/// Mở màn Thông báo từ header.
void openAdminNotifications(BuildContext context) {
  context.push('/admin/notifications');
}
