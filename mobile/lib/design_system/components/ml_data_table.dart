import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/components/ml_card.dart';
import 'package:metalift_mobile/design_system/theme/ml_theme_extension.dart';
import 'package:metalift_mobile/design_system/tokens/ml_spacing.dart';
import 'package:metalift_mobile/design_system/tokens/ml_typography.dart';

/// Bảng dữ liệu thích ứng chuẩn macOS/iOS:
/// - Trên màn rộng (`>= 680dp`): hiển thị bảng sắc nét có hàng xen kẽ và số thẳng cột.
/// - Trên điện thoại nhỏ (như POCO C40 360dp): chuyển thành danh sách thẻ cặp nhãn–giá trị
///   không bao giờ bị tràn chữ ngang.
class MlAdaptiveTable extends StatelessWidget {
  /// Dựng bảng thích ứng từ tiêu đề cột [headers] và các hàng dữ liệu [rows].
  const MlAdaptiveTable({
    required this.headers,
    required this.rows,
    this.numericColumns = const {},
    this.onRowTap,
    super.key,
  });

  final List<String> headers;
  final List<List<String>> rows;
  final Set<int> numericColumns;
  final ValueChanged<int>? onRowTap;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const SizedBox.shrink();
    final theme = context.ml;
    final colors = theme.colors;
    final hairline = MlSpacing.hairline(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 640) {
          return Column(
            children: [
              for (var r = 0; r < rows.length; r++) ...[
                MlCard(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  onTap: onRowTap == null ? null : () => onRowTap!(r),
                  child: Column(
                    children: [
                      for (
                        var c = 0;
                        c < headers.length && c < rows[r].length;
                        c++
                      )
                        MlKeyValueRow(
                          label: headers[c],
                          value: rows[r][c],
                          tabular: numericColumns.contains(c),
                        ),
                    ],
                  ),
                ),
                if (r < rows.length - 1) const SizedBox(height: MlSpacing.sm),
              ],
            ],
          );
        }

        return MlCard(
          padding: EdgeInsets.zero,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Column(
              children: [
                ColoredBox(
                  color: colors.surfaceSecondary,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        for (var c = 0; c < headers.length; c++)
                          Expanded(
                            child: Text(
                              headers[c],
                              textAlign: numericColumns.contains(c)
                                  ? TextAlign.right
                                  : TextAlign.left,
                              style: theme.typography.caption1Emphasized
                                  .copyWith(color: colors.secondaryLabel),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                SizedBox(
                  height: hairline,
                  width: double.infinity,
                  child: ColoredBox(color: colors.separator),
                ),
                for (var r = 0; r < rows.length; r++)
                  InkWell(
                    onTap: onRowTap == null ? null : () => onRowTap!(r),
                    child: ColoredBox(
                      color: r.isOdd
                          ? colors.surfaceSecondary.withValues(alpha: 0.45)
                          : colors.surface,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            for (var c = 0; c < headers.length; c++)
                              Expanded(
                                child: Text(
                                  c < rows[r].length ? rows[r][c] : '—',
                                  textAlign: numericColumns.contains(c)
                                      ? TextAlign.right
                                      : TextAlign.left,
                                  style:
                                      (numericColumns.contains(c)
                                              ? theme
                                                    .typography
                                                    .footnote
                                                    .tabular
                                              : theme.typography.footnote)
                                          .copyWith(color: colors.label),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
