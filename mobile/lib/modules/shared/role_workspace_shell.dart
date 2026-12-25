import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/core/constants/meta_lift_design_tokens.dart';

/// Mục điều hướng shell cho từng vai trò.
class RoleWorkspaceDestination {
  const RoleWorkspaceDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Bottom navigation dùng chung cho Sale, Kỹ thuật và Khách hàng.
class RoleWorkspaceShell extends StatelessWidget {
  const RoleWorkspaceShell({
    required this.navigationShell,
    required this.destinations,
    required this.roleLabel,
    this.identityName,
    required this.onNotifications,
    required this.onProfile,
    required this.onLogout,
    super.key,
  });

  final StatefulNavigationShell navigationShell;
  final List<RoleWorkspaceDestination> destinations;
  final String roleLabel;
  final String? identityName;
  final VoidCallback onNotifications;
  final VoidCallback onProfile;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: MetaLiftDesignTokens.background,
    body: SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 16, 8),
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
                    _identityInitials(identityName, roleLabel),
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
                    identityName?.trim().isNotEmpty == true
                        ? '${identityName!.trim()} • $roleLabel'
                        : 'Meta Lift • $roleLabel',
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
                  tooltip: 'Thông báo',
                  onPressed: onNotifications,
                  icon: const Icon(Icons.notifications_none_rounded),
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
                        leading: Icon(Icons.person_outline_rounded),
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
          Expanded(child: navigationShell),
        ],
      ),
    ),
    bottomNavigationBar: DecoratedBox(
      decoration: const BoxDecoration(
        color: MetaLiftDesignTokens.surface,
        border: Border(top: BorderSide(color: MetaLiftDesignTokens.border)),
      ),
      child: SafeArea(
        top: false,
        child: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          backgroundColor: MetaLiftDesignTokens.surface,
          indicatorColor: const Color(0xFFE8E8EB),
          height: 68,
          onDestinationSelected: (index) => navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          ),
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
    ),
  );

  static String _roleInitials(String role) => switch (role) {
    'Sale' => 'S',
    'Kỹ thuật' => 'KT',
    'Khách hàng' => 'KH',
    _ => 'ML',
  };

  static String _identityInitials(String? identityName, String role) {
    final parts = identityName
        ?.trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts == null || parts.isEmpty) return _roleInitials(role);
    if (parts.length == 1) {
      final name = parts.first;
      return name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
        .toUpperCase();
  }
}
