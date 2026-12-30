import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/components/ml_badge.dart';
import 'package:metalift_mobile/design_system/components/ml_button.dart';
import 'package:metalift_mobile/design_system/components/ml_card.dart';
import 'package:metalift_mobile/design_system/theme/ml_theme_extension.dart';
import 'package:metalift_mobile/design_system/tokens/ml_spacing.dart';

/// Khối thông báo nội tuyến đặt ngay gần ngữ cảnh liên quan (Info / Success / Warning / Error / Offline).
class MlBanner extends StatelessWidget {
  /// Tạo banner thông báo với tiêu đề, mô tả, sắc thái và nút thao tác tùy chọn.
  const MlBanner({
    required this.message,
    this.title,
    this.kind = MlStatusKind.info,
    this.icon,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final String? title;
  final String message;
  final MlStatusKind kind;
  final IconData? icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final (bg, fg, defaultIcon) = switch (kind) {
      MlStatusKind.success => (
        colors.successSoft,
        colors.success,
        Icons.check_circle_outline_rounded,
      ),
      MlStatusKind.warning => (
        colors.warningSoft,
        colors.warning,
        Icons.warning_amber_rounded,
      ),
      MlStatusKind.error => (
        colors.errorSoft,
        colors.error,
        Icons.error_outline_rounded,
      ),
      MlStatusKind.gold => (
        colors.goldSoft,
        colors.gold,
        Icons.auto_awesome_outlined,
      ),
      MlStatusKind.info => (
        colors.infoSoft,
        colors.info,
        Icons.info_outline_rounded,
      ),
      MlStatusKind.neutral => (
        colors.neutralSoft,
        colors.neutral,
        Icons.info_outline_rounded,
      ),
    };

    return Semantics(
      liveRegion: kind == MlStatusKind.error || kind == MlStatusKind.warning,
      child: MlCard(
        backgroundColor: Color.alphaBlend(bg, colors.surface),
        elevated: false,
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(icon ?? defaultIcon, size: 20, color: fg),
            ),
            const SizedBox(width: MlSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (title != null && title!.isNotEmpty) ...[
                    Text(
                      title!,
                      style: theme.typography.footnoteEmphasized.copyWith(
                        color: colors.label,
                      ),
                    ),
                    const SizedBox(height: 3),
                  ],
                  Text(
                    message,
                    style: theme.typography.footnote.copyWith(
                      color: theme.isDark
                          ? colors.label.withValues(alpha: 0.88)
                          : colors.secondaryLabel,
                    ),
                  ),
                  if (actionLabel != null && onAction != null) ...[
                    const SizedBox(height: 10),
                    MlButton(
                      label: actionLabel!,
                      onPressed: onAction,
                      variant: kind == MlStatusKind.error
                          ? MlButtonVariant.destructive
                          : MlButtonVariant.tonal,
                      size: MlButtonSize.compact,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
