import 'package:flutter/widgets.dart';

/// Hệ thống chuyển động tự nhiên, ngắn gọn và tôn trọng Reduce Motion.
abstract final class MlMotion {
  /// Phản hồi nhấn ngắn gọn (press state scale ~0.97).
  static const Duration fast = Duration(milliseconds: 120);

  /// Chuyển trạng thái điều khiển, màu và hiển thị tiêu chuẩn.
  static const Duration normal = Duration(milliseconds: 220);

  /// Mở rộng panel, sheet và chuyển đổi bố cục mềm mượt.
  static const Duration slow = Duration(milliseconds: 300);

  /// Đường cong giảm tốc mượt cho chuyển động giao diện chung.
  static const Curve easeOut = Cubic(0.22, 1.0, 0.36, 1.0);

  /// Đường cong đàn hồi nhẹ cho nút trượt của Segmented Control.
  static const Curve springThumb = Cubic(0.32, 0.72, 0.0, 1.0);

  /// Tỷ lệ thu nhẹ khi nhấn vào điều khiển tương tác.
  static const double pressScale = 0.97;

  /// Trả `Duration.zero` khi người dùng bật Reduce Motion của hệ thống.
  static Duration resolveDuration(BuildContext context, Duration preferred) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : preferred;

  /// Kiểm tra hệ thống có đang yêu cầu giảm chuyển động hay không.
  static bool isReduced(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context);
}
