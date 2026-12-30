import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/theme/ml_theme_extension.dart';
import 'package:metalift_mobile/design_system/tokens/ml_shapes.dart';

/// Nhóm sắc thái trạng thái thống nhất cho badge và banner.
enum MlStatusKind { neutral, info, success, warning, error, gold }

/// Nhãn trạng thái chuẩn Apple HIG: luôn ghép màu + icon/hình dạng riêng biệt + chữ
/// để người mù màu vẫn phân biệt tức thì mà không dựa vào màu đơn lẻ.
class MlStatusBadge extends StatelessWidget {
  /// Tạo badge trạng thái có icon mặc định theo [kind] (có thể ghi đè qua [icon]).
  const MlStatusBadge({
    required this.label,
    this.kind = MlStatusKind.neutral,
    this.icon,
    this.showIcon = true,
    super.key,
  });

  final String label;
  final MlStatusKind kind;
  final IconData? icon;
  final bool showIcon;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final (background, foreground, defaultIcon) = switch (kind) {
      MlStatusKind.success => (
        colors.successSoft,
        colors.success,
        Icons.check_circle_rounded,
      ),
      MlStatusKind.warning => (
        colors.warningSoft,
        colors.warning,
        Icons.schedule_rounded,
      ),
      MlStatusKind.error => (
        colors.errorSoft,
        colors.error,
        Icons.error_rounded,
      ),
      MlStatusKind.info => (
        colors.infoSoft,
        colors.info,
        Icons.info_rounded,
      ),
      MlStatusKind.gold => (
        colors.goldSoft,
        colors.gold,
        Icons.auto_awesome_rounded,
      ),
      MlStatusKind.neutral => (
        colors.neutralSoft,
        colors.neutral,
        Icons.circle_outlined,
      ),
    };

    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: MlShapes.pillRadius,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showIcon) ...[
              Icon(icon ?? defaultIcon, size: 13, color: foreground),
              const SizedBox(width: 5),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.caption2Emphasized.copyWith(
                  color: foreground,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ánh xạ trạng thái chuỗi từ backend sang `MlStatusKind` mà không tự tạo trạng thái mới.
MlStatusKind mlStatusKindFrom(Object? raw) {
  final value = raw?.toString().toUpperCase() ?? '';
  if (value.contains('COMPLETE') ||
      value.contains('APPROVED') ||
      value.contains('SIGNED') ||
      value.contains('ACTIVE') ||
      value.contains('PAID') ||
      value.contains('PASSED') ||
      value.contains('READY') ||
      value.contains('CONFIRMED') ||
      value == 'HOT' ||
      value == 'SUCCESS') {
    return MlStatusKind.success;
  }
  if (value.contains('OVERDUE') ||
      value.contains('FAILED') ||
      value.contains('REJECTED') ||
      value.contains('CANCEL') ||
      value.contains('BLOCKED') ||
      value.contains('ERROR') ||
      value.contains('LOCKED')) {
    return MlStatusKind.error;
  }
  if (value.contains('PENDING') ||
      value.contains('WAITING') ||
      value.contains('NEEDS') ||
      value.contains('DRAFT') ||
      value.contains('REVIEW') ||
      value == 'WARM') {
    return MlStatusKind.warning;
  }
  if (value.contains('PROGRESS') ||
      value.contains('INSTALL') ||
      value.contains('SCHEDULED') ||
      value.contains('SUBMITTED') ||
      value.contains('ISSUED') ||
      value == 'COOL') {
    return MlStatusKind.info;
  }
  return MlStatusKind.neutral;
}
