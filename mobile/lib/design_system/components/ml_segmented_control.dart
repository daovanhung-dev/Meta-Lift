import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:metalift_mobile/design_system/components/ml_pressable.dart';
import 'package:metalift_mobile/design_system/theme/ml_theme_extension.dart';
import 'package:metalift_mobile/design_system/tokens/ml_motion.dart';
import 'package:metalift_mobile/design_system/tokens/ml_shapes.dart';

/// Một lựa chọn trong `MlSegmentedControl`.
@immutable
class MlSegmentOption<T> {
  /// Tạo nhãn và giá trị cho một phân đoạn.
  const MlSegmentOption({required this.value, required this.label});

  final T value;
  final String label;
}

/// Bộ điều khiển phân đoạn chuẩn Apple HIG: rãnh nền fill + nút chọn trượt nổi màu đặc.
///
/// Nên dùng từ 2 đến 5 mục trên điện thoại để tránh chữ bị chật.
class MlSegmentedControl<T> extends StatelessWidget {
  /// Tạo segmented control với danh sách tùy chọn đồng đều chiều rộng.
  const MlSegmentedControl({
    required this.options,
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final List<MlSegmentOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final duration = MlMotion.resolveDuration(context, MlMotion.normal);
    final selectedIndex = options
        .indexWhere((o) => o.value == selected)
        .clamp(0, options.length - 1);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.fill,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final segmentWidth = constraints.maxWidth / options.length;
            return Stack(
              children: [
                AnimatedPositioned(
                  duration: duration,
                  curve: MlMotion.springThumb,
                  left: selectedIndex * segmentWidth,
                  top: 0,
                  bottom: 0,
                  width: segmentWidth,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(9.5),
                      boxShadow: [
                        BoxShadow(
                          color: colors.cardShadowColor.withValues(alpha: 0.9),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (final option in options)
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            if (option.value != selected) {
                              HapticFeedback.selectionClick();
                              onChanged(option.value);
                            }
                          },
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 38),
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 7,
                                ),
                                child: Text(
                                  option.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style:
                                      (option.value == selected
                                              ? theme
                                                    .typography
                                                    .footnoteEmphasized
                                              : theme.typography.footnote)
                                          .copyWith(
                                            color: option.value == selected
                                                ? colors.label
                                                : colors.secondaryLabel,
                                          ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Dải chip lọc cuộn ngang gọn gàng khi có nhiều hơn 4 giá trị lọc.
class MlFilterBar<T> extends StatelessWidget {
  /// Tạo dải lọc ngang có nhãn nhóm tùy chọn phía trước.
  const MlFilterBar({
    required this.options,
    required this.selected,
    required this.onChanged,
    this.label,
    super.key,
  });

  final List<MlSegmentOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: options.length + (label == null ? 0 : 1),
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          if (label != null && index == 0) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 2),
                child: Text(
                  label!,
                  style: theme.typography.caption1Emphasized.copyWith(
                    color: colors.secondaryLabel,
                  ),
                ),
              ),
            );
          }
          final option = options[label == null ? index : index - 1];
          final isSelected = option.value == selected;
          return MlPressable(
            onTap: () => onChanged(option.value),
            borderRadius: MlShapes.pillRadius,
            haptic: true,
            child: AnimatedContainer(
              duration: MlMotion.resolveDuration(context, MlMotion.fast),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? colors.accent : colors.surface,
                borderRadius: MlShapes.pillRadius,
                boxShadow: isSelected || colors.isHighContrast
                    ? null
                    : [
                        BoxShadow(
                          color: colors.cardShadowColor,
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                border: colors.isHighContrast
                    ? Border.all(
                        color: isSelected
                            ? colors.accent
                            : colors.opaqueSeparator,
                      )
                    : null,
              ),
              child: Center(
                child: Text(
                  option.label,
                  style: theme.typography.footnoteEmphasized.copyWith(
                    color: isSelected ? colors.onAccent : colors.label,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
