import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/components/ml_button.dart';
import 'package:metalift_mobile/design_system/materials/ml_liquid_glass.dart';
import 'package:metalift_mobile/design_system/theme/ml_theme_extension.dart';
import 'package:metalift_mobile/design_system/tokens/ml_shapes.dart';
import 'package:metalift_mobile/design_system/tokens/ml_spacing.dart';

/// Mở Bottom Sheet chuẩn Apple Liquid Glass (iOS 26): vỏ ngoài glass (`text`),
/// thanh grabber, nút tròn đóng `×`, nút tròn xác nhận tinted `✓` (tùy chọn)
/// và nội dung nghiệp vụ đặt trong các nhóm đặc (opaque) dễ đọc.
Future<T?> showMlGlassSheet<T>({
  required BuildContext context,
  required String title,
  required Widget Function(BuildContext sheetContext) builder,
  String? subtitle,
  Widget? trailingAction,
  bool isDismissible = true,
  bool enableDrag = true,
}) => showModalBottomSheet<T>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  isDismissible: isDismissible,
  enableDrag: enableDrag,
  useSafeArea: true,
  backgroundColor: Colors.transparent,
  builder: (sheetContext) => _MlGlassSheetFrame(
    title: title,
    subtitle: subtitle,
    trailingAction: trailingAction,
    showGrabber: enableDrag,
    child: builder(sheetContext),
  ),
);

class _MlGlassSheetFrame extends StatelessWidget {
  const _MlGlassSheetFrame({
    required this.title,
    required this.child,
    required this.showGrabber,
    this.subtitle,
    this.trailingAction,
  });

  final String title;
  final String? subtitle;
  final Widget? trailingAction;
  final bool showGrabber;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottomSafe = MediaQuery.paddingOf(context).bottom;
    final maxHeight = (MediaQuery.sizeOf(context).height - bottomSafe) * 0.9;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 640, maxHeight: maxHeight),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              10,
              0,
              10,
              bottomInset > 0 ? 10 : bottomSafe + 10,
            ),
            child: MlGlassSurface(
              variant: MlGlassVariant.text,
              borderRadius: MlShapes.panelRadius,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (showGrabber)
                    Padding(
                      padding: const EdgeInsets.only(top: 10, bottom: 4),
                      child: Container(
                        width: 38,
                        height: 4.5,
                        decoration: BoxDecoration(
                          color: colors.tertiaryLabel.withValues(alpha: 0.45),
                          borderRadius: MlShapes.pillRadius,
                        ),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
                    child: Row(
                      children: [
                        MlIconChip(
                          icon: Icons.close_rounded,
                          tooltip: 'Đóng',
                          useGlass: false,
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                title,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.typography.headline.copyWith(
                                  color: colors.label,
                                ),
                              ),
                              if (subtitle != null && subtitle!.isNotEmpty)
                                Text(
                                  subtitle!,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.typography.caption1.copyWith(
                                    color: colors.secondaryLabel,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        trailingAction ?? const SizedBox(width: 44),
                      ],
                    ),
                  ),
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(
                        MlSpacing.lg,
                        4,
                        MlSpacing.lg,
                        MlSpacing.xl,
                      ),
                      child: Material(
                        type: MaterialType.transparency,
                        child: child,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
