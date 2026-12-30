import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/components/ml_pressable.dart';
import 'package:metalift_mobile/design_system/materials/ml_liquid_glass.dart';
import 'package:metalift_mobile/design_system/theme/ml_theme_extension.dart';
import 'package:metalift_mobile/design_system/tokens/ml_shapes.dart';
import 'package:metalift_mobile/design_system/tokens/ml_spacing.dart';

/// Vai trò ngữ nghĩa của nút bấm theo Apple HIG.
enum MlButtonVariant {
  /// Hành động chính — nền màu nhấn tint duy nhất trên mỗi nhóm/thanh bar.
  primary,

  /// Hành động phụ — nền fill dịu không cạnh tranh với nút chính.
  secondary,

  /// Hành động nhấn vừa — nền accentSoft + chữ accent.
  tonal,

  /// Hành động nhẹ không nền.
  ghost,

  /// Hành động phá hủy (xóa, khóa, từ chối, đăng xuất) — System Red.
  destructive,

  /// Nút Liquid Glass trung tính dành cho thanh toolbar/overlay.
  glass,

  /// Nút Liquid Glass mang màu tint (chỉ tối đa 1 nút trên mỗi bar).
  glassPrimary,
}

/// Kích cỡ nút chuẩn Apple HIG (luôn đảm bảo chạm tối thiểu >= 44pt).
enum MlButtonSize { compact, regular, large }

/// Nút bấm chuẩn Meta Lift Design System có press state, loading và vai trò rõ ràng.
class MlButton extends StatelessWidget {
  /// Tạo nút bấm theo vai trò, kích cỡ và trạng thái bận/khóa.
  const MlButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.trailingIcon,
    this.variant = MlButtonVariant.primary,
    this.size = MlButtonSize.regular,
    this.isBusy = false,
    this.expand = false,
    this.buttonKey,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final IconData? trailingIcon;
  final MlButtonVariant variant;
  final MlButtonSize size;
  final bool isBusy;
  final bool expand;
  final Key? buttonKey;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final enabled = !isBusy && onPressed != null;

    final minHeight = switch (size) {
      MlButtonSize.compact => MlSpacing.minTapTarget,
      MlButtonSize.regular => 48.0,
      MlButtonSize.large => 52.0,
    };
    final horizontalPadding = switch (size) {
      MlButtonSize.compact => 14.0,
      MlButtonSize.regular => 18.0,
      MlButtonSize.large => 22.0,
    };
    final textStyle = switch (size) {
      MlButtonSize.compact => theme.typography.footnoteEmphasized,
      MlButtonSize.regular => theme.typography.subheadEmphasized,
      MlButtonSize.large => theme.typography.calloutEmphasized,
    };

    final (background, foreground) = switch (variant) {
      MlButtonVariant.primary => (
        enabled ? colors.accent : colors.fill,
        enabled ? colors.onAccent : colors.tertiaryLabel,
      ),
      MlButtonVariant.secondary => (
        enabled ? colors.fill : colors.fillSecondary,
        enabled ? colors.label : colors.tertiaryLabel,
      ),
      MlButtonVariant.tonal => (
        enabled ? colors.accentSoft : colors.fillSecondary,
        enabled ? colors.accent : colors.tertiaryLabel,
      ),
      MlButtonVariant.ghost => (
        Colors.transparent,
        enabled ? colors.accent : colors.tertiaryLabel,
      ),
      MlButtonVariant.destructive => (
        enabled ? colors.errorSoft : colors.fillSecondary,
        enabled ? colors.error : colors.tertiaryLabel,
      ),
      MlButtonVariant.glass => (
        Colors.transparent,
        enabled ? colors.label : colors.tertiaryLabel,
      ),
      MlButtonVariant.glassPrimary => (
        Colors.transparent,
        enabled ? colors.onAccent : colors.tertiaryLabel,
      ),
    };

    final labelRow = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isBusy) ...[
          SizedBox.square(
            dimension: 17,
            child: CircularProgressIndicator(strokeWidth: 2, color: foreground),
          ),
          const SizedBox(width: 9),
        ] else if (icon != null) ...[
          Icon(icon, size: 18, color: foreground),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textStyle.copyWith(color: foreground),
          ),
        ),
        if (trailingIcon != null && !isBusy) ...[
          const SizedBox(width: 6),
          Icon(trailingIcon, size: 17, color: foreground),
        ],
      ],
    );

    if (variant == MlButtonVariant.glass ||
        variant == MlButtonVariant.glassPrimary) {
      final glassButton = MlPressable(
        key: buttonKey,
        onTap: enabled ? onPressed : null,
        borderRadius: MlShapes.pillRadius,
        haptic: true,
        child: MlGlassSurface(
          borderRadius: MlShapes.pillRadius,
          tintColor: variant == MlButtonVariant.glassPrimary && enabled
              ? colors.accent
              : null,
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          child: SizedBox(
            height: minHeight,
            child: Center(widthFactor: expand ? null : 1, child: labelRow),
          ),
        ),
      );
      return expand
          ? SizedBox(width: double.infinity, child: glassButton)
          : glassButton;
    }

    final solidButton = MlPressable(
      key: buttonKey,
      onTap: enabled ? onPressed : null,
      borderRadius: MlShapes.pillRadius,
      haptic: variant == MlButtonVariant.primary,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        constraints: BoxConstraints(minHeight: minHeight),
        padding: EdgeInsets.symmetric(
          horizontal: horizontalPadding,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: background,
          borderRadius: MlShapes.pillRadius,
        ),
        child: Center(widthFactor: expand ? null : 1, child: labelRow),
      ),
    );

    return expand
        ? SizedBox(width: double.infinity, child: solidButton)
        : solidButton;
  }
}

/// Chip icon tròn 44×44 dùng trong thanh toolbar nổi (Liquid Glass hoặc surface).
class MlIconChip extends StatelessWidget {
  /// Tạo nút icon tròn có vùng chạm chuẩn Apple HIG và badge số tùy chọn.
  const MlIconChip({
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.useGlass = true,
    this.tinted = false,
    this.badgeCount,
    this.iconColor,
    this.useBackdropGroup = false,
    this.clearOverMedia = false,
    super.key,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String tooltip;
  final bool useGlass;
  final bool tinted;
  final int? badgeCount;
  final Color? iconColor;
  final bool useBackdropGroup;
  final bool clearOverMedia;

  @override
  Widget build(BuildContext context) {
    final colors = context.ml.colors;
    final fg = iconColor ??
        (clearOverMedia
            ? Colors.white
            : tinted
                ? colors.onAccent
                : colors.label);

    final circle = SizedBox.square(
      dimension: 40,
      child: Center(child: Icon(icon, size: 20, color: fg)),
    );

    final decorated = useGlass
        ? MlGlassSurface(
            borderRadius: MlShapes.pillRadius,
            variant: clearOverMedia
                ? MlGlassVariant.clear
                : MlGlassVariant.regular,
            dimmingLayer: clearOverMedia,
            tintColor: tinted ? colors.accent : null,
            useBackdropGroup: useBackdropGroup,
            elevated: !clearOverMedia,
            child: circle,
          )
        : DecoratedBox(
            decoration: BoxDecoration(
              color: tinted ? colors.accent : colors.surface,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: colors.cardShadowColor,
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: circle,
          );

    return MlPressable(
      onTap: onPressed,
      tooltip: tooltip,
      semanticLabel: tooltip,
      borderRadius: MlShapes.pillRadius,
      minTouchTarget: true,
      haptic: true,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          decorated,
          if ((badgeCount ?? 0) > 0)
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                padding: const EdgeInsets.symmetric(horizontal: 5),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.systemRed,
                  borderRadius: MlShapes.pillRadius,
                ),
                child: Text(
                  badgeCount! > 99 ? '99+' : '$badgeCount',
                  style: context.ml.typography.caption2Emphasized.copyWith(
                    color: Colors.white,
                    height: 1.0,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
