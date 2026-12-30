import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mức chất lượng hiệu ứng Liquid Glass do người dùng chọn hoặc tự động thích ứng.
enum MlGlassQuality {
  /// Tự động dùng khúc xạ/blur trên máy đủ năng lực và tối ưu trên máy cấu hình thấp.
  auto,

  /// Ưu tiên đầy đủ khúc xạ + blur + rim lighting (khi nền tảng hỗ trợ).
  full,

  /// Giảm trong suốt — dùng vật liệu đục độ tương phản cao, 0 blur pass.
  reducedTransparency,
}

/// Snapshot cài đặt hiển thị cục bộ (không phụ thuộc backend API).
@immutable
class MlAppearanceSettings {
  /// Tạo snapshot cài đặt giao diện và chất lượng kính.
  const MlAppearanceSettings({
    this.themeMode = ThemeMode.system,
    this.glassQuality = MlGlassQuality.auto,
  });

  final ThemeMode themeMode;
  final MlGlassQuality glassQuality;

  /// Tạo bản sao với các thuộc tính thay đổi.
  MlAppearanceSettings copyWith({
    ThemeMode? themeMode,
    MlGlassQuality? glassQuality,
  }) => MlAppearanceSettings(
    themeMode: themeMode ?? this.themeMode,
    glassQuality: glassQuality ?? this.glassQuality,
  );
}

/// Lưu và đọc cài đặt giao diện cục bộ bằng `SharedPreferences`.
class MlAppearancePreferences {
  /// Tạo đối tượng quản lý cài đặt hiển thị cục bộ.
  const MlAppearancePreferences();

  static const String _themeModeKey = 'metalift_ui_theme_mode';
  static const String _glassQualityKey = 'metalift_ui_glass_quality';

  /// Đọc cài đặt đã lưu; trả mặc định an toàn nếu lưu trữ chưa sẵn sàng.
  Future<MlAppearanceSettings> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final themeRaw = prefs.getString(_themeModeKey);
      final glassRaw = prefs.getString(_glassQualityKey);
      return MlAppearanceSettings(
        themeMode: switch (themeRaw) {
          'light' => ThemeMode.light,
          'dark' => ThemeMode.dark,
          _ => ThemeMode.system,
        },
        glassQuality: switch (glassRaw) {
          'full' => MlGlassQuality.full,
          'reduced' => MlGlassQuality.reducedTransparency,
          _ => MlGlassQuality.auto,
        },
      );
    } catch (_) {
      return const MlAppearanceSettings();
    }
  }

  /// Lưu cài đặt mới xuống thiết bị.
  Future<void> save(MlAppearanceSettings settings) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_themeModeKey, switch (settings.themeMode) {
        ThemeMode.light => 'light',
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
      });
      await prefs.setString(_glassQualityKey, switch (settings.glassQuality) {
        MlGlassQuality.full => 'full',
        MlGlassQuality.reducedTransparency => 'reduced',
        MlGlassQuality.auto => 'auto',
      });
    } catch (_) {
      // Giữ trải nghiệm ổn định trong test hoặc môi trường không hỗ trợ storage.
    }
  }
}
