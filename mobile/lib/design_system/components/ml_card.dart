import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/components/ml_pressable.dart';
import 'package:metalift_mobile/design_system/theme/ml_theme_extension.dart';
import 'package:metalift_mobile/design_system/tokens/ml_shapes.dart';
import 'package:metalift_mobile/design_system/tokens/ml_spacing.dart';

/// Card nội dung đặc (Opaque Content Layer) theo chuẩn Apple HIG.
///
/// Tuyệt đối không dùng hiệu ứng kính và không dùng viền đặc 1px; độ sâu được tạo
/// bằng sự đối lập giữa bề mặt card và nền grouped cùng bóng mềm tinh tế.
class MlCard extends StatelessWidget {
  /// Tạo card nội dung đặc với padding, nền và callback chạm tùy chọn.
  const MlCard({
    required this.child,
    this.padding = const EdgeInsets.all(MlSpacing.lg),
    this.onTap,
    this.backgroundColor,
    this.radius = MlShapes.radiusCard,
    this.elevated = true,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final double radius;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final colors = context.ml.colors;
    final borderRadius = BorderRadius.all(Radius.circular(radius));
    final shape = MlShapes.superellipse(
      radius,
      side: colors.isHighContrast
          ? BorderSide(color: colors.opaqueSeparator, width: 1)
          : BorderSide.none,
    );

    final cardBody = Padding(padding: padding, child: child);

    final decorated = DecoratedBox(
      decoration: ShapeDecoration(
        color: backgroundColor ?? colors.surface,
        shape: shape,
        shadows: elevated && !colors.isHighContrast
            ? [
                BoxShadow(
                  color: colors.cardShadowColor,
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
                BoxShadow(
                  color: colors.cardShadowColor.withValues(alpha: 0.55),
                  blurRadius: 3,
                  offset: const Offset(0, 1),
                ),
              ]
            : null,
      ),
      child: cardBody,
    );

    if (onTap == null) return decorated;

    return MlPressable(
      onTap: onTap,
      borderRadius: borderRadius,
      haptic: true,
      child: decorated,
    );
  }
}

/// Thẻ spotlight nổi bật (bề mặt đặc tối sang trọng) cho khối ưu tiên trên Dashboard.
class MlHeroCard extends StatelessWidget {
  /// Tạo thẻ điểm nhấn với nhãn phụ, tiêu đề, mô tả và thanh tiến độ tùy chọn.
  const MlHeroCard({
    required this.title,
    this.eyebrow,
    this.subtitle,
    this.trailing,
    this.bottom,
    this.onTap,
    super.key,
  });

  final String title;
  final String? eyebrow;
  final String? subtitle;
  final Widget? trailing;
  final Widget? bottom;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;

    final body = DecoratedBox(
      decoration: ShapeDecoration(
        color: colors.elevatedHero,
        shape: MlShapes.superellipse(MlShapes.radiusPanel),
        shadows: [
          BoxShadow(
            color: colors.glassShadowColor.withValues(alpha: 0.28),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(MlSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (eyebrow != null || trailing != null)
              Row(
                children: [
                  if (eyebrow != null)
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: colors.gold,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              eyebrow!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.footnoteEmphasized
                                  .copyWith(color: colors.gold),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ?trailing,
                ],
              ),
            if (eyebrow != null || trailing != null)
              const SizedBox(height: MlSpacing.md),
            Text(
              title,
              style: theme.typography.title2Emphasized.copyWith(
                color: colors.onElevatedHero,
              ),
            ),
            if (subtitle != null && subtitle!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                subtitle!,
                style: theme.typography.footnote.copyWith(
                  color: colors.onElevatedHeroSecondary,
                ),
              ),
            ],
            if (bottom != null) ...[
              const SizedBox(height: MlSpacing.lg),
              bottom!,
            ],
          ],
        ),
      ),
    );

    if (onTap == null) return body;
    return MlPressable(
      onTap: onTap,
      borderRadius: MlShapes.panelRadius,
      haptic: true,
      child: body,
    );
  }
}

/// Nhóm danh sách kiểu Apple Inset Grouped với hairline 0.5px thụt lề sau icon.
class MlInsetGroup extends StatelessWidget {
  /// Gom danh sách các dòng con vào một khối đặc có ngăn cách mảnh.
  const MlInsetGroup({
    required this.children,
    this.dividerIndent = 56,
    this.padding = const EdgeInsets.symmetric(vertical: 4),
    super.key,
  });

  final List<Widget> children;

  /// Khoảng thụt lề trái của hairline separator (mặc định qua khỏi icon 40px + gap 16px).
  final double dividerIndent;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    final colors = context.ml.colors;
    final hairline = MlSpacing.hairline(context);

    return MlCard(
      padding: padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1)
              Padding(
                padding: EdgeInsets.only(left: dividerIndent, right: 16),
                child: SizedBox(
                  height: hairline,
                  width: double.infinity,
                  child: ColoredBox(color: colors.separator),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Một dòng chuẩn trong `MlInsetGroup` tuân thủ Apple HIG:
/// chevron chỉ hiện khi [showChevron] bật (dòng có điều hướng), icon đồng nhất theo nhóm.
class MlListRow extends StatelessWidget {
  /// Tạo dòng danh sách có icon/leading tùy chọn, tiêu đề, mô tả và trailing.
  const MlListRow({
    required this.title,
    this.subtitle,
    this.leading,
    this.icon,
    this.iconColor,
    this.iconBackground,
    this.trailing,
    this.showChevron,
    this.onTap,
    this.destructive = false,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final IconData? icon;
  final Color? iconColor;
  final Color? iconBackground;
  final Widget? trailing;
  final bool? showChevron;
  final VoidCallback? onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final effectiveChevron = showChevron ?? (onTap != null && trailing == null);
    final titleColor = destructive ? colors.error : colors.label;

    final leadingWidget = leading ??
        (icon != null
            ? Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: iconBackground ??
                      (destructive ? colors.errorSoft : colors.accentSoft),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  size: 18,
                  color: iconColor ??
                      (destructive ? colors.error : colors.accent),
                ),
              )
            : null);

    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 50),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            if (leadingWidget != null) ...[
              leadingWidget,
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: theme.typography.subheadEmphasized.copyWith(
                      color: titleColor,
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.footnote.copyWith(
                        color: colors.secondaryLabel,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 10),
              trailing!,
            ],
            if (effectiveChevron) ...[
              const SizedBox(width: 6),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: colors.tertiaryLabel,
              ),
            ],
          ],
        ),
      ),
    );

    if (onTap == null) return row;
    return MlPressable(
      onTap: onTap,
      borderRadius: MlShapes.rowRadius,
      child: row,
    );
  }
}

/// Hàng cặp nhãn–giá trị gọn cho thẻ chi tiết thông tin (hỗ trợ tabular numbers).
class MlKeyValueRow extends StatelessWidget {
  /// Hiển thị nhãn phụ bên trái và giá trị sắc nét bên phải.
  const MlKeyValueRow({
    required this.label,
    required this.value,
    this.tabular = false,
    this.valueColor,
    super.key,
  });

  final String label;
  final String value;
  final bool tabular;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final baseValueStyle = theme.typography.subheadEmphasized.copyWith(
      color: valueColor ?? colors.label,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: Text(
              label,
              style: theme.typography.footnote.copyWith(
                color: colors.secondaryLabel,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: tabular
                  ? baseValueStyle.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    )
                  : baseValueStyle,
            ),
          ),
        ],
      ),
    );
  }
}
