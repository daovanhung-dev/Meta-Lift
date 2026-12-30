import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/components/ml_badge.dart';
import 'package:metalift_mobile/design_system/components/ml_card.dart';
import 'package:metalift_mobile/design_system/theme/ml_theme_extension.dart';
import 'package:metalift_mobile/design_system/tokens/ml_spacing.dart';
import 'package:metalift_mobile/design_system/tokens/ml_typography.dart';

/// Dữ liệu cho một mốc trong dòng thời gian `MlTimeline`.
@immutable
class MlTimelineEntry {
  /// Tạo mốc thời gian với tiêu đề, thời điểm, trạng thái và hành động tùy chọn.
  const MlTimelineEntry({
    required this.title,
    this.subtitle,
    this.timestamp,
    this.actor,
    this.statusLabel,
    this.statusKind = MlStatusKind.neutral,
    this.actionLabel,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final String? timestamp;
  final String? actor;
  final String? statusLabel;
  final MlStatusKind statusKind;
  final String? actionLabel;
  final VoidCallback? onTap;
}

/// Dòng mốc tiến độ dọc sạch sẽ dùng cho tiến độ dự án, khảo sát và bảo trì.
class MlTimeline extends StatelessWidget {
  /// Dựng timeline từ danh sách [entries].
  const MlTimeline({required this.entries, super.key});

  final List<MlTimelineEntry> entries;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < entries.length; i++)
        _MlTimelineNode(entry: entries[i], isLast: i == entries.length - 1),
    ],
  );
}

class _MlTimelineNode extends StatelessWidget {
  const _MlTimelineNode({required this.entry, required this.isLast});

  final MlTimelineEntry entry;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final dotColor = switch (entry.statusKind) {
      MlStatusKind.success => colors.systemGreen,
      MlStatusKind.warning => colors.systemOrange,
      MlStatusKind.error => colors.systemRed,
      MlStatusKind.info => colors.accent,
      MlStatusKind.gold => colors.gold,
      MlStatusKind.neutral => colors.tertiaryLabel,
    };

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                const SizedBox(height: 16),
                Container(
                  width: 11,
                  height: 11,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: dotColor.withValues(alpha: 0.35),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: colors.separator,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: MlSpacing.sm),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : MlSpacing.md),
              child: MlCard(
                padding: const EdgeInsets.all(14),
                onTap: entry.onTap,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            entry.title,
                            style: theme.typography.subheadEmphasized.copyWith(
                              color: colors.label,
                            ),
                          ),
                        ),
                        if (entry.statusLabel != null &&
                            entry.statusLabel!.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          MlStatusBadge(
                            label: entry.statusLabel!,
                            kind: entry.statusKind,
                          ),
                        ],
                      ],
                    ),
                    if (entry.timestamp != null &&
                        entry.timestamp!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        entry.timestamp!,
                        style: theme.typography.caption1.tabular.copyWith(
                          color: colors.secondaryLabel,
                        ),
                      ),
                    ],
                    if (entry.subtitle != null &&
                        entry.subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        entry.subtitle!,
                        style: theme.typography.footnote.copyWith(
                          color: colors.label,
                        ),
                      ),
                    ],
                    if (entry.actor != null && entry.actor!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Thực hiện: ${entry.actor}',
                        style: theme.typography.caption1.copyWith(
                          color: colors.tertiaryLabel,
                        ),
                      ),
                    ],
                    if (entry.onTap != null && entry.actionLabel != null) ...[
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            entry.actionLabel!,
                            style: theme.typography.caption1Emphasized.copyWith(
                              color: colors.accent,
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 16,
                            color: colors.accent,
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
