import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/core/back_navigation.dart';
import 'package:metalift_mobile/core/constants/meta_lift_design_tokens.dart';
import 'package:metalift_mobile/modules/shared/workspace_navigation_selection_scope.dart';

/// Mục điều hướng shell cho từng vai trò.
///
/// Chứa nhãn và icon; branch hiện tại do [StatefulNavigationShell] quản lý.
class RoleWorkspaceDestination {
  /// Tạo cấu hình hiển thị cho một tab role.
  const RoleWorkspaceDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  /// Nhãn hiển thị bên dưới icon trong navigation bar.
  final String label;

  /// Icon dùng khi tab chưa được chọn.
  final IconData icon;

  /// Icon dùng khi tab đang được chọn.
  final IconData selectedIcon;
}

/// Bottom navigation dùng chung cho Sale, Kỹ thuật và Khách hàng.
///
/// Header cung cấp thông báo/tài khoản; vùng giữa hiển thị branch hiện hành.
class RoleWorkspaceShell extends StatelessWidget {
  /// Gắn navigator với danh sách tab và các callback do app inject.
  const RoleWorkspaceShell({
    required this.navigationShell,
    required this.currentLocation,
    required this.branchRootPaths,
    required this.destinations,
    required this.roleLabel,
    required this.onNotifications,
    required this.onProfile,
    required this.onLogout,
    super.key,
  });

  /// Navigator shell quản lý branch route và chỉ số tab hiện tại.
  final StatefulNavigationShell navigationShell;

  /// Path hiện tại để phân biệt route gốc và màn hình con.
  final String currentLocation;

  /// Path gốc của các branch theo thứ tự tab.
  final List<String> branchRootPaths;

  /// Các tab role theo thứ tự branch trong router.
  final List<RoleWorkspaceDestination> destinations;

  /// Tên role hiển thị trong header và avatar.
  final String roleLabel;

  /// Callback mở trung tâm thông báo.
  final VoidCallback onNotifications;

  /// Callback mở hồ sơ cá nhân từ menu tài khoản.
  final VoidCallback onProfile;

  /// Callback đăng xuất từ menu tài khoản.
  final VoidCallback onLogout;

  /// Dựng header role, branch navigator và bottom navigation.
  @override
  Widget build(BuildContext context) => WorkspaceBackNavigation(
    currentIndex: navigationShell.currentIndex,
    onGoBranch: (index, {required initialLocation}) =>
        navigationShell.goBranch(index, initialLocation: initialLocation),
    currentLocation: currentLocation,
    branchRootPaths: branchRootPaths,
    builder: (context, onSelectBranch) {
      final width = MediaQuery.sizeOf(context).width;
      final compact = width < 800;
      final extended = width >= 1200;
      final rail = NavigationRail(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: onSelectBranch,
        extended: extended,
        labelType: extended ? null : NavigationRailLabelType.selected,
        minExtendedWidth: 224,
        backgroundColor: MetaLiftDesignTokens.surface,
        indicatorColor: const Color(0xFFE8E8EB),
        groupAlignment: -0.8,
        leading: extended
            ? Padding(
                padding: const EdgeInsets.fromLTRB(18, 22, 18, 28),
                child: Row(
                  children: [
                    const Icon(
                      Icons.elevator_rounded,
                      color: MetaLiftDesignTokens.gold,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'META LIFT',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
              )
            : null,
        destinations: [
          for (final destination in destinations)
            NavigationRailDestination(
              icon: Icon(destination.icon),
              selectedIcon: Icon(destination.selectedIcon),
              label: Text(destination.label),
            ),
        ],
      );
      return Scaffold(
        backgroundColor: MetaLiftDesignTokens.background,
        body: Row(
          children: [
            if (!compact)
              DecoratedBox(
                decoration: const BoxDecoration(
                  border: Border(
                    right: BorderSide(color: MetaLiftDesignTokens.border),
                  ),
                ),
                child: rail,
              ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1600),
                  child: SafeArea(
                    bottom: false,
                    child: Column(
                      children: [
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            20,
                            8,
                            extended ? 28 : 16,
                            8,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                alignment: Alignment.center,
                                decoration: const BoxDecoration(
                                  color: MetaLiftDesignTokens.obsidian,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  _roleInitials(roleLabel),
                                  style: const TextStyle(
                                    color: MetaLiftDesignTokens.gold,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Text(
                                  'Meta Lift • $roleLabel',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: MetaLiftDesignTokens.secondaryText,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Tin nhắn',
                                onPressed: () => context.push('/shared/chat'),
                                icon: const Icon(Icons.chat_bubble_outline),
                              ),
                              IconButton(
                                tooltip: 'Thông báo',
                                onPressed: onNotifications,
                                icon: const Icon(
                                  Icons.notifications_none_rounded,
                                ),
                              ),
                              PopupMenuButton<String>(
                                tooltip: 'Tài khoản',
                                onSelected: (value) {
                                  if (value == 'profile') onProfile();
                                  if (value == 'logout') onLogout();
                                },
                                itemBuilder: (context) => const [
                                  PopupMenuItem(
                                    value: 'profile',
                                    child: ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      leading: Icon(
                                        Icons.person_outline_rounded,
                                      ),
                                      title: Text('Hồ sơ cá nhân'),
                                    ),
                                  ),
                                  PopupMenuItem(
                                    value: 'logout',
                                    child: ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      leading: Icon(Icons.logout_rounded),
                                      title: Text('Đăng xuất'),
                                    ),
                                  ),
                                ],
                                icon: const Icon(Icons.account_circle_outlined),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: WorkspaceNavigationSelectionScope(
                            selectedBranch: navigationShell.currentIndex,
                            child: navigationShell,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: compact
            ? DecoratedBox(
                decoration: const BoxDecoration(
                  color: MetaLiftDesignTokens.surface,
                  border: Border(
                    top: BorderSide(color: MetaLiftDesignTokens.border),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: NavigationBar(
                    selectedIndex: navigationShell.currentIndex,
                    backgroundColor: MetaLiftDesignTokens.surface,
                    indicatorColor: const Color(0xFFE8E8EB),
                    height: 68,
                    onDestinationSelected: onSelectBranch,
                    destinations: [
                      for (final destination in destinations)
                        NavigationDestination(
                          icon: Icon(destination.icon),
                          selectedIcon: Icon(destination.selectedIcon),
                          label: destination.label,
                        ),
                    ],
                  ),
                ),
              )
            : null,
      );
    },
  );

  /// Lấy chữ viết tắt hiển thị trong avatar của header.
  static String _roleInitials(String role) => switch (role) {
    'Sale' => 'S',
    'Kỹ thuật' => 'KT',
    'Khách hàng' => 'KH',
    _ => 'ML',
  };
}
