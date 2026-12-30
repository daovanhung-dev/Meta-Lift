import 'package:flutter/widgets.dart';
import 'package:metalift_mobile/design_system/materials/ml_glass_capabilities.dart';
import 'package:metalift_mobile/design_system/theme/ml_appearance_preferences.dart';

/// Phạm vi đọc-chỉ cung cấp cài đặt hiển thị và năng lực Liquid Glass cho toàn app.
///
/// Tuân thủ quy tắc dự án: không dùng Riverpod hay `ChangeNotifier`;
/// thay đổi trạng thái đi qua callback của `MetaLiftApp` (`setState()`).
class MlDesignScope extends InheritedWidget {
  /// Gắn cấu hình hiển thị và năng lực shader vào cây widget.
  const MlDesignScope({
    required this.settings,
    required this.capabilities,
    required this.onSettingsChanged,
    required super.child,
    super.key,
  });

  final MlAppearanceSettings settings;
  final MlGlassCapabilities capabilities;
  final ValueChanged<MlAppearanceSettings> onSettingsChanged;

  /// Đọc scope gần nhất hoặc trả mặc định an toàn trong widget test độc lập.
  static MlDesignScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MlDesignScope>();

  @override
  bool updateShouldNotify(covariant MlDesignScope oldWidget) =>
      settings.themeMode != oldWidget.settings.themeMode ||
      settings.glassQuality != oldWidget.settings.glassQuality ||
      capabilities != oldWidget.capabilities;
}
