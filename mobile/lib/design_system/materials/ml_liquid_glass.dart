import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/materials/ml_glass_capabilities.dart';
import 'package:metalift_mobile/design_system/theme/ml_appearance_preferences.dart';
import 'package:metalift_mobile/design_system/theme/ml_design_scope.dart';
import 'package:metalift_mobile/design_system/theme/ml_theme_extension.dart';
import 'package:metalift_mobile/design_system/tokens/ml_colors.dart';
import 'package:metalift_mobile/design_system/tokens/ml_shapes.dart';

/// Các biến thể vật liệu Apple Liquid Glass cho tầng Functional/Chrome.
///
/// Tuyệt đối KHÔNG dùng trên content card, form hay danh sách nội dung.
enum MlGlassVariant {
  /// Mặc định cho tab bar, toolbar, floating controls (tint cân bằng 2026).
  regular,

  /// Dành cho sheet, popover, menu, sidebar nhiều chữ (giữ tint đậm đảm bảo đọc rõ).
  text,

  /// Dành riêng cho điều khiển nổi trên ảnh/camera/bản đồ (hỗ trợ lớp tối 35%).
  clear,
}

/// Bề mặt Apple Liquid Glass hoàn chỉnh: khúc xạ GLSL (Impeller), blur,
/// viền bevel 135° sáng góc trên-trái, specular sheen và fallback 3 tầng.
class MlGlassSurface extends StatelessWidget {
  /// Tạo bề mặt Liquid Glass với hình dạng, biến thể và tùy chọn nhóm backdrop.
  const MlGlassSurface({
    required this.child,
    this.variant = MlGlassVariant.regular,
    this.borderRadius = MlShapes.panelRadius,
    this.padding,
    this.tintColor,
    this.dimmingLayer = false,
    this.allowRefraction = true,
    this.useBackdropGroup = false,
    this.elevated = true,
    super.key,
  });

  final Widget child;
  final MlGlassVariant variant;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry? padding;

  /// Màu tint bổ sung (chỉ dùng cho duy nhất 1 hành động chính trên thanh bar).
  final Color? tintColor;

  /// Lớp phủ tối 35% theo Apple HIG khi `variant == clear` nằm trên ảnh sáng.
  final bool dimmingLayer;

  /// Cho phép chạy GLSL refraction shader khi thiết bị hỗ trợ Impeller.
  final bool allowRefraction;

  /// Tận dụng `BackdropFilter.grouped` khi nhiều chip kính nằm trong cùng `BackdropGroup`.
  final bool useBackdropGroup;

  /// Hiển thị đổ bóng nổi của tầng chrome phía trên tầng content.
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final scope = MlDesignScope.maybeOf(context);
    final settings = scope?.settings ?? const MlAppearanceSettings();
    final capabilities =
        scope?.capabilities ?? const MlGlassCapabilities.fallback();
    final tier = capabilities.resolveTier(
      context: context,
      quality: settings.glassQuality,
      allowRefraction: allowRefraction,
    );

    final effectivePadding = padding ?? EdgeInsets.zero;
    final baseFill = _resolveFillColor(
      colors: colors,
      tier: tier,
      variant: variant,
      tintColor: tintColor,
    );

    final contentChild = Padding(padding: effectivePadding, child: child);

    final specularGradient = _resolveSpecularGradient(
      sheenAlpha: tier == MlGlassTier.opaqueFallback ? 0 : colors.sheenAlpha,
      isClear: variant == MlGlassVariant.clear,
    );
    final innerContent = dimmingLayer && variant == MlGlassVariant.clear
        ? DecoratedBox(
            decoration: BoxDecoration(
              color: colors.glassDimLayer,
              borderRadius: borderRadius,
            ),
            child: contentChild,
          )
        : contentChild;

    // Flutter's BoxDecoration paints gradient *instead of* color, so layer the
    // base tint underneath the specular sheen to preserve tinted glass buttons.
    final innerSurface = DecoratedBox(
      decoration: BoxDecoration(color: baseFill, borderRadius: borderRadius),
      child: specularGradient != null
          ? DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: borderRadius,
                gradient: specularGradient,
              ),
              child: innerContent,
            )
          : innerContent,
    );

    final Widget surfaceBody = tier == MlGlassTier.opaqueFallback
        ? innerSurface
        : LayoutBuilder(
            builder: (context, constraints) {
              final filter = _buildImageFilter(
                context: context,
                tier: tier,
                capabilities: capabilities,
                constraints: constraints,
              );
              if (useBackdropGroup && BackdropGroup.of(context) != null) {
                return BackdropFilter.grouped(
                  filter: filter,
                  child: innerSurface,
                );
              }
              return BackdropFilter(filter: filter, child: innerSurface);
            },
          );

    return RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          boxShadow: elevated
              ? [
                  BoxShadow(
                    color: colors.glassShadowColor,
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                  BoxShadow(
                    color: colors.cardShadowColor,
                    blurRadius: 3,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
        ),
        child: ClipRRect(
          borderRadius: borderRadius,
          child: CustomPaint(
            foregroundPainter: _MlGlassRimPainter(
              borderRadius: borderRadius,
              rim1: colors.rimLight1,
              rim2: colors.rimLight2,
              rim3: colors.rimLight3,
              edgeColor: colors.glassEdge,
            ),
            child: surfaceBody,
          ),
        ),
      ),
    );
  }

  Color _resolveFillColor({
    required MlColorTokens colors,
    required MlGlassTier tier,
    required MlGlassVariant variant,
    required Color? tintColor,
  }) {
    if (tintColor != null) {
      final alpha = tier == MlGlassTier.opaqueFallback ? 0.96 : 0.84;
      return tintColor.withValues(alpha: alpha);
    }
    if (tier == MlGlassTier.opaqueFallback) {
      return colors.glassThickFill;
    }
    return switch (variant) {
      MlGlassVariant.clear => colors.glassClearFill,
      MlGlassVariant.text => colors.glassTextFill,
      MlGlassVariant.regular =>
        tier == MlGlassTier.refraction
            ? colors.glassRefractFill
            : colors.glassFill,
    };
  }

  LinearGradient? _resolveSpecularGradient({
    required double sheenAlpha,
    required bool isClear,
  }) {
    if (sheenAlpha <= 0 || isClear) return null;
    return LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      stops: const [0.0, 0.34, 0.64],
      colors: [
        Colors.white.withValues(alpha: sheenAlpha),
        Colors.white.withValues(alpha: sheenAlpha * 0.2),
        Colors.transparent,
      ],
    );
  }

  ui.ImageFilter _buildImageFilter({
    required BuildContext context,
    required MlGlassTier tier,
    required MlGlassCapabilities capabilities,
    required BoxConstraints constraints,
  }) {
    final isClear = variant == MlGlassVariant.clear;
    final sigma = capabilities.resolveBlurSigma(
      context: context,
      isClear: isClear,
      isRefracting: tier == MlGlassTier.refraction,
    );
    final blurFilter = ui.ImageFilter.blur(
      sigmaX: sigma,
      sigmaY: sigma,
      tileMode: TileMode.clamp,
    );

    if (tier != MlGlassTier.refraction ||
        capabilities.refractionProgram == null) {
      return blurFilter;
    }

    try {
      final dpr = MediaQuery.devicePixelRatioOf(context);
      final rawW = constraints.hasBoundedWidth && constraints.maxWidth.isFinite
          ? constraints.maxWidth
          : 280.0;
      final rawH =
          constraints.hasBoundedHeight && constraints.maxHeight.isFinite
          ? constraints.maxHeight
          : 56.0;
      final shortSide = math.min(rawW, rawH);
      final radiusDp = math.min(borderRadius.topLeft.x, shortSide * 0.5);
      final bezelDp = (radiusDp * 0.5)
          .clamp(8.0, 18.0)
          .clamp(4.0, shortSide * 0.32);
      final shiftDp = bezelDp * (isClear ? 0.55 : 0.62);

      final shader = capabilities.refractionProgram!.fragmentShader()
        ..setFloat(2, radiusDp * dpr)
        ..setFloat(3, bezelDp * dpr)
        ..setFloat(4, shiftDp * dpr)
        ..setFloat(5, 0.035);

      return ui.ImageFilter.compose(
        outer: blurFilter,
        inner: ui.ImageFilter.shader(shader),
      );
    } catch (_) {
      return blurFilter;
    }
  }
}

/// Vẽ viền vát sáng 135° bất đối xứng đặc trưng của Apple Liquid Glass.
///
/// Sáng nhất ở góc trên-trái, mảnh mờ dọc hai cạnh và bắt sáng nhẹ lại ở góc dưới-phải,
/// tránh hoàn toàn cảm giác "sticker viền trắng đều 1px" của glassmorphism giả.
class _MlGlassRimPainter extends CustomPainter {
  const _MlGlassRimPainter({
    required this.borderRadius,
    required this.rim1,
    required this.rim2,
    required this.rim3,
    required this.edgeColor,
  });

  final BorderRadius borderRadius;
  final Color rim1;
  final Color rim2;
  final Color rim3;
  final Color edgeColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final outer = borderRadius.toRRect(rect).deflate(0.5);
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        stops: const [0.0, 0.46, 1.0],
        colors: [rim1, rim2, rim3],
      ).createShader(rect);

    final edgePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5
      ..color = edgeColor;

    canvas
      ..drawRRect(borderRadius.toRRect(rect).deflate(0.25), edgePaint)
      ..drawRRect(outer, rimPaint);
  }

  @override
  bool shouldRepaint(covariant _MlGlassRimPainter oldDelegate) =>
      oldDelegate.borderRadius != borderRadius ||
      oldDelegate.rim1 != rim1 ||
      oldDelegate.rim2 != rim2 ||
      oldDelegate.rim3 != rim3 ||
      oldDelegate.edgeColor != edgeColor;
}
