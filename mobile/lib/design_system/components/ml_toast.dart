import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/components/ml_badge.dart';
import 'package:metalift_mobile/design_system/theme/ml_theme_extension.dart';

/// Hiển thị thông báo ngắn nổi phía trên vùng thao tác, đồng bộ với theme hiện tại.
void showMlToast(
  BuildContext context,
  String message, {
  MlStatusKind kind = MlStatusKind.neutral,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  final theme = context.ml;
  final colors = theme.colors;
  final icon = switch (kind) {
    MlStatusKind.success => Icons.check_circle_rounded,
    MlStatusKind.warning => Icons.warning_amber_rounded,
    MlStatusKind.error => Icons.error_rounded,
    MlStatusKind.info => Icons.info_rounded,
    MlStatusKind.gold => Icons.auto_awesome_rounded,
    MlStatusKind.neutral => Icons.notifications_none_rounded,
  };
  final iconColor = switch (kind) {
    MlStatusKind.success => colors.systemGreen,
    MlStatusKind.warning => colors.systemOrange,
    MlStatusKind.error => colors.systemRed,
    MlStatusKind.info => colors.accent,
    MlStatusKind.gold => colors.gold,
    MlStatusKind.neutral => colors.onElevatedHero,
  };

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colors.elevatedHero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        content: Row(
          children: [
            Icon(icon, size: 18, color: iconColor),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: theme.typography.footnote.copyWith(
                  color: colors.onElevatedHero,
                ),
              ),
            ),
          ],
        ),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 86),
      ),
    );
}
