import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/components/ml_button.dart';
import 'package:metalift_mobile/design_system/materials/ml_liquid_glass.dart';
import 'package:metalift_mobile/design_system/theme/ml_theme_extension.dart';
import 'package:metalift_mobile/design_system/tokens/ml_shapes.dart';
import 'package:metalift_mobile/design_system/tokens/ml_spacing.dart';

/// Hộp thoại xác nhận chuẩn Apple HIG: tách rõ nút hủy và nút hành động chính/phá hủy.
Future<bool> showMlConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
  String confirmLabel = 'Xác nhận',
  String cancelLabel = 'Hủy',
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    useRootNavigator: true,
    builder: (dialogContext) => MlAlertDialog(
      title: title,
      message: message,
      actions: [
        MlButton(
          label: cancelLabel,
          variant: MlButtonVariant.secondary,
          size: MlButtonSize.compact,
          onPressed: () => Navigator.of(dialogContext).pop(false),
        ),
        MlButton(
          label: confirmLabel,
          variant: destructive
              ? MlButtonVariant.destructive
              : MlButtonVariant.primary,
          size: MlButtonSize.compact,
          onPressed: () => Navigator.of(dialogContext).pop(true),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Khung Alert Dialog chuẩn Apple Liquid Glass dùng cho xác nhận và biểu mẫu nhỏ.
class MlAlertDialog extends StatelessWidget {
  /// Tạo dialog có tiêu đề, nội dung tùy chỉnh và hàng nút hành động.
  const MlAlertDialog({
    required this.title,
    this.message,
    this.content,
    this.actions = const [],
    super.key,
  });

  final String title;
  final String? message;
  final Widget? content;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: MlGlassSurface(
          variant: MlGlassVariant.text,
          borderRadius: MlShapes.panelRadius,
          padding: const EdgeInsets.all(MlSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: theme.typography.title3Emphasized.copyWith(
                  color: colors.label,
                ),
              ),
              if (message != null && message!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  message!,
                  style: theme.typography.subhead.copyWith(
                    color: colors.secondaryLabel,
                  ),
                ),
              ],
              if (content != null) ...[
                const SizedBox(height: MlSpacing.lg),
                Flexible(
                  child: SingleChildScrollView(
                    child: Material(
                      type: MaterialType.transparency,
                      child: content,
                    ),
                  ),
                ),
              ],
              if (actions.isNotEmpty) ...[
                const SizedBox(height: MlSpacing.xl),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: actions,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
