import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/components/ml_button.dart';
import 'package:metalift_mobile/design_system/materials/ml_ambient_ground.dart';
import 'package:metalift_mobile/design_system/materials/ml_liquid_glass.dart';
import 'package:metalift_mobile/design_system/theme/ml_theme_extension.dart';
import 'package:metalift_mobile/design_system/tokens/ml_shapes.dart';
import 'package:metalift_mobile/design_system/tokens/ml_spacing.dart';

/// Thông tin khoảng đệm chrome mà `MlWorkspaceShell` truyền xuống mọi `MlPageScaffold`
/// để nội dung cuộn trôi tự nhiên phía dưới top utility bar và floating capsule tab bar.
class MlWorkspaceChromeScope extends InheritedWidget {
  /// Cung cấp khoảng đệm trên/dưới cho trang nằm trong shell điều hướng.
  const MlWorkspaceChromeScope({
    required this.bottomInset,
    required this.hasTopShellChrome,
    this.topInset = 0,
    super.key,
    required super.child,
  });

  final double bottomInset;
  final double topInset;
  final bool hasTopShellChrome;

  /// Đọc thông tin chrome nếu trang nằm trong `MlWorkspaceShell`.
  static MlWorkspaceChromeScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MlWorkspaceChromeScope>();

  @override
  bool updateShouldNotify(covariant MlWorkspaceChromeScope oldWidget) =>
      bottomInset != oldWidget.bottomInset ||
      topInset != oldWidget.topInset ||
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

    final hasShellTopBar = chrome?.hasTopShellChrome == true;
    final hasFloatingToolbar =
        !hasShellTopBar && (effectiveShowBack || actions.isNotEmpty);
    final hasInlineHeaderActions = hasShellTopBar && actions.isNotEmpty;
    final topSafe = hasShellTopBar
        ? chrome!.topInset
        : MediaQuery.paddingOf(context).top;
    final bottomSafe = MediaQuery.paddingOf(context).bottom;
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final keyboardOpen = keyboardInset > 80;
    final shellBottomInset = keyboardOpen ? 0.0 : (chrome?.bottomInset ?? 0.0);
    final stickySpace = stickyBottom != null ? 84.0 : 0.0;
    final scrollTopPadding =
        topSafe + (hasFloatingToolbar ? MlSpacing.toolbarHeight + 16 : 12);
    final scrollBottomPadding =
        mathMax(shellBottomInset, bottomSafe) +
        stickySpace +
        (keyboardOpen ? 16 : 28);

    Widget scrollView = CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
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
                      if (hasInlineHeaderActions)
                        BackdropGroup(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Text(
                                  title,
                                  style:
                                      (compactTitle
                                              ? theme
                                                    .typography
                                                    .title2Emphasized
                                              : theme
                                                    .typography
                                                    .title1Emphasized)
                                          .copyWith(color: colors.label),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  for (var i = 0; i < actions.length; i++) ...[
                                    if (i > 0) const SizedBox(width: 6),
                                    actions[i],
                                  ],
                                ],
                              ),
                            ],
                          ),
                        )
                      else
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
      backgroundColor: hasShellTopBar ? Colors.transparent : colors.ground,
      body: MlAmbientGround(
        child: Stack(
          children: [
            Positioned.fill(child: scrollView),
            if (hasFloatingToolbar)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.0, 0.28, 0.72, 1.0],
                      colors: [
                        colors.ground,
                        colors.ground.withValues(alpha: 0.94),
                        colors.ground.withValues(alpha: 0.68),
                        colors.ground.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(hPad, topSafe + 6, hPad, 16),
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
                ),
              ),
            if (stickyBottom != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.0, 0.34, 0.78, 1.0],
                      colors: [
                        colors.ground.withValues(alpha: 0.0),
                        colors.ground.withValues(alpha: 0.76),
                        colors.ground.withValues(alpha: 0.95),
                        colors.ground,
                      ],
                    ),
                  ),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      hPad,
                      18,
                      hPad,
                      mathMax(shellBottomInset, keyboardOpen ? 0 : bottomSafe) +
                          10,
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
                ),
              ),
          ],
        ),
      ),
    );
  }

  static double mathMax(double a, double b) => a > b ? a : b;
}
