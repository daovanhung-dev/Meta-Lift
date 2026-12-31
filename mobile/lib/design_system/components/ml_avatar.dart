import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/components/ml_button.dart';
import 'package:metalift_mobile/design_system/materials/ml_liquid_glass.dart';
import 'package:metalift_mobile/design_system/theme/ml_theme_extension.dart';
import 'package:metalift_mobile/design_system/tokens/ml_shapes.dart';

/// Avatar chữ cái tối giản theo phong cách Apple Contacts.
class MlAvatar extends StatelessWidget {
  /// Tạo avatar tròn từ tên hoặc chữ viết tắt [initials].
  const MlAvatar({
    required this.initials,
    this.size = 40,
    this.backgroundColor,
    this.foregroundColor,
    this.icon,
    super.key,
  });

  final String initials;
  final double size;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final IconData? icon;

  /// Rút gọn tối đa 2 ký tự viết tắt từ tên người dùng.
  static String initialsFrom(String name, {String fallback = 'ML'}) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return fallback;
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length.clamp(1, 2))
          .toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: backgroundColor ?? colors.accentSoft,
        shape: BoxShape.circle,
      ),
      child: icon != null
          ? Icon(
              icon,
              size: size * 0.5,
              color: foregroundColor ?? colors.accent,
            )
          : Text(
              initials,
              style: theme.typography.footnoteEmphasized.copyWith(
                fontSize: (size * 0.36).clamp(11, 24),
                color: foregroundColor ?? colors.accent,
              ),
            ),
    );
  }
}

/// Biểu tượng thương hiệu Meta Lift đặt trong khung superellipse tinh tế.
class MlBrandMark extends StatelessWidget {
  /// Tạo logo mark kích thước [size] (mặc định 44dp).
  const MlBrandMark({this.size = 44, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.ml.colors;
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.12),
      decoration: ShapeDecoration(
        color: colors.elevatedHero,
        shape: MlShapes.superellipse(
          size * 0.28,
          side: BorderSide(
            color: colors.gold.withValues(alpha: 0.65),
            width: 1,
          ),
        ),
        shadows: [
          BoxShadow(
            color: colors.cardShadowColor,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Image.asset(
        'assets/logo.jpg',
        fit: BoxFit.contain,
        semanticLabel: 'Meta Lift',
        errorBuilder: (_, _, _) =>
            Icon(Icons.elevator_rounded, color: colors.gold, size: size * 0.52),
      ),
    );
  }
}

/// Khung xem ảnh toàn màn hình sử dụng **Clear Liquid Glass + lớp làm tối 35%**
/// đúng hướng dẫn Apple HIG cho điều khiển nổi trên ảnh/media.
Future<void> showMlPhotoLightbox({
  required BuildContext context,
  required String title,
  Uint8List? bytes,
  String? imageUrl,
  Map<String, String>? headers,
}) => showDialog<void>(
  context: context,
  barrierColor: Colors.black.withValues(alpha: 0.92),
  builder: (dialogContext) => Scaffold(
    backgroundColor: Colors.black,
    body: Stack(
      children: [
        Positioned.fill(
          child: InteractiveViewer(
            minScale: 0.8,
            maxScale: 4.0,
            child: Center(
              child: bytes != null
                  ? Image.memory(bytes, fit: BoxFit.contain)
                  : imageUrl != null
                  ? Image.network(
                      imageUrl,
                      headers: headers,
                      fit: BoxFit.contain,
                    )
                  : const Icon(
                      Icons.image_not_supported_outlined,
                      color: Colors.white54,
                      size: 48,
                    ),
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  MlIconChip(
                    icon: Icons.close_rounded,
                    tooltip: 'Đóng ảnh',
                    clearOverMedia: true,
                    onPressed: () => Navigator.of(dialogContext).pop(),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Center(
                      child: MlGlassSurface(
                        variant: MlGlassVariant.clear,
                        dimmingLayer: true,
                        borderRadius: MlShapes.pillRadius,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 9,
                        ),
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.ml.typography.footnoteEmphasized
                              .copyWith(color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 44),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  ),
);
