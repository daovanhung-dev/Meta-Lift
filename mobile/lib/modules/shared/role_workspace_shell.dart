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
    required this.onNotifications,
    super.key,
  });

  final StatefulNavigationShell navigationShell;
  final List<RoleWorkspaceDestination> destinations;
  final VoidCallback onNotifications;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: MetaLiftDesignTokens.background,
    body: navigationShell,
    bottomNavigationBar: DecoratedBox(
      decoration: const BoxDecoration(
        color: MetaLiftDesignTokens.surface,
        border: Border(top: BorderSide(color: MetaLiftDesignTokens.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(right: 12, top: 2),
              child: TextButton.icon(
                onPressed: onNotifications,
                icon: const Icon(Icons.notifications_none_rounded, size: 18),
                label: const Text('Thông báo'),
              ),
            ),
          ),
          SafeArea(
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
        ],
      ),
    ),
  );
}
