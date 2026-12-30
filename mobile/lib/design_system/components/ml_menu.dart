import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/components/ml_button.dart';
import 'package:metalift_mobile/design_system/theme/ml_theme_extension.dart';
import 'package:metalift_mobile/design_system/tokens/ml_shapes.dart';

/// Một mục hành động trong `MlGlassMenuButton`, tuân thủ quy tắc icon đồng nhất của Apple HIG.
@immutable
class MlMenuItem<T> {
  /// Khai báo mục menu với giá trị, nhãn, icon và cờ phá hủy (đỏ).
  const MlMenuItem({
    required this.value,
    required this.label,
    required this.icon,
    this.destructive = false,
    this.enabled = true,
  });

  final T value;
  final String label;
  final IconData icon;
  final bool destructive;
  final bool enabled;
}

/// Nút mở menu nổi chuẩn Apple HIG: mọi mục trong cùng nhóm đều có icon nhất quán,
/// hành động phá hủy (Đăng xuất / Xóa) tự tách bằng đường kẻ mảnh và tô System Red.
class MlGlassMenuButton<T> extends StatelessWidget {
  /// Tạo nút icon tròn mở menu hành động ngữ cảnh.
  const MlGlassMenuButton({
    required this.items,
    required this.onSelected,
    this.icon = Icons.more_horiz_rounded,
    this.tooltip = 'Tùy chọn',
    this.useGlass = true,
    this.useBackdropGroup = false,
    super.key,
  });

  final List<MlMenuItem<T>> items;
  final ValueChanged<T> onSelected;
  final IconData icon;
  final String tooltip;
  final bool useGlass;
  final bool useBackdropGroup;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final regularItems = items.where((item) => !item.destructive).toList();
    final destructiveItems = items.where((item) => item.destructive).toList();

    return PopupMenuButton<T>(
      tooltip: tooltip,
      color: colors.surface,
      elevation: 14,
      shadowColor: colors.glassShadowColor,
      surfaceTintColor: Colors.transparent,
      shape: MlShapes.superellipse(
        MlShapes.radiusCard,
        side: BorderSide(color: colors.separator, width: 0.7),
      ),
      onSelected: onSelected,
      itemBuilder: (_) => [
        for (final item in regularItems)
          PopupMenuItem<T>(
            value: item.value,
            enabled: item.enabled,
            child: Row(
              children: [
                Icon(
                  item.icon,
                  size: 19,
                  color: item.enabled ? colors.label : colors.tertiaryLabel,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    item.label,
                    style: theme.typography.subhead.copyWith(
                      color: item.enabled ? colors.label : colors.tertiaryLabel,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (regularItems.isNotEmpty && destructiveItems.isNotEmpty)
          const PopupMenuDivider(height: 1),
        for (final item in destructiveItems)
          PopupMenuItem<T>(
            value: item.value,
            enabled: item.enabled,
            child: Row(
              children: [
                Icon(item.icon, size: 19, color: colors.error),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    item.label,
                    style: theme.typography.subheadEmphasized.copyWith(
                      color: colors.error,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
      child: IgnorePointer(
        child: MlIconChip(
          icon: icon,
          tooltip: tooltip,
          useGlass: useGlass,
          useBackdropGroup: useBackdropGroup,
          onPressed: () {},
        ),
      ),
    );
  }
}
