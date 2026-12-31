import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/components/ml_card.dart';
import 'package:metalift_mobile/design_system/theme/ml_theme_extension.dart';
import 'package:metalift_mobile/design_system/tokens/ml_spacing.dart';
import 'package:metalift_mobile/design_system/tokens/ml_typography.dart';

/// Dữ liệu hiển thị cho một ô số liệu KPI.
@immutable
class MlMetricData {
  /// Tạo dữ liệu KPI với nhãn, giá trị thẳng cột và icon tùy chọn.
  const MlMetricData({
    required this.label,
    required this.value,
    this.caption,
    this.icon,
    this.accentColor,
    this.onTap,
  });

  final String label;
  final String value;
  final String? caption;
  final IconData? icon;
  final Color? accentColor;
  final VoidCallback? onTap;
}

/// Ô KPI chuẩn Apple Health/Executive — dùng chữ số thẳng cột (`tabularFigures`).
class MlMetricTile extends StatelessWidget {
  /// Tạo ô KPI từ [MlMetricData].
  const MlMetricTile({required this.data, super.key});

  final MlMetricData data;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final tint = data.accentColor ?? colors.accent;

    return MlCard(
      padding: const EdgeInsets.all(14),
      onTap: data.onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (data.icon != null) ...[
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: tint.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(data.icon, size: 16, color: tint),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  data.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.caption1Emphasized.copyWith(
                    color: colors.secondaryLabel,
                    height: 1.25,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            data.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.typography.title2Emphasized.tabular.copyWith(
              color: colors.label,
            ),
          ),
          if (data.caption != null && data.caption!.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              data.caption!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.caption2.copyWith(
                color: colors.tertiaryLabel,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Lưới KPI Bento thích ứng (2 cột trên điện thoại, tối đa 4 cột trên Tablet/Web).
class MlMetricGrid extends StatelessWidget {
  /// Dựng lưới KPI từ danh sách [items].
  const MlMetricGrid({required this.items, this.maxColumns = 4, super.key});

  final List<MlMetricData> items;
  final int maxColumns;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 680
            ? maxColumns.clamp(2, 4)
            : 2;
        const gap = MlSpacing.md;
        final tileWidth =
            (constraints.maxWidth - (columns - 1) * gap) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final item in items)
              SizedBox(
                width: tileWidth,
                child: MlMetricTile(data: item),
              ),
          ],
        );
      },
    );
  }
}
