import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:metalift_mobile/design_system/theme/ml_appearance_preferences.dart';

/// Ba tầng hiển thị vật liệu Liquid Glass tương thích mọi cấu hình thiết bị.
enum MlGlassTier {
  /// Tầng 3: Khúc xạ GLSL thực qua `ImageFilter.shader` + blur + viền 135° + sheen.
  refraction,

  /// Tầng 2: Blur giới hạn sigma qua `BackdropFilter` + viền 135° + sheen.
  blur,

  /// Tầng 1: Vật liệu đục độ tương phản cao, 0 blur pass (Reduce Transparency / máy yếu).
  opaqueFallback,
}

/// Quản lý năng lực shader Impeller và quyết định tầng hiệu ứng Liquid Glass an toàn.
@immutable
class MlGlassCapabilities {
  /// Tạo bản mô tả năng lực đồ họa của phiên chạy hiện tại.
  const MlGlassCapabilities({
    required this.shaderSupported,
    required this.refractionProgram,
    required this.isCompactLowEndProfile,
  });

  /// Mặc định an toàn cho widget test hoặc khi chưa nạp shader.
  const MlGlassCapabilities.fallback()
    : shaderSupported = false,
      refractionProgram = null,
      isCompactLowEndProfile = false;

  static const String shaderAsset = 'shaders/liquid_glass_refraction.frag';

  final bool shaderSupported;
  final ui.FragmentProgram? refractionProgram;
  final bool isCompactLowEndProfile;

  /// Nạp `FragmentProgram` một lần ở composition root; không ném lỗi nếu nền tảng không hỗ trợ.
  static Future<MlGlassCapabilities> initialize() async {
    final supported = !kIsWeb && ui.ImageFilter.isShaderFilterSupported;
    ui.FragmentProgram? program;
    if (supported) {
      try {
        program = await ui.FragmentProgram.fromAsset(shaderAsset);
      } catch (_) {
        program = null;
      }
    }
    return MlGlassCapabilities(
      shaderSupported: supported && program != null,
      refractionProgram: program,
      isCompactLowEndProfile: false,
    );
  }

  /// Quyết định tầng kính tối ưu theo cài đặt người dùng, Accessibility và kích thước thiết bị.
  MlGlassTier resolveTier({
    required BuildContext context,
    required MlGlassQuality quality,
    required bool allowRefraction,
  }) {
    final highContrast = MediaQuery.maybeHighContrastOf(context) ?? false;
    if (highContrast || quality == MlGlassQuality.reducedTransparency) {
      return MlGlassTier.opaqueFallback;
    }

    final size = MediaQuery.maybeSizeOf(context);
    final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 2.0;
    // Nhận diện thiết bị cấu hình phổ thông màn hẹp/DPR <= 2.0 (như POCO C40 360dp @ 2x)
    // để giới hạn chi phí GPU nhưng vẫn giữ khúc xạ khi ở chế độ full hoặc auto hợp lệ.
    final isEntryAndroid =
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        size != null &&
        size.shortestSide <= 380 &&
        dpr <= 2.1;

    if (allowRefraction &&
        shaderSupported &&
        refractionProgram != null &&
        (quality == MlGlassQuality.full || !isEntryAndroid)) {
      return MlGlassTier.refraction;
    }
    return MlGlassTier.blur;
  }

  /// Tính sigma blur hợp lý theo thiết bị (giữ mượt 60fps trên POCO C40).
  double resolveBlurSigma({
    required BuildContext context,
    required bool isClear,
    required bool isRefracting,
  }) {
    final size = MediaQuery.maybeSizeOf(context);
    final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 2.0;
    final isEntryAndroid =
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        size != null &&
        size.shortestSide <= 380 &&
        dpr <= 2.1;

    if (isClear) return isRefracting ? 1.5 : (isEntryAndroid ? 8.0 : 12.0);
    if (isRefracting) return isEntryAndroid ? 7.0 : 10.0;
    return isEntryAndroid ? 15.0 : 24.0;
  }
}
