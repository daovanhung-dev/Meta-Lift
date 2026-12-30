import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/theme/ml_theme_extension.dart';

/// Hiệu ứng mở rộng nền mờ (Background Extension) phía sau Glass Sidebar trên Tablet/Web.
///
/// Theo macOS 26 / iPadOS 26 HIG, thay vì kẻ đường viền chia cứng 1px giữa sidebar và
/// nội dung, màu nền ambient dịu mở rộng mềm mại dưới sidebar để vật liệu kính tự phân tách.
class MlBackgroundExtension extends StatelessWidget {
  /// Tạo lớp nền mở rộng dịu phía sau nội dung của sidebar.
  const MlBackgroundExtension({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.ml.colors;
    return Stack(
      children: [
        if (!colors.isHighContrast)
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      colors.ambientTintA.withValues(alpha: 0.22),
                      colors.ambientTintB.withValues(alpha: 0.14),
                      colors.ground.withValues(alpha: 0.05),
                    ],
                  ),
                ),
              ),
            ),
          ),
        child,
      ],
    );
  }
}
