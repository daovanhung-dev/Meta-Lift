import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:metalift_mobile/design_system/components/ml_card.dart';
import 'package:metalift_mobile/design_system/components/ml_pressable.dart';
import 'package:metalift_mobile/design_system/components/ml_sheet.dart';
import 'package:metalift_mobile/design_system/components/ml_states.dart';
import 'package:metalift_mobile/design_system/components/ml_text_field.dart';
import 'package:metalift_mobile/design_system/theme/ml_theme_extension.dart';
import 'package:metalift_mobile/design_system/tokens/ml_shapes.dart';
import 'package:metalift_mobile/design_system/tokens/ml_spacing.dart';

/// Một lựa chọn trong `MlPickerField`.
@immutable
class MlPickerOption<T> {
  /// Tạo một mục chọn kèm mô tả phụ và icon tùy chọn.
  const MlPickerOption({
    required this.value,
    required this.label,
    this.subtitle,
    this.icon,
  });

  final T value;
  final String label;
  final String? subtitle;
  final IconData? icon;
}

/// Trường chọn giá trị chuẩn Apple Liquid Glass thay thế `DropdownButtonFormField`.
///
/// Chạm vào trường để mở Bottom Sheet kính (`showMlGlassSheet`) với danh sách
/// `MlInsetGroup`, dấu chọn rõ ràng và tự động bật ô tìm kiếm khi có từ 7 mục.
class MlPickerField<T> extends StatelessWidget {
  /// Tạo picker tích hợp đầy đủ với `Form` và `validator`.
  const MlPickerField({
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
    this.hint,
    this.sheetTitle,
    this.sheetSubtitle,
    this.prefixIcon,
    this.enabled = true,
    this.searchable,
    this.validator,
    this.emptyMessage = 'Không có lựa chọn phù hợp.',
    this.allowClear = false,
    super.key,
  });

  final String label;
  final List<MlPickerOption<T>> options;
  final T? value;
  final ValueChanged<T?>? onChanged;
  final String? hint;
  final String? sheetTitle;
  final String? sheetSubtitle;
  final IconData? prefixIcon;
  final bool enabled;
  final bool? searchable;
  final String? Function(T?)? validator;
  final String emptyMessage;
  final bool allowClear;

  Future<void> _openSheet(BuildContext context, FormFieldState<T> state) async {
    if (!enabled || onChanged == null) return;
    FocusScope.of(context).unfocus();
    unawaited(HapticFeedback.selectionClick());
    final result = await showMlGlassSheet<_PickerSheetResult<T>>(
      context: context,
      title: sheetTitle ?? label,
      subtitle: sheetSubtitle,
      builder: (_) => _MlPickerSheetContent<T>(
        options: options,
        selected: state.value,
        searchable: searchable ?? options.length >= 7,
        emptyMessage: emptyMessage,
        allowClear: allowClear,
      ),
    );
    if (result == null) return;
    state.didChange(result.value);
    onChanged?.call(result.value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    return FormField<T>(
      key: ValueKey<Object?>(value),
      initialValue: value,
      validator: validator,
      builder: (state) {
        final selectedOption = options
            .where((option) => option.value == state.value)
            .firstOrNull;
        final isInteractive = enabled && onChanged != null;
        final hasError = state.hasError;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            MlPressable(
              onTap: isInteractive ? () => _openSheet(context, state) : null,
              borderRadius: MlShapes.controlRadius,
              minTouchTarget: true,
              child: InputDecorator(
                isEmpty: selectedOption == null,
                decoration: InputDecoration(
                  labelText: label,
                  hintText: hint ?? 'Chọn ${label.toLowerCase()}',
                  enabled: isInteractive,
                  errorText: null,
                  enabledBorder: hasError
                      ? OutlineInputBorder(
                          borderRadius: MlShapes.controlRadius,
                          borderSide: BorderSide(color: colors.error, width: 1),
                        )
                      : null,
                  prefixIcon: prefixIcon == null
                      ? null
                      : Icon(
                          prefixIcon,
                          size: 20,
                          color: isInteractive
                              ? colors.secondaryLabel
                              : colors.tertiaryLabel,
                        ),
                  suffixIcon: Icon(
                    Icons.unfold_more_rounded,
                    size: 20,
                    color: isInteractive
                        ? colors.secondaryLabel
                        : colors.tertiaryLabel,
                  ),
                ),
                child: selectedOption == null
                    ? const SizedBox.shrink()
                    : Text(
                        selectedOption.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.callout.copyWith(
                          color: isInteractive
                              ? colors.label
                              : colors.secondaryLabel,
                        ),
                      ),
              ),
            ),
            if (hasError && state.errorText != null) ...[
              const SizedBox(height: 5),
              Padding(
                padding: const EdgeInsets.only(left: 14),
                child: Text(
                  state.errorText!,
                  style: theme.typography.caption1.copyWith(
                    color: colors.error,
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _PickerSheetResult<T> {
  const _PickerSheetResult(this.value);

  final T? value;
}

class _MlPickerSheetContent<T> extends StatefulWidget {
  const _MlPickerSheetContent({
    required this.options,
    required this.selected,
    required this.searchable,
    required this.emptyMessage,
    required this.allowClear,
  });

  final List<MlPickerOption<T>> options;
  final T? selected;
  final bool searchable;
  final String emptyMessage;
  final bool allowClear;

  @override
  State<_MlPickerSheetContent<T>> createState() =>
      _MlPickerSheetContentState<T>();
}

class _MlPickerSheetContentState<T> extends State<_MlPickerSheetContent<T>> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.ml.colors;
    final normalizedQuery = _query.trim().toLowerCase();
    final filtered = normalizedQuery.isEmpty
        ? widget.options
        : widget.options
              .where(
                (option) =>
                    option.label.toLowerCase().contains(normalizedQuery) ||
                    (option.subtitle?.toLowerCase().contains(normalizedQuery) ??
                        false),
              )
              .toList(growable: false);
    final hasAnyIcon = widget.options.any((option) => option.icon != null);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.searchable) ...[
          MlSearchField(
            controller: _searchController,
            hintText: 'Tìm nhanh lựa chọn…',
            onChanged: (value) => setState(() => _query = value),
            onClear: () => setState(() => _query = ''),
          ),
          const SizedBox(height: MlSpacing.md),
        ],
        if (filtered.isEmpty)
          MlEmptyState(
            title: 'Không tìm thấy',
            message: widget.emptyMessage,
            icon: Icons.search_off_rounded,
          )
        else
          MlInsetGroup(
            dividerIndent: hasAnyIcon ? 56 : 16,
            children: [
              if (widget.allowClear && normalizedQuery.isEmpty)
                MlListRow(
                  title: 'Không chọn',
                  icon: hasAnyIcon ? Icons.remove_circle_outline_rounded : null,
                  iconColor: colors.secondaryLabel,
                  iconBackground: colors.fill,
                  trailing: widget.selected == null
                      ? Icon(
                          Icons.check_rounded,
                          size: 20,
                          color: colors.accent,
                        )
                      : null,
                  showChevron: false,
                  onTap: () =>
                      Navigator.of(context).pop(_PickerSheetResult<T>(null)),
                ),
              for (final option in filtered)
                MlListRow(
                  title: option.label,
                  subtitle: option.subtitle,
                  icon: hasAnyIcon
                      ? (option.icon ?? Icons.circle_outlined)
                      : null,
                  iconColor: option.value == widget.selected
                      ? colors.accent
                      : colors.secondaryLabel,
                  iconBackground: option.value == widget.selected
                      ? colors.accentSoft
                      : colors.fill,
                  trailing: option.value == widget.selected
                      ? Icon(
                          Icons.check_rounded,
                          size: 20,
                          color: colors.accent,
                        )
                      : null,
                  showChevron: false,
                  onTap: () {
                    unawaited(HapticFeedback.selectionClick());
                    Navigator.of(context)
                        .pop(_PickerSheetResult<T>(option.value));
                  },
                ),
            ],
          ),
      ],
    );
  }
}
