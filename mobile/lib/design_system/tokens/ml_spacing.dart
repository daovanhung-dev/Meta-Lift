import 'package:flutter/widgets.dart';

/// Hệ thống khoảng cách lưới 4pt và breakpoint thích ứng của Meta Lift.
abstract final class MlSpacing {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;

  /// Vùng chạm tối thiểu theo Apple HIG (44×44pt).
  static const double minTapTarget = 44;

  /// Vùng chạm hiện trường ưu tiên cho kỹ thuật viên thao tác một tay.
  static const double fieldTapTarget = 48;

  /// Chiều cao chuẩn thanh công cụ nổi.
  static const double toolbarHeight = 52;

  /// Chiều cao thanh tab bar dạng capsule nổi ở đáy màn hình điện thoại.
  static const double floatingTabBarHeight = 62;

  /// Khoảng cách từ mép đáy màn hình tới capsule tab bar nổi.
  static const double floatingTabBarMargin = 10;

  /// Độ rộng breakpoint chuyển từ floating tab bar sang edge-to-edge sidebar.
  static const double sidebarBreakpoint = 800;

  /// Độ rộng breakpoint mở rộng sidebar đầy đủ nhãn và rộng rãi.
  static const double expandedSidebarBreakpoint = 1120;

  /// Chiều rộng tối đa vùng nội dung đọc trên màn hình lớn.
  static const double contentMaxWidth = 1160;

  /// Chiều rộng tối đa cho các form nhập liệu một cột.
  static const double formMaxWidth = 680;

  /// Lề ngang thích ứng theo độ rộng màn hình (tối ưu cho POCO C40 360dp).
  static double pageHorizontalPadding(double viewportWidth) {
    if (viewportWidth < 380) return lg;
    if (viewportWidth < sidebarBreakpoint) return xl;
    if (viewportWidth < expandedSidebarBreakpoint) return xxl;
    return xxxl;
  }

  /// Độ dày hairline 0.5pt (1 pixel vật lý trên màn 2x như POCO C40).
  static double hairline(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return dpr >= 2 ? 1 / dpr : 0.5;
  }
}
