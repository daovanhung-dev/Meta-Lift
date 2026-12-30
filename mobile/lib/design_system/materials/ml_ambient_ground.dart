import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/theme/ml_theme_extension.dart';

/// Lớp nền ambient tinh tế phía sau trang để Liquid Glass luôn có chiều sâu khúc xạ.
///
/// Theo Apple Liquid Glass HIG, kính đặt trên một màu xám phẳng hoàn toàn sẽ bị
/// biến thành khối xám bệt; hai vệt radial siêu dịu mang lại sắc độ tự nhiên mà
/// không ảnh hưởng khả năng đọc ở Content Layer.
class MlAmbientGround extends StatelessWidget {
  /// Bọc toàn bộ khung trang trên nền gradient ambient nhẹ.
  const MlAmbientGround({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.ml.colors;
    return SizedBox.expand(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [colors.ground, colors.groundSecondary],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (!colors.isHighContrast)
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(-0.85, -1.05),
                        radius: 1.15,
                        colors: [colors.ambientTintA, Colors.transparent],
                      ),
                    ),
                  ),
                ),
              ),
            if (!colors.isHighContrast)
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(0.95, -0.85),
                        radius: 1.0,
                        colors: [colors.ambientTintB, Colors.transparent],
                      ),
                    ),
                  ),
                ),
              ),
            child,
          ],
        ),
      ),
    );
  }
}
