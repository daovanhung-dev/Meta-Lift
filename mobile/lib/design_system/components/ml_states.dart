import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/components/ml_button.dart';
import 'package:metalift_mobile/design_system/components/ml_card.dart';
import 'package:metalift_mobile/design_system/theme/ml_theme_extension.dart';
import 'package:metalift_mobile/design_system/tokens/ml_motion.dart';
import 'package:metalift_mobile/design_system/tokens/ml_shapes.dart';
import 'package:metalift_mobile/design_system/tokens/ml_spacing.dart';

/// Trạng thái đang tải dạng skeleton nhẹ (tôn trọng Reduce Motion — không nhấp nháy gắt).
class MlLoadingState extends StatefulWidget {
  /// Tạo khối loading có nhãn ngữ cảnh và số thẻ skeleton tùy chọn.
  const MlLoadingState({
    this.label = 'Đang tải dữ liệu…',
    this.skeletonCount = 3,
    super.key,
  });

  final String label;
  final int skeletonCount;

  @override
  State<MlLoadingState> createState() => _MlLoadingStateState();
}

class _MlLoadingStateState extends State<MlLoadingState>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MlMotion.isReduced(context)) {
      _pulse.stop();
      _pulse.value = 0.5;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MlCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: colors.accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  widget.label,
                  style: theme.typography.subhead.copyWith(
                    color: colors.secondaryLabel,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (widget.skeletonCount > 0) ...[
          const SizedBox(height: MlSpacing.md),
          AnimatedBuilder(
            animation: _pulse,
            builder: (context, _) {
              final opacity = 0.45 + (_pulse.value * 0.35);
              return Opacity(
                opacity: opacity,
                child: Column(
                  children: [
                    for (var i = 0; i < widget.skeletonCount; i++) ...[
                      MlCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _SkeletonBar(
                              widthFactor: i.isEven ? 0.55 : 0.42,
                              height: 15,
                            ),
                            const SizedBox(height: 10),
                            const _SkeletonBar(widthFactor: 0.88, height: 12),
                            const SizedBox(height: 7),
                            const _SkeletonBar(widthFactor: 0.64, height: 12),
                          ],
                        ),
                      ),
                      if (i < widget.skeletonCount - 1)
                        const SizedBox(height: MlSpacing.sm),
                    ],
                  ],
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}

class _SkeletonBar extends StatelessWidget {
  const _SkeletonBar({required this.widthFactor, required this.height});

  final double widthFactor;
  final double height;

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
    widthFactor: widthFactor,
    child: Container(
      height: height,
      decoration: BoxDecoration(
        color: context.ml.colors.fill,
        borderRadius: BorderRadius.circular(6),
      ),
    ),
  );
}

/// Trạng thái trống rõ ràng, nhân văn, không tạo dữ liệu giả.
class MlEmptyState extends StatelessWidget {
  /// Tạo khối trạng thái trống có icon, tiêu đề, mô tả và hành động tùy chọn.
  const MlEmptyState({
    required this.title,
    required this.message,
    this.icon = Icons.inbox_outlined,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final String title;
  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    return MlCard(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: colors.fillSecondary,
              borderRadius: MlShapes.panelRadius,
            ),
            child: Icon(icon, size: 26, color: colors.secondaryLabel),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: theme.typography.headline.copyWith(color: colors.label),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.typography.footnote.copyWith(
              color: colors.secondaryLabel,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 16),
            MlButton(
              label: actionLabel!,
              onPressed: onAction,
              variant: MlButtonVariant.tonal,
              size: MlButtonSize.compact,
            ),
          ],
        ],
      ),
    );
  }
}

/// Trạng thái lỗi có nút thử lại rõ ràng, không lộ stack trace nội bộ.
class MlErrorState extends StatelessWidget {
  /// Tạo khối lỗi kèm thông điệp an toàn và callback thử lại.
  const MlErrorState({
    required this.message,
    this.title = 'Chưa tải được dữ liệu',
    this.onRetry,
    this.isOffline = false,
    super.key,
  });

  final String title;
  final String message;
  final VoidCallback? onRetry;
  final bool isOffline;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    return MlCard(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: isOffline ? colors.warningSoft : colors.errorSoft,
              borderRadius: MlShapes.panelRadius,
            ),
            child: Icon(
              isOffline
                  ? Icons.wifi_off_rounded
                  : Icons.cloud_off_rounded,
              size: 26,
              color: isOffline ? colors.warning : colors.error,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            isOffline ? 'Không có kết nối mạng' : title,
            textAlign: TextAlign.center,
            style: theme.typography.headline.copyWith(color: colors.label),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.typography.footnote.copyWith(
              color: colors.secondaryLabel,
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 16),
            MlButton(
              label: 'Thử lại',
              icon: Icons.refresh_rounded,
              onPressed: onRetry,
              variant: MlButtonVariant.primary,
              size: MlButtonSize.compact,
            ),
          ],
        ],
      ),
    );
  }
}
