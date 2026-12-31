import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/theme/ml_theme_extension.dart';
import 'package:metalift_mobile/design_system/tokens/ml_colors.dart';
import 'package:metalift_mobile/design_system/tokens/ml_shapes.dart';
import 'package:metalift_mobile/design_system/tokens/ml_typography.dart';

/// Nhà máy tạo `ThemeData` thống nhất cho Light, Dark và High Contrast của Meta Lift.
abstract final class MlThemeFactory {
  /// Theme Sáng tiêu chuẩn.
  static ThemeData light() => _build(MlColorTokens.light);

  /// Theme Tối tiêu chuẩn (tách bạch base và elevated).
  static ThemeData dark() => _build(MlColorTokens.dark);

  /// Theme Sáng tương phản cao.
  static ThemeData highContrastLight() =>
      _build(MlColorTokens.highContrastLight);

  /// Theme Tối tương phản cao.
  static ThemeData highContrastDark() => _build(MlColorTokens.highContrastDark);

  static ThemeData _build(MlColorTokens colors) {
    final mlTheme = MlTheme.fromColors(colors);
    final isDark = colors.brightness == Brightness.dark;
    final colorScheme = ColorScheme(
      brightness: colors.brightness,
      primary: colors.accent,
      onPrimary: colors.onAccent,
      primaryContainer: colors.accentSoft,
      onPrimaryContainer: colors.accent,
      secondary: colors.gold,
      onSecondary: isDark ? colors.onAccent : Colors.white,
      secondaryContainer: colors.goldSoft,
      onSecondaryContainer: colors.gold,
      tertiary: colors.systemIndigo,
      onTertiary: Colors.white,
      error: colors.error,
      onError: Colors.white,
      errorContainer: colors.errorSoft,
      onErrorContainer: colors.error,
      surface: colors.surface,
      onSurface: colors.label,
      onSurfaceVariant: colors.secondaryLabel,
      outline: colors.opaqueSeparator,
      outlineVariant: colors.separator,
      shadow: colors.cardShadowColor,
      scrim: Colors.black.withValues(alpha: 0.45),
      inverseSurface: isDark
          ? MlColorTokens.light.ground
          : MlColorTokens.dark.surface,
      onInverseSurface: isDark
          ? MlColorTokens.dark.surface
          : MlColorTokens.light.ground,
      inversePrimary: isDark
          ? MlColorTokens.light.accent
          : MlColorTokens.dark.accent,
      surfaceContainerLowest: colors.ground,
      surfaceContainerLow: colors.surfaceSecondary,
      surfaceContainer: colors.surface,
      surfaceContainerHigh: colors.surfaceSecondary,
      surfaceContainerHighest: colors.surfaceTertiary,
    );

    final inputBorder = OutlineInputBorder(
      borderRadius: MlShapes.controlRadius,
      borderSide: BorderSide(color: colors.separator, width: 0.8),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: colors.brightness,
      fontFamily: MlTypography.fontFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colors.ground,
      textTheme: mlTheme.typography.toMaterialTextTheme(),
      cupertinoOverrideTheme: CupertinoThemeData(
        brightness: colors.brightness,
        primaryColor: colors.accent,
        scaffoldBackgroundColor: colors.ground,
        barBackgroundColor: colors.glassFill,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: colors.label,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: mlTheme.typography.headline,
      ),
      dividerTheme: DividerThemeData(
        color: colors.separator,
        thickness: 0.5,
        space: 0.5,
      ),
      cardTheme: CardThemeData(
        color: colors.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: MlShapes.superellipse(MlShapes.radiusCard),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: MlShapes.superellipse(MlShapes.radiusPanel),
        titleTextStyle: mlTheme.typography.title3Emphasized,
        contentTextStyle: mlTheme.typography.subhead.copyWith(
          color: colors.secondaryLabel,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: Colors.black.withValues(alpha: isDark ? 0.58 : 0.36),
        shape: const RoundedRectangleBorder(borderRadius: MlShapes.sheetRadius),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surfaceSecondary,
        hintStyle: mlTheme.typography.subhead.copyWith(
          color: colors.tertiaryLabel,
        ),
        labelStyle: mlTheme.typography.subhead.copyWith(
          color: colors.secondaryLabel,
        ),
        floatingLabelStyle: mlTheme.typography.footnoteEmphasized.copyWith(
          color: colors.accent,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: OutlineInputBorder(
          borderRadius: MlShapes.controlRadius,
          borderSide: BorderSide(color: colors.accent, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: MlShapes.controlRadius,
          borderSide: BorderSide(color: colors.error, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: MlShapes.controlRadius,
          borderSide: BorderSide(color: colors.error, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colors.accent,
          foregroundColor: colors.onAccent,
          disabledBackgroundColor: colors.fill,
          disabledForegroundColor: colors.tertiaryLabel,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          shape: MlShapes.pill(),
          elevation: 0,
          textStyle: mlTheme.typography.subheadEmphasized,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.label,
          disabledForegroundColor: colors.tertiaryLabel,
          minimumSize: const Size(44, 46),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: MlShapes.pill(),
          side: BorderSide(color: colors.opaqueSeparator, width: 0.9),
          textStyle: mlTheme.typography.subheadEmphasized,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colors.accent,
          minimumSize: const Size(44, 44),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          shape: MlShapes.pill(),
          textStyle: mlTheme.typography.subheadEmphasized,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colors.fillSecondary,
        selectedColor: colors.accent,
        disabledColor: colors.fillSecondary,
        labelStyle: mlTheme.typography.footnoteEmphasized,
        secondaryLabelStyle: mlTheme.typography.footnoteEmphasized.copyWith(
          color: colors.onAccent,
        ),
        side: BorderSide.none,
        shape: MlShapes.pill(),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colors.elevatedHero,
        contentTextStyle: mlTheme.typography.footnote.copyWith(
          color: colors.onElevatedHero,
        ),
        shape: MlShapes.superellipse(MlShapes.radiusCard),
        elevation: 6,
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? colors.accent
              : Colors.transparent,
        ),
        checkColor: WidgetStatePropertyAll(colors.onAccent),
        side: BorderSide(color: colors.tertiaryLabel, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? colors.systemGreen
              : colors.fill,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      extensions: [mlTheme],
    );
  }
}
