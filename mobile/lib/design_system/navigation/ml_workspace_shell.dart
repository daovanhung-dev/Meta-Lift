import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/core/back_navigation.dart';
import 'package:metalift_mobile/design_system/components/ml_avatar.dart';
import 'package:metalift_mobile/design_system/components/ml_button.dart';
import 'package:metalift_mobile/design_system/components/ml_menu.dart';
import 'package:metalift_mobile/design_system/components/ml_pressable.dart';
import 'package:metalift_mobile/design_system/layout/ml_page_scaffold.dart';
import 'package:metalift_mobile/design_system/materials/ml_ambient_ground.dart';
import 'package:metalift_mobile/design_system/materials/ml_background_extension.dart';
import 'package:metalift_mobile/design_system/materials/ml_liquid_glass.dart';
import 'package:metalift_mobile/design_system/materials/ml_scroll_edge.dart';
import 'package:metalift_mobile/design_system/theme/ml_theme_extension.dart';
import 'package:metalift_mobile/design_system/tokens/ml_motion.dart';
import 'package:metalift_mobile/design_system/tokens/ml_shapes.dart';
import 'package:metalift_mobile/design_system/tokens/ml_spacing.dart';
import 'package:metalift_mobile/modules/shared/workspace_navigation_selection_scope.dart';

/// Mục điều hướng thống nhất cho mọi vai trò trong `MlWorkspaceShell`.
@immutable
class MlNavDestination {
  /// Tạo một điểm đến tab/sidebar với nhãn ngắn, icon mặc định và icon đang chọn.
  const MlNavDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    this.badgeCount,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final int? badgeCount;
}

/// Shell điều hướng Apple Liquid Glass duy nhất cho toàn bộ 4 vai trò
/// (Admin, Sale, Kỹ thuật, Khách hàng) trên Phone, Tablet và Web.
///
/// - **Phone (`< 800dp`):** Floating Liquid Glass Capsule Tab Bar ở đáy màn hình,
///   nội dung cuộn trôi bên dưới kèm Scroll Edge Effect; chỉ tab đang chọn mang màu tint.
/// - **Tablet/Web (`>= 800dp`):** Edge-to-Edge Liquid Glass Sidebar có Background
///   Extension (không viền chia cứng 1px), hỗ trợ thu gọn/mở rộng, pill chọn màu tint.
class MlWorkspaceShell extends StatefulWidget {
  /// Dựng shell điều hướng thống nhất bọc `StatefulNavigationShell` của GoRouter.
  const MlWorkspaceShell({
    required this.navigationShell,
    required this.currentLocation,
    required this.branchRootPaths,
    required this.destinations,
    required this.roleLabel,
    required this.onNotifications,
    required this.onProfile,
    required this.onLogout,
    this.displayName,
    this.unreadNotificationCount,
    this.onChat,
    super.key,
  });

  final StatefulNavigationShell navigationShell;
  final String currentLocation;
  final List<String> branchRootPaths;
  final List<MlNavDestination> destinations;
  final String roleLabel;
  final String? displayName;
  final int? unreadNotificationCount;
  final VoidCallback onNotifications;
  final VoidCallback onProfile;
  final VoidCallback onLogout;
  final VoidCallback? onChat;

  @override
  State<MlWorkspaceShell> createState() => _MlWorkspaceShellState();
}

class _MlWorkspaceShellState extends State<MlWorkspaceShell> {
  bool _sidebarCollapsed = false;

  bool get _isOnRootTab => widget.branchRootPaths.contains(
    widget.currentLocation.split('?').first,
  );

  @override
  Widget build(BuildContext context) => WorkspaceBackNavigation(
    currentIndex: widget.navigationShell.currentIndex,
    onGoBranch: (index, {required initialLocation}) =>
        widget.navigationShell.goBranch(
          index,
          initialLocation: initialLocation,
        ),
    currentLocation: widget.currentLocation,
    branchRootPaths: widget.branchRootPaths,
    builder: (context, onSelectBranch) {
      final width = MediaQuery.sizeOf(context).width;
      final isCompact = width < MlSpacing.sidebarBreakpoint;
      final isWideDesktop = width >= MlSpacing.expandedSidebarBreakpoint;
      final showTopBar = _isOnRootTab;

      if (isCompact) {
        return _buildCompactPhoneShell(
          context: context,
          onSelectBranch: onSelectBranch,
          showTopBar: showTopBar,
        );
      }
      return _buildAdaptiveSidebarShell(
        context: context,
        onSelectBranch: onSelectBranch,
        isWideDesktop: isWideDesktop,
        showTopBar: showTopBar,
      );
    },
  );

  Widget _buildCompactPhoneShell({
    required BuildContext context,
    required ValueChanged<int> onSelectBranch,
    required bool showTopBar,
  }) {
    final bottomSafe = MediaQuery.paddingOf(context).bottom;
    final tabBarReserved =
        MlSpacing.floatingTabBarHeight +
        MlSpacing.floatingTabBarMargin +
        bottomSafe +
        8;

    return Scaffold(
      backgroundColor: context.ml.colors.ground,
      body: MlAmbientGround(
        child: Stack(
          children: [
            Positioned.fill(
              child: Column(
                children: [
                  if (showTopBar) _buildTopUtilityBar(context, compact: true),
                  Expanded(
                    child: MlWorkspaceChromeScope(
                      bottomInset: tabBarReserved,
                      hasTopShellChrome: showTopBar,
                      child: WorkspaceNavigationSelectionScope(
                        selectedBranch: widget.navigationShell.currentIndex,
                        child: widget.navigationShell,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const MlScrollEdgeEffect(
                    alignment: Alignment.bottomCenter,
                    height: 22,
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      12,
                      0,
                      12,
                      bottomSafe + MlSpacing.floatingTabBarMargin,
                    ),
                    child: _FloatingGlassTabBar(
                      destinations: widget.destinations,
                      selectedIndex: widget.navigationShell.currentIndex,
                      onSelect: onSelectBranch,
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

  Widget _buildAdaptiveSidebarShell({
    required BuildContext context,
    required ValueChanged<int> onSelectBranch,
    required bool isWideDesktop,
    required bool showTopBar,
  }) {
    final collapsed = _sidebarCollapsed || !isWideDesktop;
    final sidebarWidth = collapsed ? 84.0 : 252.0;

    return Scaffold(
      backgroundColor: context.ml.colors.ground,
      body: MlAmbientGround(
        child: Row(
          children: [
            AnimatedContainer(
              duration: MlMotion.resolveDuration(context, MlMotion.normal),
              curve: MlMotion.easeOut,
              width: sidebarWidth,
              child: _GlassSidebar(
                destinations: widget.destinations,
                selectedIndex: widget.navigationShell.currentIndex,
                onSelect: onSelectBranch,
                collapsed: collapsed,
                canToggle: isWideDesktop,
                onToggleCollapse: () =>
                    setState(() => _sidebarCollapsed = !_sidebarCollapsed),
                roleLabel: widget.roleLabel,
                displayName: widget.displayName,
              ),
            ),
            Expanded(
              child: Column(
                children: [
                  if (showTopBar) _buildTopUtilityBar(context, compact: false),
                  Expanded(
                    child: MlWorkspaceChromeScope(
                      bottomInset: 0,
                      hasTopShellChrome: showTopBar,
                      child: WorkspaceNavigationSelectionScope(
                        selectedBranch: widget.navigationShell.currentIndex,
                        child: widget.navigationShell,
                      ),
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

  Widget _buildTopUtilityBar(BuildContext context, {required bool compact}) {
    final theme = context.ml;
    final colors = theme.colors;
    final hPad = MlSpacing.pageHorizontalPadding(
      MediaQuery.sizeOf(context).width,
    );
    final headerName =
        widget.displayName != null && widget.displayName!.trim().isNotEmpty
        ? widget.displayName!
        : 'Meta Lift';

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 6),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: MlSpacing.contentMaxWidth,
            ),
            child: BackdropGroup(
              child: Row(
                children: [
                  if (compact) ...[
                    MlAvatar(
                      initials: _roleInitials(widget.roleLabel),
                      size: 36,
                      backgroundColor: colors.elevatedHero,
                      foregroundColor: colors.gold,
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          headerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.subheadEmphasized.copyWith(
                            color: colors.label,
                          ),
                        ),
                        Text(
                          widget.roleLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.caption2.copyWith(
                            color: colors.secondaryLabel,
                          ),
                        ),
                      ],
                    ),
                  ),
                  MlIconChip(
                    icon: Icons.chat_bubble_outline_rounded,
                    tooltip: 'Tin nhắn',
                    useBackdropGroup: true,
                    onPressed:
                        widget.onChat ?? () => context.push('/shared/chat'),
                  ),
                  const SizedBox(width: 6),
                  MlIconChip(
                    icon: Icons.notifications_none_rounded,
                    tooltip: 'Thông báo',
                    badgeCount: widget.unreadNotificationCount,
                    useBackdropGroup: true,
                    onPressed: widget.onNotifications,
                  ),
                  const SizedBox(width: 6),
                  MlGlassMenuButton<String>(
                    tooltip: 'Tài khoản',
                    icon: Icons.person_outline_rounded,
                    useBackdropGroup: true,
                    items: const [
                      MlMenuItem(
                        value: 'profile',
                        label: 'Hồ sơ & Hiển thị',
                        icon: Icons.tune_rounded,
                      ),
                      MlMenuItem(
                        value: 'logout',
                        label: 'Đăng xuất',
                        icon: Icons.logout_rounded,
                        destructive: true,
                      ),
                    ],
                    onSelected: (value) {
                      if (value == 'profile') widget.onProfile();
                      if (value == 'logout') widget.onLogout();
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static String _roleInitials(String role) => switch (role) {
    'Admin' => 'AD',
    'Sale' => 'SL',
    'Kỹ thuật' => 'KT',
    'Khách hàng' => 'KH',
    _ => 'ML',
  };
}

/// Floating Liquid Glass Capsule Tab Bar chuẩn iOS 26.
///
/// Thanh bar giữ sắc thái kính trung tính; duy nhất tab đang chọn có màu tint
/// trên icon & nhãn kèm pill nổi dịu phía sau.
class _FloatingGlassTabBar extends StatelessWidget {
  const _FloatingGlassTabBar({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelect,
  });

  final List<MlNavDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final duration = MlMotion.resolveDuration(context, MlMotion.fast);

    return MlGlassSurface(
      variant: MlGlassVariant.regular,
      borderRadius: MlShapes.pillRadius,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      child: SizedBox(
        height: MlSpacing.floatingTabBarHeight - 10,
        child: Row(
          children: [
            for (var i = 0; i < destinations.length; i++)
              Expanded(
                child: _TabPillItem(
                  destination: destinations[i],
                  selected: i == selectedIndex,
                  duration: duration,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onSelect(i);
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TabPillItem extends StatelessWidget {
  const _TabPillItem({
    required this.destination,
    required this.selected,
    required this.duration,
    required this.onTap,
  });

  final MlNavDestination destination;
  final bool selected;
  final Duration duration;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final fg = selected ? colors.accent : colors.secondaryLabel;

    return MlPressable(
      onTap: onTap,
      borderRadius: MlShapes.pillRadius,
      semanticLabel: destination.label,
      child: AnimatedContainer(
        duration: duration,
        curve: MlMotion.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? colors.accentSoft : Colors.transparent,
          borderRadius: MlShapes.pillRadius,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  selected ? destination.selectedIcon : destination.icon,
                  size: 22,
                  color: fg,
                ),
                if ((destination.badgeCount ?? 0) > 0)
                  Positioned(
                    right: -7,
                    top: -3,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: colors.systemRed,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              destination.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  (selected
                          ? theme.typography.caption2Emphasized
                          : theme.typography.caption2)
                      .copyWith(color: fg),
            ),
          ],
        ),
      ),
    );
  }
}

/// Edge-to-Edge Liquid Glass Sidebar chuẩn macOS 26 / iPadOS 26.
///
/// Không đường kẻ chia 1px cứng; sử dụng Background Extension để bề mặt kính tự phân tách,
/// dòng chọn dùng pill màu tint chữ trắng, dòng chưa chọn icon tint + chữ label, không chevron.
class _GlassSidebar extends StatelessWidget {
  const _GlassSidebar({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelect,
    required this.collapsed,
    required this.canToggle,
    required this.onToggleCollapse,
    required this.roleLabel,
    this.displayName,
  });

  final List<MlNavDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final bool collapsed;
  final bool canToggle;
  final VoidCallback onToggleCollapse;
  final String roleLabel;
  final String? displayName;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;

    return SafeArea(
      right: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 6, 12),
        child: MlBackgroundExtension(
          child: MlGlassSurface(
            variant: MlGlassVariant.text,
            borderRadius: MlShapes.panelRadius,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
            child: Column(
              crossAxisAlignment: collapsed
                  ? CrossAxisAlignment.center
                  : CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: collapsed
                      ? MainAxisAlignment.center
                      : MainAxisAlignment.spaceBetween,
                  children: [
                    if (!collapsed) ...[
                      const MlBrandMark(size: 34),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Meta Lift',
                              style: theme.typography.subheadEmphasized
                                  .copyWith(color: colors.label),
                            ),
                            Text(
                              roleLabel,
                              style: theme.typography.caption2.copyWith(
                                color: colors.secondaryLabel,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ] else
                      const MlBrandMark(size: 34),
                    if (canToggle && !collapsed)
                      MlIconChip(
                        icon: Icons.menu_open_rounded,
                        tooltip: 'Thu gọn thanh bên',
                        useGlass: false,
                        onPressed: onToggleCollapse,
                      ),
                  ],
                ),
                if (canToggle && collapsed) ...[
                  const SizedBox(height: 10),
                  MlIconChip(
                    icon: Icons.menu_rounded,
                    tooltip: 'Mở rộng thanh bên',
                    useGlass: false,
                    onPressed: onToggleCollapse,
                  ),
                ],
                const SizedBox(height: 18),
                if (!collapsed)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
                    child: Text(
                      'Không gian làm việc',
                      style: theme.typography.caption1Emphasized.copyWith(
                        color: colors.secondaryLabel,
                      ),
                    ),
                  ),
                Expanded(
                  child: ListView.separated(
                    itemCount: destinations.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 4),
                    itemBuilder: (context, index) {
                      final dest = destinations[index];
                      final selected = index == selectedIndex;
                      return MlPressable(
                        onTap: () => onSelect(index),
                        borderRadius: MlShapes.rowRadius,
                        tooltip: collapsed ? dest.label : null,
                        haptic: true,
                        child: AnimatedContainer(
                          duration: MlMotion.resolveDuration(
                            context,
                            MlMotion.fast,
                          ),
                          padding: EdgeInsets.symmetric(
                            horizontal: collapsed ? 0 : 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? colors.accent
                                : Colors.transparent,
                            borderRadius: MlShapes.rowRadius,
                          ),
                          child: Row(
                            mainAxisAlignment: collapsed
                                ? MainAxisAlignment.center
                                : MainAxisAlignment.start,
                            children: [
                              Icon(
                                selected ? dest.selectedIcon : dest.icon,
                                size: 20,
                                color: selected
                                    ? colors.onAccent
                                    : colors.accent,
                              ),
                              if (!collapsed) ...[
                                const SizedBox(width: 11),
                                Expanded(
                                  child: Text(
                                    dest.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style:
                                        (selected
                                                ? theme
                                                      .typography
                                                      .footnoteEmphasized
                                                : theme.typography.footnote)
                                            .copyWith(
                                              color: selected
                                                  ? colors.onAccent
                                                  : colors.label,
                                            ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
