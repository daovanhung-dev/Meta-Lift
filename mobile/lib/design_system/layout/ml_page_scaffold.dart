import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/components/ml_button.dart';
import 'package:metalift_mobile/design_system/materials/ml_ambient_ground.dart';
import 'package:metalift_mobile/design_system/materials/ml_liquid_glass.dart';
import 'package:metalift_mobile/design_system/materials/ml_scroll_edge.dart';
import 'package:metalift_mobile/design_system/theme/ml_theme_extension.dart';
import 'package:metalift_mobile/design_system/tokens/ml_shapes.dart';
import 'package:metalift_mobile/design_system/tokens/ml_spacing.dart';

/// Thông tin khoảng đệm chrome mà `MlWorkspaceShell` truyền xuống mọi `MlPageScaffold`
/// để nội dung cuộn trôi tự nhiên phía dưới floating capsule tab bar mà không bị che khuất.
class MlWorkspaceChromeScope extends InheritedWidget {
  /// Cung cấp khoảng đệm trên/dưới cho trang nằm trong shell điều hướng.
  const MlWorkspaceChromeScope({
    required this.bottomInset,
    required this.hasTopShellChrome,
    required super.child,
    super.key,
  });

  final double bottomInset;
  final bool hasTopShellChrome;

  /// Đọc thông tin chrome nếu trang nằm trong `MlWorkspaceShell`.
  static MlWorkspaceChromeScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MlWorkspaceChromeScope>();

  @override
  bool updateShouldNotify(covariant MlWorkspaceChromeScope oldWidget) =>
      bottomInset != oldWidget.bottomInset ||
      hasTopShellChrome != oldWidget.hasTopShellChrome;
}

/// Khung trang chuẩn Apple Liquid Glass của Meta Lift.
///
/// - Nền `MlAmbientGround` dịu mắt ở cả Light & Dark Mode.
/// - Thanh toolbar nổi (tùy chọn) với nút quay lại tròn kính, tối đa 1 hành động tint.
/// - Nội dung cuộn trôi bên dưới thanh trên và thanh dưới kèm `MlScrollEdgeEffect`.
/// - Hỗ trợ kéo xuống làm mới (`onRefresh`) và thanh hành động kính cố định đáy (`stickyBottom`).
class MlPageScaffold extends StatelessWidget {
  /// Dựng khung trang chuẩn với tiêu đề lớn, danh sách con và các vùng chrome tùy chọn.
  const MlPageScaffold({
    required this.title,
    required this.children,
    this.subtitle,
    this.onBack,
    this.actions = const [],
    this.stickyBottom,
    this.onRefresh,
    this.maxWidth = MlSpacing.contentMaxWidth,
    this.showBackButton,
    this.compactTitle = false,
    this.headerExtra,
    super.key,
  });

  final String title;
  final String? subtitle;
  final List<Widget> children;
  final VoidCallback? onBack;
  final List<Widget> actions;
  final Widget? stickyBottom;
  final Future<void> Function()? onRefresh;
  final double maxWidth;
  final bool? showBackButton;
  final bool compactTitle;
  final Widget? headerExtra;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final chrome = MlWorkspaceChromeScope.maybeOf(context);
    final viewportWidth = MediaQuery.sizeOf(context).width;
    final hPad = MlSpacing.pageHorizontalPadding(viewportWidth);
    final canPop = Navigator.of(context).canPop();
    final effectiveShowBack = showBackButton ?? (onBack != null || canPop);
    final handleBack =
        onBack ?? (canPop ? () => Navigator.of(context).maybePop() : null);

    final hasTopBar = effectiveShowBack || actions.isNotEmpty;
    final topSafe = chrome?.hasTopShellChrome == true
        ? 0.0
        : MediaQuery.paddingOf(context).top;
    final bottomSafe = MediaQuery.paddingOf(context).bottom;
    final shellBottomInset = chrome?.bottomInset ?? 0.0;
    final stickySpace = stickyBottom != null ? 86.0 : 0.0;
    final scrollTopPadding =
        topSafe + (hasTopBar ? MlSpacing.toolbarHeight + 14 : 12);
    final scrollBottomPadding =
        mathMax(shellBottomInset, bottomSafe) + stickySpace + 28;

    Widget scrollView = CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            hPad,
            scrollTopPadding,
            hPad,
            scrollBottomPadding,
          ),
          sliver: SliverList.list(
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        title,
                        style:
                            (compactTitle
                                    ? theme.typography.title2Emphasized
                                    : theme.typography.title1Emphasized)
                                .copyWith(color: colors.label),
                      ),
                      if (subtitle != null && subtitle!.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Text(
                          subtitle!,
                          style: theme.typography.footnote.copyWith(
                            color: colors.secondaryLabel,
                          ),
                        ),
                      ],
                      if (headerExtra != null) ...[
                        const SizedBox(height: MlSpacing.md),
                        headerExtra!,
                      ],
                      const SizedBox(height: MlSpacing.lg),
                      ...children,
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );

    if (onRefresh != null) {
      scrollView = RefreshIndicator.adaptive(
        onRefresh: onRefresh!,
        edgeOffset: scrollTopPadding,
        color: colors.accent,
        child: scrollView,
      );
    }

    return Scaffold(
      backgroundColor: colors.ground,
      body: MlAmbientGround(
        child: Stack(
          children: [
            Positioned.fill(child: scrollView),
            if (hasTopBar)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(hPad, topSafe + 6, hPad, 0),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: maxWidth),
                          child: BackdropGroup(
                            child: SizedBox(
                              height: MlSpacing.toolbarHeight,
                              child: Row(
                                children: [
                                  if (effectiveShowBack)
                                    MlIconChip(
                                      icon: Icons.chevron_left_rounded,
                                      tooltip: 'Quay lại',
                                      useBackdropGroup: true,
                                      onPressed: handleBack,
                                    ),
                                  const Spacer(),
                                  if (actions.isNotEmpty)
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        for (
                                          var i = 0;
                                          i < actions.length;
                                          i++
                                        ) ...[
                                          if (i > 0) const SizedBox(width: 8),
                                          actions[i],
                                        ],
                                      ],
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const MlScrollEdgeEffect(
                      alignment: Alignment.topCenter,
                      height: 18,
                    ),
                  ],
                ),
              ),
            if (stickyBottom != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const MlScrollEdgeEffect(
                      alignment: Alignment.bottomCenter,
                      height: 20,
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        hPad,
                        0,
                        hPad,
                        mathMax(shellBottomInset, bottomSafe) + 10,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: maxWidth),
                          child: MlGlassSurface(
                            variant: MlGlassVariant.text,
                            borderRadius: MlShapes.panelRadius,
                            padding: const EdgeInsets.all(10),
                            child: stickyBottom!,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  static double mathMax(double a, double b) => a > b ? a : b;
}
