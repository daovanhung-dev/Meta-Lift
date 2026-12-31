import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/theme/ml_theme_extension.dart';

/// Hiệu ứng hòa tan mép cuộn (Scroll Edge Effect) phía dưới thanh toolbar hoặc
/// phía trên floating tab bar, giúp nội dung trôi dưới chrome êm mắt mà không cắt cụt.
class MlScrollEdgeEffect extends StatelessWidget {
  /// Tạo dải hòa tan mép cuộn ở đỉnh hoặc đáy màn hình.
  const MlScrollEdgeEffect({
    required this.alignment,
    this.height = 28,
    this.opaqueEdgeAlpha = 0.94,
    super.key,
  });

  /// `Alignment.topCenter` cho mép dưới toolbar, `Alignment.bottomCenter` cho mép trên tab bar.
  final Alignment alignment;
  final double height;
  final double opaqueEdgeAlpha;

  @override
  Widget build(BuildContext context) {
    final colors = context.ml.colors;
    final isTop = alignment.y <= 0;
    return IgnorePointer(
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: isTop ? Alignment.topCenter : Alignment.bottomCenter,
              end: isTop ? Alignment.bottomCenter : Alignment.topCenter,
              colors: [
                colors.ground.withValues(alpha: opaqueEdgeAlpha),
                colors.ground.withValues(alpha: opaqueEdgeAlpha * 0.62),
                colors.ground.withValues(alpha: 0.0),
              ],
              stops: const [0.0, 0.56, 1.0],
            ),
          ),
        ),
      ),
    );
  }
}
