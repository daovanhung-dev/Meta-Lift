import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/tokens/ml_colors.dart';
import 'package:metalift_mobile/design_system/tokens/ml_typography.dart';

/// ThemeExtension mang toàn bộ bảng màu và typography Apple Liquid Glass của Meta Lift.
@immutable
class MlTheme extends ThemeExtension<MlTheme> {
  /// Khởi tạo bộ theme extension từ token màu và typography tương ứng.
  const MlTheme({required this.colors, required this.typography});

  /// Tạo nhanh `MlTheme` từ một bảng màu ngữ nghĩa.
  factory MlTheme.fromColors(MlColorTokens colors) =>
      MlTheme(colors: colors, typography: MlTypography.fromColors(colors));

  final MlColorTokens colors;
  final MlTypography typography;

  /// Đọc `MlTheme` gần nhất; tự fallback theo brightness/highContrast nếu test không bọc theme đầy đủ.
  static MlTheme of(BuildContext context) {
    final extension = Theme.of(context).extension<MlTheme>();
    if (extension != null) return extension;
    final brightness = Theme.of(context).brightness;
    final highContrast = MediaQuery.maybeHighContrastOf(context) ?? false;
    final colors = switch ((brightness, highContrast)) {
      (Brightness.dark, true) => MlColorTokens.highContrastDark,
      (Brightness.dark, false) => MlColorTokens.dark,
      (Brightness.light, true) => MlColorTokens.highContrastLight,
      (Brightness.light, false) => MlColorTokens.light,
    };
    return MlTheme.fromColors(colors);
  }

  /// Trả `true` khi theme hiện tại đang ở Dark Mode.
  bool get isDark => colors.brightness == Brightness.dark;

  @override
  MlTheme copyWith({MlColorTokens? colors, MlTypography? typography}) {
    final nextColors = colors ?? this.colors;
    return MlTheme(
      colors: nextColors,
      typography: typography ?? MlTypography.fromColors(nextColors),
    );
  }

  @override
  MlTheme lerp(covariant ThemeExtension<MlTheme>? other, double t) {
    if (other is! MlTheme) return this;
    final lerpedColors = MlColorTokens.lerp(colors, other.colors, t);
    return MlTheme(
      colors: lerpedColors,
      typography: MlTypography.fromColors(lerpedColors),
    );
  }
}

/// Shorthand truy cập `context.ml` trong các widget màn hình.
extension MlThemeBuildContext on BuildContext {
  /// Trả `MlTheme` hiện hành của cây widget.
  MlTheme get ml => MlTheme.of(this);
}
