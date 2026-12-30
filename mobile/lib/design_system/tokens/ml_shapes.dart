import 'package:flutter/widgets.dart';

/// Hệ thống hình học bo góc đồng tâm (Concentric Superellipse) của Meta Lift.
///
/// Quy ước đồng tâm (`concentricRadius`) giữ khoảng hở thị giác giữa vỏ ngoài
/// và phần tử lồng trong luôn đều nhau, hài hòa với thiết kế Apple iOS 26.
abstract final class MlShapes {
  static const double radiusPanel = 24;
  static const double radiusSheet = 28;
  static const double radiusCard = 18;
  static const double radiusRow = 12;
  static const double radiusControl = 12;
  static const double radiusChip = 10;
  static const double radiusPill = 999;

  static const BorderRadius panelRadius = BorderRadius.all(
    Radius.circular(radiusPanel),
  );
  static const BorderRadius sheetRadius = BorderRadius.vertical(
    top: Radius.circular(radiusSheet),
  );
  static const BorderRadius cardRadius = BorderRadius.all(
    Radius.circular(radiusCard),
  );
  static const BorderRadius rowRadius = BorderRadius.all(
    Radius.circular(radiusRow),
  );
  static const BorderRadius controlRadius = BorderRadius.all(
    Radius.circular(radiusControl),
  );
  static const BorderRadius pillRadius = BorderRadius.all(
    Radius.circular(radiusPill),
  );

  /// Tính bán kính bo góc đồng tâm cho phần tử nằm bên trong có khoảng lề [inset].
  static double concentricRadius(
    double outerRadius,
    double inset, {
    double minRadius = 6,
  }) => (outerRadius - inset).clamp(minRadius, outerRadius);

  /// Tạo hình học superellipse mượt kiểu Apple cho card, sheet và control.
  static RoundedSuperellipseBorder superellipse(
    double radius, {
    BorderSide side = BorderSide.none,
  }) => RoundedSuperellipseBorder(
    borderRadius: BorderRadius.all(Radius.circular(radius)),
    side: side,
  );

  /// Tạo hình học pill superellipse cho tab bar, nút chính và chip nổi.
  static StadiumBorder pill({BorderSide side = BorderSide.none}) =>
      StadiumBorder(side: side);
}
