import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/theme/ml_theme_extension.dart';
import 'package:metalift_mobile/design_system/tokens/ml_shapes.dart';
import 'package:metalift_mobile/design_system/tokens/ml_spacing.dart';

/// Ô nhập liệu chuẩn Meta Lift Design System, tương thích Light/Dark/High Contrast.
class MlTextField extends StatelessWidget {
  /// Tạo trường nhập văn bản với nhãn, gợi ý, validator và icon tùy chọn.
  const MlTextField({
    required this.controller,
    required this.label,
    this.hint,
    this.keyboardType,
    this.textInputAction,
    this.maxLines = 1,
    this.minLines,
    this.obscureText = false,
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.readOnly = false,
    this.enabled = true,
    this.validator,
    this.onChanged,
    this.onFieldSubmitted,
    this.onTap,
    this.prefixIcon,
    this.suffixIcon,
    this.focusNode,
    this.autofillHints,
    this.fieldKey,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final int maxLines;
  final int? minLines;
  final bool obscureText;
  final bool autocorrect;
  final bool enableSuggestions;
  final bool readOnly;
  final bool enabled;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final VoidCallback? onTap;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final FocusNode? focusNode;
  final Iterable<String>? autofillHints;
  final Key? fieldKey;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    return TextFormField(
      key: fieldKey,
      controller: controller,
      focusNode: focusNode,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      maxLines: obscureText ? 1 : maxLines,
      minLines: minLines,
      obscureText: obscureText,
      autocorrect: autocorrect,
      enableSuggestions: enableSuggestions,
      readOnly: readOnly,
      enabled: enabled,
      validator: validator,
      onChanged: onChanged,
      onFieldSubmitted: onFieldSubmitted,
      onTap: onTap,
      autofillHints: autofillHints,
      style: theme.typography.callout.copyWith(color: colors.label),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: prefixIcon == null
            ? null
            : Icon(prefixIcon, size: 20, color: colors.secondaryLabel),
        suffixIcon: suffixIcon,
      ),
    );
  }
}

/// Ô tìm kiếm dạng pill chuẩn Apple iOS 26 với nút xóa nhanh khi có nội dung.
class MlSearchField extends StatelessWidget {
  /// Tạo ô tìm kiếm hỗ trợ cả controller gắn ngoài hoặc chỉ callback `onChanged`.
  const MlSearchField({
    required this.hintText,
    this.controller,
    this.value,
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    super.key,
  });

  final String hintText;
  final TextEditingController? controller;
  final String? value;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final currentText = controller?.text ?? value ?? '';

    return TextField(
      controller: controller,
      textInputAction: TextInputAction.search,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      style: theme.typography.subhead.copyWith(color: colors.label),
      decoration: InputDecoration(
        hintText: hintText,
        filled: true,
        fillColor: colors.fill,
        prefixIcon: Icon(
          Icons.search_rounded,
          size: 20,
          color: colors.secondaryLabel,
        ),
        suffixIcon: currentText.isNotEmpty
            ? IconButton(
                tooltip: 'Xóa tìm kiếm',
                onPressed: () {
                  controller?.clear();
                  onChanged?.call('');
                  onClear?.call();
                },
                icon: Icon(
                  Icons.cancel_rounded,
                  size: 18,
                  color: colors.tertiaryLabel,
                ),
              )
            : null,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: MlSpacing.lg,
          vertical: 12,
        ),
        border: const OutlineInputBorder(
          borderRadius: MlShapes.pillRadius,
          borderSide: BorderSide.none,
        ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: MlShapes.pillRadius,
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: MlShapes.pillRadius,
          borderSide: BorderSide(color: colors.accent, width: 1.5),
        ),
      ),
    );
  }
}
