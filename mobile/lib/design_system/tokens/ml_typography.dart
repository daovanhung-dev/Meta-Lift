import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/tokens/ml_colors.dart';

/// Hệ thống Typography chuẩn thang iOS 26 / macOS 26 của Meta Lift.
///
/// Tuân thủ Apple HIG: chỉ dùng trọng lượng từ Regular (400) đến Bold (700),
/// cỡ chữ tối thiểu 11pt, sentence case và `tabularFigures` cho số liệu.
@immutable
class MlTypography {
  /// Tạo bộ style gắn với màu chữ ngữ nghĩa của theme hiện tại.
  const MlTypography({
    required this.largeTitle,
    required this.largeTitleEmphasized,
    required this.title1,
    required this.title1Emphasized,
    required this.title2,
    required this.title2Emphasized,
    required this.title3,
    required this.title3Emphasized,
    required this.headline,
    required this.body,
    required this.bodyEmphasized,
    required this.callout,
    required this.calloutEmphasized,
    required this.subhead,
    required this.subheadEmphasized,
    required this.footnote,
    required this.footnoteEmphasized,
    required this.caption1,
    required this.caption1Emphasized,
    required this.caption2,
    required this.caption2Emphasized,
    required this.mono,
  });

  /// Dựng thang chữ iOS 26 đầy đủ từ bảng màu ngữ nghĩa.
  factory MlTypography.fromColors(MlColorTokens colors) {
    TextStyle style({
      required double size,
      required double leading,
      required FontWeight weight,
      double letterSpacing = 0,
      Color? color,
      String family = fontFamily,
      List<FontFeature>? fontFeatures,
    }) => TextStyle(
      fontFamily: family,
      fontSize: size,
      height: leading / size,
      fontWeight: weight,
      fontVariations: [FontVariation.weight(weight.value.toDouble())],
      letterSpacing: letterSpacing,
      color: color ?? colors.label,
      fontFeatures: fontFeatures,
    );

    return MlTypography(
      largeTitle: style(
        size: 34,
        leading: 41,
        weight: FontWeight.w400,
        letterSpacing: -0.45,
      ),
      largeTitleEmphasized: style(
        size: 34,
        leading: 41,
        weight: FontWeight.w700,
        letterSpacing: -0.55,
      ),
      title1: style(
        size: 28,
        leading: 34,
        weight: FontWeight.w400,
        letterSpacing: -0.35,
      ),
      title1Emphasized: style(
        size: 28,
        leading: 34,
        weight: FontWeight.w700,
        letterSpacing: -0.45,
      ),
      title2: style(
        size: 22,
        leading: 28,
        weight: FontWeight.w400,
        letterSpacing: -0.25,
      ),
      title2Emphasized: style(
        size: 22,
        leading: 28,
        weight: FontWeight.w700,
        letterSpacing: -0.32,
      ),
      title3: style(
        size: 20,
        leading: 25,
        weight: FontWeight.w400,
        letterSpacing: -0.2,
      ),
      title3Emphasized: style(
        size: 20,
        leading: 25,
        weight: FontWeight.w600,
        letterSpacing: -0.25,
      ),
      headline: style(
        size: 17,
        leading: 22,
        weight: FontWeight.w600,
        letterSpacing: -0.18,
      ),
      body: style(
        size: 17,
        leading: 22,
        weight: FontWeight.w400,
        letterSpacing: -0.15,
      ),
      bodyEmphasized: style(
        size: 17,
        leading: 22,
        weight: FontWeight.w600,
        letterSpacing: -0.15,
      ),
      callout: style(
        size: 16,
        leading: 21,
        weight: FontWeight.w400,
        letterSpacing: -0.12,
      ),
      calloutEmphasized: style(
        size: 16,
        leading: 21,
        weight: FontWeight.w600,
        letterSpacing: -0.12,
      ),
      subhead: style(
        size: 15,
        leading: 20,
        weight: FontWeight.w400,
        letterSpacing: -0.08,
      ),
      subheadEmphasized: style(
        size: 15,
        leading: 20,
        weight: FontWeight.w600,
        letterSpacing: -0.08,
      ),
      footnote: style(
        size: 13,
        leading: 18,
        weight: FontWeight.w400,
        letterSpacing: -0.04,
      ),
      footnoteEmphasized: style(
        size: 13,
        leading: 18,
        weight: FontWeight.w600,
        letterSpacing: -0.04,
      ),
      caption1: style(size: 12, leading: 16, weight: FontWeight.w400),
      caption1Emphasized: style(size: 12, leading: 16, weight: FontWeight.w600),
      caption2: style(size: 11, leading: 13, weight: FontWeight.w400),
      caption2Emphasized: style(size: 11, leading: 13, weight: FontWeight.w600),
      mono: style(
        size: 13,
        leading: 18,
        weight: FontWeight.w500,
        family: monoFontFamily,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }

  /// Font chính — Inter Variable (chuẩn thay thế SF Pro ngoài hệ sinh thái Apple).
  static const String fontFamily = 'Inter';

  /// Font đơn rộng dùng cho mã hồ sơ, tọa độ và kích thước kỹ thuật.
  static const String monoFontFamily = 'JetBrains Mono';

  /// Kích thước sàn tuyệt đối theo Apple HIG iOS.
  static const double minFontSize = 11;

  final TextStyle largeTitle;
  final TextStyle largeTitleEmphasized;
  final TextStyle title1;
  final TextStyle title1Emphasized;
  final TextStyle title2;
  final TextStyle title2Emphasized;
  final TextStyle title3;
  final TextStyle title3Emphasized;
  final TextStyle headline;
  final TextStyle body;
  final TextStyle bodyEmphasized;
  final TextStyle callout;
  final TextStyle calloutEmphasized;
  final TextStyle subhead;
  final TextStyle subheadEmphasized;
  final TextStyle footnote;
  final TextStyle footnoteEmphasized;
  final TextStyle caption1;
  final TextStyle caption1Emphasized;
  final TextStyle caption2;
  final TextStyle caption2Emphasized;
  final TextStyle mono;

  /// Ánh xạ sang `TextTheme` của Material để widget mặc định đồng bộ hoàn toàn.
  TextTheme toMaterialTextTheme() => TextTheme(
    displaySmall: largeTitleEmphasized,
    headlineLarge: largeTitleEmphasized,
    headlineMedium: title1Emphasized,
    headlineSmall: title2Emphasized,
    titleLarge: title3Emphasized,
    titleMedium: headline,
    titleSmall: subheadEmphasized,
    bodyLarge: body,
    bodyMedium: subhead,
    bodySmall: footnote,
    labelLarge: subheadEmphasized,
    labelMedium: caption1Emphasized,
    labelSmall: caption2Emphasized,
  );
}

/// Tiện ích bật thẳng cột số (`tabularFigures`) trên mọi `TextStyle`.
extension MlTabularTextStyle on TextStyle {
  /// Trả bản sao `TextStyle` dùng chữ số thẳng cột cho KPI, tiền VND và số đo.
  TextStyle get tabular => copyWith(
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}
