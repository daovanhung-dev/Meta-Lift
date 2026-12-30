import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/theme/ml_theme_extension.dart';

/// Tiêu đề phân đoạn chuẩn Apple HIG: sentence case, phân cấp hoàn toàn bằng
/// kích thước, trọng lượng và màu sắc — không in hoa dãn chữ, không kẻ khung.
class MlSectionHeader extends StatelessWidget {
  /// Tạo tiêu đề section kèm mô tả phụ hoặc widget hành động ở mép phải.
  const MlSectionHeader(
    this.title, {
    this.subtitle,
    this.trailingText,
    this.trailing,
    this.padding = const EdgeInsets.only(bottom: 10),
    super.key,
  });

  final String title;
  final String? subtitle;
  final String? trailingText;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.typography.headline.copyWith(
                    color: colors.label,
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
          ] else if (trailingText != null && trailingText!.isNotEmpty) ...[
            const SizedBox(width: 8),
            Text(
              trailingText!,
              style: theme.typography.caption1Emphasized.copyWith(
                color: colors.secondaryLabel,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
