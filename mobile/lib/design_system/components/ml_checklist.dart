import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:metalift_mobile/design_system/components/ml_card.dart';
import 'package:metalift_mobile/design_system/components/ml_pressable.dart';
import 'package:metalift_mobile/design_system/theme/ml_theme_extension.dart';
import 'package:metalift_mobile/design_system/tokens/ml_motion.dart';
import 'package:metalift_mobile/design_system/tokens/ml_shapes.dart';
import 'package:metalift_mobile/design_system/tokens/ml_spacing.dart';
import 'package:metalift_mobile/design_system/tokens/ml_typography.dart';

/// Dòng checklist chuẩn hiện trường (>= 48dp touch target) dùng cho QT-KT-01, lắp đặt & BM-11.
class MlChecklistTile extends StatelessWidget {
  /// Tạo dòng checklist có tick tròn xanh lá, tiêu đề, ghi chú và phụ trợ tùy chọn.
  const MlChecklistTile({
    required this.title,
    required this.checked,
    required this.onChanged,
    this.subtitle,
    this.trailing,
    this.enabled = true,
    super.key,
  });

  final String title;
  final String? subtitle;
  final bool checked;
  final ValueChanged<bool>? onChanged;
  final Widget? trailing;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final interactive = enabled && onChanged != null;

    return MlPressable(
      onTap: interactive ? () => onChanged!(!checked) : null,
      borderRadius: MlShapes.rowRadius,
      haptic: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: MlSpacing.fieldTapTarget),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: MlMotion.resolveDuration(context, MlMotion.fast),
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: checked ? colors.systemGreen : Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: checked
                        ? colors.systemGreen
                        : (interactive
                              ? colors.tertiaryLabel
                              : colors.quaternaryLabel),
                    width: 1.8,
                  ),
                ),
                child: checked
                    ? const Icon(
                        Icons.check_rounded,
                        size: 16,
                        color: Colors.white,
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.typography.subhead.copyWith(
                        color: enabled ? colors.label : colors.tertiaryLabel,
                        fontWeight: checked ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: theme.typography.caption1.copyWith(
                          color: colors.secondaryLabel,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Nhóm checklist đặt gọn trong `MlInsetGroup` với hairline thụt lề sau ô tròn tick.
class MlChecklistGroup extends StatelessWidget {
  /// Gom danh sách [MlChecklistTile] thành nhóm đọc dễ quét trên công trường.
  const MlChecklistGroup({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) =>
      MlInsetGroup(dividerIndent: 50, children: children);
}

/// Thanh tiến độ chặng/phần trăm gọn sắc nét với số thẳng cột.
class MlStepProgressBar extends StatelessWidget {
  /// Hiển thị tỷ lệ hoàn thành [progress] trong đoạn `0.0..1.0` kèm nhãn mô tả.
  const MlStepProgressBar({
    required this.progress,
    this.label,
    this.trailingLabel,
    this.color,
    super.key,
  });

  final double progress;
  final String? label;
  final String? trailingLabel;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final clamped = progress.clamp(0.0, 1.0);
    final fillColor = color ?? colors.accent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null || trailingLabel != null) ...[
          Row(
            children: [
              if (label != null)
                Expanded(
                  child: Text(
                    label!,
                    style: theme.typography.caption1Emphasized.copyWith(
                      color: colors.secondaryLabel,
                    ),
                  ),
                ),
              if (trailingLabel != null)
                Text(
                  trailingLabel!,
                  style: theme.typography.caption1Emphasized.tabular.copyWith(
                    color: fillColor,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 7),
        ],
        ClipRRect(
          borderRadius: MlShapes.pillRadius,
          child: SizedBox(
            height: 7,
            width: double.infinity,
            child: Stack(
              children: [
                ColoredBox(
                  color: colors.fill,
                  child: const SizedBox.expand(),
                ),
                AnimatedFractionallySizedBox(
                  duration: MlMotion.resolveDuration(context, MlMotion.normal),
                  curve: MlMotion.easeOut,
                  widthFactor: clamped,
                  child: ColoredBox(
                    color: fillColor,
                    child: const SizedBox.expand(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Bộ đánh giá 5 sao cảm ứng trực tiếp chuẩn Apple (dùng cho đánh giá khảo sát & bảo trì).
class MlStarRatingInput extends StatelessWidget {
  /// Tạo 5 nút sao cảm ứng `>= 48dp` kèm mô tả mức hài lòng bằng tiếng Việt.
  const MlStarRatingInput({
    required this.rating,
    required this.onChanged,
    this.readOnly = false,
    super.key,
  });

  final int rating;
  final ValueChanged<int>? onChanged;
  final bool readOnly;

  static const List<String> _labels = [
    'Chọn số sao đánh giá',
    '1/5 • Rất chưa hài lòng',
    '2/5 • Cần cải thiện',
    '3/5 • Đạt yêu cầu',
    '4/5 • Hài lòng',
    '5/5 • Rất hài lòng',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final clamped = rating.clamp(0, 5);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var star = 1; star <= 5; star++)
              MlPressable(
                onTap: readOnly || onChanged == null
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        onChanged!(star);
                      },
                borderRadius: MlShapes.pillRadius,
                minTouchTarget: true,
                semanticLabel: '$star sao',
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: AnimatedScale(
                    duration: MlMotion.resolveDuration(context, MlMotion.fast),
                    scale: star <= clamped ? 1.08 : 1.0,
                    child: Icon(
                      star <= clamped
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      size: 36,
                      color: star <= clamped
                          ? colors.gold
                          : colors.tertiaryLabel,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          _labels[clamped],
          style: theme.typography.footnoteEmphasized.tabular.copyWith(
            color: clamped > 0 ? colors.label : colors.secondaryLabel,
          ),
        ),
      ],
    );
  }
}
