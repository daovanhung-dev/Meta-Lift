import 'package:flutter/material.dart';

/// Bảng màu ngữ nghĩa Meta Lift chuẩn Apple Liquid Glass (iOS 26 / macOS 26).
///
/// Hỗ trợ đủ 4 biến thể độc lập: Light, Dark, High-Contrast Light và
/// High-Contrast Dark theo Apple HIG, tách bạch hoàn toàn Content Layer (đặc)
/// và Functional Layer (Liquid Glass).
@immutable
class MlColorTokens {
  /// Khởi tạo bộ token màu bất biến cho một chế độ hiển thị.
  const MlColorTokens({
    required this.brightness,
    required this.isHighContrast,
    required this.ground,
    required this.groundSecondary,
    required this.surface,
    required this.surfaceSecondary,
    required this.surfaceTertiary,
    required this.elevatedHero,
    required this.onElevatedHero,
    required this.onElevatedHeroSecondary,
    required this.label,
    required this.secondaryLabel,
    required this.tertiaryLabel,
    required this.quaternaryLabel,
    required this.separator,
    required this.opaqueSeparator,
    required this.fill,
    required this.fillSecondary,
    required this.accent,
    required this.accentHover,
    required this.accentSoft,
    required this.onAccent,
    required this.gold,
    required this.goldSoft,
    required this.systemRed,
    required this.systemOrange,
    required this.systemYellow,
    required this.systemGreen,
    required this.systemMint,
    required this.systemTeal,
    required this.systemCyan,
    required this.systemBlue,
    required this.systemIndigo,
    required this.systemPurple,
    required this.systemPink,
    required this.systemBrown,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.error,
    required this.errorSoft,
    required this.info,
    required this.infoSoft,
    required this.neutral,
    required this.neutralSoft,
    required this.glassFill,
    required this.glassRefractFill,
    required this.glassTextFill,
    required this.glassThickFill,
    required this.glassClearFill,
    required this.glassDimLayer,
    required this.rimLight1,
    required this.rimLight2,
    required this.rimLight3,
    required this.glassEdge,
    required this.sheenAlpha,
    required this.ambientTintA,
    required this.ambientTintB,
    required this.cardShadowColor,
    required this.glassShadowColor,
  });

  final Brightness brightness;
  final bool isHighContrast;

  // Content layer — grouped surfaces (Light: grey ground + white cards;
  // Dark: near-black base + elevated charcoal cards).
  final Color ground;
  final Color groundSecondary;
  final Color surface;
  final Color surfaceSecondary;
  final Color surfaceTertiary;
  final Color elevatedHero;
  final Color onElevatedHero;
  final Color onElevatedHeroSecondary;

  // Four semantic label tiers.
  final Color label;
  final Color secondaryLabel;
  final Color tertiaryLabel;
  final Color quaternaryLabel;

  // Hairlines & control fills.
  final Color separator;
  final Color opaqueSeparator;
  final Color fill;
  final Color fillSecondary;

  // Rationed primary interactive accent & Meta Lift brand gold.
  final Color accent;
  final Color accentHover;
  final Color accentSoft;
  final Color onAccent;
  final Color gold;
  final Color goldSoft;

  // Apple HIG system categorical palette.
  final Color systemRed;
  final Color systemOrange;
  final Color systemYellow;
  final Color systemGreen;
  final Color systemMint;
  final Color systemTeal;
  final Color systemCyan;
  final Color systemBlue;
  final Color systemIndigo;
  final Color systemPurple;
  final Color systemPink;
  final Color systemBrown;

  // Status foreground & container fills (paired with icons, never color alone).
  final Color success;
  final Color successSoft;
  final Color warning;
  final Color warningSoft;
  final Color error;
  final Color errorSoft;
  final Color info;
  final Color infoSoft;
  final Color neutral;
  final Color neutralSoft;

  // Functional layer — Liquid Glass tokens.
  final Color glassFill;
  final Color glassRefractFill;
  final Color glassTextFill;
  final Color glassThickFill;
  final Color glassClearFill;
  final Color glassDimLayer;
  final Color rimLight1;
  final Color rimLight2;
  final Color rimLight3;
  final Color glassEdge;
  final double sheenAlpha;
  final Color ambientTintA;
  final Color ambientTintB;
  final Color cardShadowColor;
  final Color glassShadowColor;

  /// Chế độ Sáng tiêu chuẩn (iOS 26 / macOS 26 + 2026 readability refinement).
  static const MlColorTokens light = MlColorTokens(
    brightness: Brightness.light,
    isHighContrast: false,
    ground: Color(0xFFF2F2F7),
    groundSecondary: Color(0xFFE9E9EF),
    surface: Color(0xFFFFFFFF),
    surfaceSecondary: Color(0xFFF6F6F9),
    surfaceTertiary: Color(0xFFECECF2),
    elevatedHero: Color(0xFF1A1B20),
    onElevatedHero: Color(0xFFF5F5F7),
    onElevatedHeroSecondary: Color(0xFFB8B8C2),
    label: Color(0xFF1D1D1F),
    secondaryLabel: Color(0xFF5C5C62),
    tertiaryLabel: Color(0xFF76767D),
    quaternaryLabel: Color(0xFFA8A8B0),
    separator: Color(0x213C3C43),
    opaqueSeparator: Color(0xFFD8D8DF),
    fill: Color(0x1F787880),
    fillSecondary: Color(0x14787880),
    accent: Color(0xFF0066CC),
    accentHover: Color(0xFF0052A3),
    accentSoft: Color(0x1A0066CC),
    onAccent: Color(0xFFFFFFFF),
    gold: Color(0xFFC27D00),
    goldSoft: Color(0x1FD99300),
    systemRed: Color(0xFFFF383C),
    systemOrange: Color(0xFFFF8D28),
    systemYellow: Color(0xFFFFCC00),
    systemGreen: Color(0xFF34C759),
    systemMint: Color(0xFF00C8B3),
    systemTeal: Color(0xFF00C3D0),
    systemCyan: Color(0xFF00C0E8),
    systemBlue: Color(0xFF0088FF),
    systemIndigo: Color(0xFF6155F5),
    systemPurple: Color(0xFFCB30E0),
    systemPink: Color(0xFFFF2D55),
    systemBrown: Color(0xFFAC7F5E),
    success: Color(0xFF0E7A38),
    successSoft: Color(0xFFE7F7ED),
    warning: Color(0xFF9A5B00),
    warningSoft: Color(0xFFFEF4E2),
    error: Color(0xFFD11F2A),
    errorSoft: Color(0xFFFFE8EA),
    info: Color(0xFF0066CC),
    infoSoft: Color(0xFFE6F1FC),
    neutral: Color(0xFF5C5C62),
    neutralSoft: Color(0xFFECECF1),
    glassFill: Color(0xC2FCFCFE),
    glassRefractFill: Color(0x80FCFCFE),
    glassTextFill: Color(0xD4FCFCFE),
    glassThickFill: Color(0xF2FCFCFE),
    glassClearFill: Color(0x33FFFFFF),
    glassDimLayer: Color(0x59000000),
    rimLight1: Color(0xE6FFFFFF),
    rimLight2: Color(0x29FFFFFF),
    rimLight3: Color(0x8CFFFFFF),
    glassEdge: Color(0x12000000),
    sheenAlpha: 0.28,
    ambientTintA: Color(0x18007AFF),
    ambientTintB: Color(0x146155F5),
    cardShadowColor: Color(0x0F000000),
    glassShadowColor: Color(0x1A000000),
  );

  /// Chế độ Tối tiêu chuẩn — tách bạch rõ base (#131316) và elevated (#1D1D20).
  static const MlColorTokens dark = MlColorTokens(
    brightness: Brightness.dark,
    isHighContrast: false,
    ground: Color(0xFF131316),
    groundSecondary: Color(0xFF0B0B0D),
    surface: Color(0xFF1D1D21),
    surfaceSecondary: Color(0xFF26262B),
    surfaceTertiary: Color(0xFF313138),
    elevatedHero: Color(0xFF23242B),
    onElevatedHero: Color(0xFFF5F5F7),
    onElevatedHeroSecondary: Color(0xFFA6A6B0),
    label: Color(0xFFF5F5F7),
    secondaryLabel: Color(0xFFA5A5AE),
    tertiaryLabel: Color(0xFF82828B),
    quaternaryLabel: Color(0xFF5D5D66),
    separator: Color(0x1FFFFFFF),
    opaqueSeparator: Color(0xFF36363D),
    fill: Color(0x3D787880),
    fillSecondary: Color(0x29787880),
    accent: Color(0xFF4DA3FF),
    accentHover: Color(0xFF7CBBFF),
    accentSoft: Color(0x294DA3FF),
    onAccent: Color(0xFF06213F),
    gold: Color(0xFFF5B82E),
    goldSoft: Color(0x29F5B82E),
    systemRed: Color(0xFFFF4245),
    systemOrange: Color(0xFFFF9230),
    systemYellow: Color(0xFFFFD600),
    systemGreen: Color(0xFF30D158),
    systemMint: Color(0xFF00DAC3),
    systemTeal: Color(0xFF00D2E0),
    systemCyan: Color(0xFF3CD3FE),
    systemBlue: Color(0xFF0091FF),
    systemIndigo: Color(0xFF6D7CFF),
    systemPurple: Color(0xFFDB34F2),
    systemPink: Color(0xFFFF375F),
    systemBrown: Color(0xFFB78A66),
    success: Color(0xFF4AD968),
    successSoft: Color(0x2430D158),
    warning: Color(0xFFFFB340),
    warningSoft: Color(0x26FF9230),
    error: Color(0xFFFF696C),
    errorSoft: Color(0x29FF4245),
    info: Color(0xFF5CB8FF),
    infoSoft: Color(0x264DA3FF),
    neutral: Color(0xFFB2B2BC),
    neutralSoft: Color(0xFF2B2B31),
    glassFill: Color(0xC224242A),
    glassRefractFill: Color(0x881E1E24),
    glassTextFill: Color(0xD9222228),
    glassThickFill: Color(0xF2202026),
    glassClearFill: Color(0x2BFFFFFF),
    glassDimLayer: Color(0x59000000),
    rimLight1: Color(0x6BFFFFFF),
    rimLight2: Color(0x12FFFFFF),
    rimLight3: Color(0x36FFFFFF),
    glassEdge: Color(0x66000000),
    sheenAlpha: 0.14,
    ambientTintA: Color(0x220A84FF),
    ambientTintB: Color(0x1C6D7CFF),
    cardShadowColor: Color(0x4D000000),
    glassShadowColor: Color(0x80000000),
  );

  /// Chế độ Sáng tương phản cao (Increase Contrast — màu riêng chuẩn Apple HIG).
  static const MlColorTokens highContrastLight = MlColorTokens(
    brightness: Brightness.light,
    isHighContrast: true,
    ground: Color(0xFFEBEBF0),
    groundSecondary: Color(0xFFE0E0E8),
    surface: Color(0xFFFFFFFF),
    surfaceSecondary: Color(0xFFF2F2F7),
    surfaceTertiary: Color(0xFFE5E5EC),
    elevatedHero: Color(0xFF111114),
    onElevatedHero: Color(0xFFFFFFFF),
    onElevatedHeroSecondary: Color(0xFFD6D6DE),
    label: Color(0xFF000000),
    secondaryLabel: Color(0xFF3C3C43),
    tertiaryLabel: Color(0xFF54545C),
    quaternaryLabel: Color(0xFF6C6C73),
    separator: Color(0x4D3C3C43),
    opaqueSeparator: Color(0xFFB5B5BE),
    fill: Color(0x33787880),
    fillSecondary: Color(0x21787880),
    accent: Color(0xFF004C99),
    accentHover: Color(0xFF003B78),
    accentSoft: Color(0x26004C99),
    onAccent: Color(0xFFFFFFFF),
    gold: Color(0xFF915B00),
    goldSoft: Color(0x26915B00),
    systemRed: Color(0xFFE9152D),
    systemOrange: Color(0xFFC55300),
    systemYellow: Color(0xFFA16A00),
    systemGreen: Color(0xFF008932),
    systemMint: Color(0xFF008575),
    systemTeal: Color(0xFF008198),
    systemCyan: Color(0xFF007EAE),
    systemBlue: Color(0xFF1E6EF4),
    systemIndigo: Color(0xFF564ADE),
    systemPurple: Color(0xFFB02FC2),
    systemPink: Color(0xFFE7124D),
    systemBrown: Color(0xFF956D51),
    success: Color(0xFF006B26),
    successSoft: Color(0xFFD8F3E1),
    warning: Color(0xFF804600),
    warningSoft: Color(0xFFFCE9C5),
    error: Color(0xFFB80E20),
    errorSoft: Color(0xFFFFD6DB),
    info: Color(0xFF004C99),
    infoSoft: Color(0xFFD9EAFC),
    neutral: Color(0xFF3C3C43),
    neutralSoft: Color(0xFFE2E2E9),
    glassFill: Color(0xF5FFFFFF),
    glassRefractFill: Color(0xF5FFFFFF),
    glassTextFill: Color(0xFAFFFFFF),
    glassThickFill: Color(0xFFFFFFFF),
    glassClearFill: Color(0xD9FFFFFF),
    glassDimLayer: Color(0x73000000),
    rimLight1: Color(0xFF9A9AA4),
    rimLight2: Color(0xFF9A9AA4),
    rimLight3: Color(0xFF9A9AA4),
    glassEdge: Color(0x40000000),
    sheenAlpha: 0.0,
    ambientTintA: Color(0x00000000),
    ambientTintB: Color(0x00000000),
    cardShadowColor: Color(0x1F000000),
    glassShadowColor: Color(0x2E000000),
  );

  /// Chế độ Tối tương phản cao (Increase Contrast Dark — màu riêng chuẩn Apple HIG).
  static const MlColorTokens highContrastDark = MlColorTokens(
    brightness: Brightness.dark,
    isHighContrast: true,
    ground: Color(0xFF000000),
    groundSecondary: Color(0xFF0A0A0C),
    surface: Color(0xFF1C1C1E),
    surfaceSecondary: Color(0xFF28282C),
    surfaceTertiary: Color(0xFF36363C),
    elevatedHero: Color(0xFF242428),
    onElevatedHero: Color(0xFFFFFFFF),
    onElevatedHeroSecondary: Color(0xFFD8D8E0),
    label: Color(0xFFFFFFFF),
    secondaryLabel: Color(0xFFD8D8E2),
    tertiaryLabel: Color(0xFFAEAEB8),
    quaternaryLabel: Color(0xFF8C8C96),
    separator: Color(0x4DFFFFFF),
    opaqueSeparator: Color(0xFF54545C),
    fill: Color(0x52787880),
    fillSecondary: Color(0x38787880),
    accent: Color(0xFF74BAFF),
    accentHover: Color(0xFF99CEFF),
    accentSoft: Color(0x3374BAFF),
    onAccent: Color(0xFF001A33),
    gold: Color(0xFFFFD85E),
    goldSoft: Color(0x33FFD85E),
    systemRed: Color(0xFFFF6165),
    systemOrange: Color(0xFFFFA056),
    systemYellow: Color(0xFFFEDF43),
    systemGreen: Color(0xFF4AD968),
    systemMint: Color(0xFF54DFCB),
    systemTeal: Color(0xFF3BDDEC),
    systemCyan: Color(0xFF6DD9FF),
    systemBlue: Color(0xFF5CB8FF),
    systemIndigo: Color(0xFFA7AAFF),
    systemPurple: Color(0xFFEA8DFF),
    systemPink: Color(0xFFFF8AC4),
    systemBrown: Color(0xFFDBA679),
    success: Color(0xFF62EB7F),
    successSoft: Color(0x3330D158),
    warning: Color(0xFFFFC15E),
    warningSoft: Color(0x33FF9230),
    error: Color(0xFFFF7D80),
    errorSoft: Color(0x33FF4245),
    info: Color(0xFF7CC4FF),
    infoSoft: Color(0x334DA3FF),
    neutral: Color(0xFFD8D8E2),
    neutralSoft: Color(0xFF34343C),
    glassFill: Color(0xF51C1C1F),
    glassRefractFill: Color(0xF51C1C1F),
    glassTextFill: Color(0xFA1C1C1F),
    glassThickFill: Color(0xFF1C1C1F),
    glassClearFill: Color(0xD91C1C1F),
    glassDimLayer: Color(0x73000000),
    rimLight1: Color(0x99FFFFFF),
    rimLight2: Color(0x66FFFFFF),
    rimLight3: Color(0x99FFFFFF),
    glassEdge: Color(0x99000000),
    sheenAlpha: 0.0,
    ambientTintA: Color(0x00000000),
    ambientTintB: Color(0x00000000),
    cardShadowColor: Color(0x66000000),
    glassShadowColor: Color(0x99000000),
  );

  /// Nội suy mượt giữa hai bảng màu khi chuyển đổi theme.
  static MlColorTokens lerp(MlColorTokens a, MlColorTokens b, double t) =>
      MlColorTokens(
        brightness: t < 0.5 ? a.brightness : b.brightness,
        isHighContrast: t < 0.5 ? a.isHighContrast : b.isHighContrast,
        ground: Color.lerp(a.ground, b.ground, t)!,
        groundSecondary: Color.lerp(a.groundSecondary, b.groundSecondary, t)!,
        surface: Color.lerp(a.surface, b.surface, t)!,
        surfaceSecondary: Color.lerp(
          a.surfaceSecondary,
          b.surfaceSecondary,
          t,
        )!,
        surfaceTertiary: Color.lerp(a.surfaceTertiary, b.surfaceTertiary, t)!,
        elevatedHero: Color.lerp(a.elevatedHero, b.elevatedHero, t)!,
        onElevatedHero: Color.lerp(a.onElevatedHero, b.onElevatedHero, t)!,
        onElevatedHeroSecondary: Color.lerp(
          a.onElevatedHeroSecondary,
          b.onElevatedHeroSecondary,
          t,
        )!,
        label: Color.lerp(a.label, b.label, t)!,
        secondaryLabel: Color.lerp(a.secondaryLabel, b.secondaryLabel, t)!,
        tertiaryLabel: Color.lerp(a.tertiaryLabel, b.tertiaryLabel, t)!,
        quaternaryLabel: Color.lerp(a.quaternaryLabel, b.quaternaryLabel, t)!,
        separator: Color.lerp(a.separator, b.separator, t)!,
        opaqueSeparator: Color.lerp(a.opaqueSeparator, b.opaqueSeparator, t)!,
        fill: Color.lerp(a.fill, b.fill, t)!,
        fillSecondary: Color.lerp(a.fillSecondary, b.fillSecondary, t)!,
        accent: Color.lerp(a.accent, b.accent, t)!,
        accentHover: Color.lerp(a.accentHover, b.accentHover, t)!,
        accentSoft: Color.lerp(a.accentSoft, b.accentSoft, t)!,
        onAccent: Color.lerp(a.onAccent, b.onAccent, t)!,
        gold: Color.lerp(a.gold, b.gold, t)!,
        goldSoft: Color.lerp(a.goldSoft, b.goldSoft, t)!,
        systemRed: Color.lerp(a.systemRed, b.systemRed, t)!,
        systemOrange: Color.lerp(a.systemOrange, b.systemOrange, t)!,
        systemYellow: Color.lerp(a.systemYellow, b.systemYellow, t)!,
        systemGreen: Color.lerp(a.systemGreen, b.systemGreen, t)!,
        systemMint: Color.lerp(a.systemMint, b.systemMint, t)!,
        systemTeal: Color.lerp(a.systemTeal, b.systemTeal, t)!,
        systemCyan: Color.lerp(a.systemCyan, b.systemCyan, t)!,
        systemBlue: Color.lerp(a.systemBlue, b.systemBlue, t)!,
        systemIndigo: Color.lerp(a.systemIndigo, b.systemIndigo, t)!,
        systemPurple: Color.lerp(a.systemPurple, b.systemPurple, t)!,
        systemPink: Color.lerp(a.systemPink, b.systemPink, t)!,
        systemBrown: Color.lerp(a.systemBrown, b.systemBrown, t)!,
        success: Color.lerp(a.success, b.success, t)!,
        successSoft: Color.lerp(a.successSoft, b.successSoft, t)!,
        warning: Color.lerp(a.warning, b.warning, t)!,
        warningSoft: Color.lerp(a.warningSoft, b.warningSoft, t)!,
        error: Color.lerp(a.error, b.error, t)!,
        errorSoft: Color.lerp(a.errorSoft, b.errorSoft, t)!,
        info: Color.lerp(a.info, b.info, t)!,
        infoSoft: Color.lerp(a.infoSoft, b.infoSoft, t)!,
        neutral: Color.lerp(a.neutral, b.neutral, t)!,
        neutralSoft: Color.lerp(a.neutralSoft, b.neutralSoft, t)!,
        glassFill: Color.lerp(a.glassFill, b.glassFill, t)!,
        glassRefractFill: Color.lerp(
          a.glassRefractFill,
          b.glassRefractFill,
          t,
        )!,
        glassTextFill: Color.lerp(a.glassTextFill, b.glassTextFill, t)!,
        glassThickFill: Color.lerp(a.glassThickFill, b.glassThickFill, t)!,
        glassClearFill: Color.lerp(a.glassClearFill, b.glassClearFill, t)!,
        glassDimLayer: Color.lerp(a.glassDimLayer, b.glassDimLayer, t)!,
        rimLight1: Color.lerp(a.rimLight1, b.rimLight1, t)!,
        rimLight2: Color.lerp(a.rimLight2, b.rimLight2, t)!,
        rimLight3: Color.lerp(a.rimLight3, b.rimLight3, t)!,
        glassEdge: Color.lerp(a.glassEdge, b.glassEdge, t)!,
        sheenAlpha: a.sheenAlpha + (b.sheenAlpha - a.sheenAlpha) * t,
        ambientTintA: Color.lerp(a.ambientTintA, b.ambientTintA, t)!,
        ambientTintB: Color.lerp(a.ambientTintB, b.ambientTintB, t)!,
        cardShadowColor: Color.lerp(a.cardShadowColor, b.cardShadowColor, t)!,
        glassShadowColor: Color.lerp(
          a.glassShadowColor,
          b.glassShadowColor,
          t,
        )!,
      );
}
