import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:metalift_mobile/design_system/tokens/ml_motion.dart';
import 'package:metalift_mobile/design_system/tokens/ml_spacing.dart';

/// Vùng chạm chuẩn Apple HIG: luôn có press state (thu nhẹ 0.97 trong 120ms),
/// đảm bảo vùng chạm tối thiểu và tôn trọng Reduce Motion.
class MlPressable extends StatefulWidget {
  /// Bọc điều khiển tương tác tùy chỉnh với phản hồi chạm nhất quán.
  const MlPressable({
    required this.child,
    this.onTap,
    this.onLongPress,
    this.borderRadius = BorderRadius.zero,
    this.minTouchTarget = false,
    this.haptic = false,
    this.semanticLabel,
    this.tooltip,
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final BorderRadius borderRadius;
  final bool minTouchTarget;
  final bool haptic;
  final String? semanticLabel;
  final String? tooltip;

  @override
  State<MlPressable> createState() => _MlPressableState();
}

class _MlPressableState extends State<MlPressable> {
  bool _pressed = false;

  bool get _enabled => widget.onTap != null || widget.onLongPress != null;

  void _setPressed(bool value) {
    if (_pressed == value || !mounted) return;
    setState(() => _pressed = value);
  }

  void _handleTap() {
    if (widget.haptic) {
      HapticFeedback.selectionClick();
    }
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MlMotion.isReduced(context);
    final duration = MlMotion.resolveDuration(context, MlMotion.fast);

    Widget content = AnimatedScale(
      scale: _pressed && _enabled && !reducedMotion ? MlMotion.pressScale : 1.0,
      duration: duration,
      curve: MlMotion.easeOut,
      child: AnimatedOpacity(
        opacity: _pressed && _enabled ? 0.84 : 1.0,
        duration: duration,
        child: widget.child,
      ),
    );

    if (widget.minTouchTarget) {
      content = ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: MlSpacing.minTapTarget,
          minHeight: MlSpacing.minTapTarget,
        ),
        child: Center(widthFactor: 1, heightFactor: 1, child: content),
      );
    }

    Widget interactive = Material(
      color: Colors.transparent,
      borderRadius: widget.borderRadius,
      child: InkWell(
        borderRadius: widget.borderRadius,
        onTap: _enabled ? _handleTap : null,
        onLongPress: widget.onLongPress,
        onHighlightChanged: _enabled ? _setPressed : null,
        child: content,
      ),
    );

    if (widget.tooltip != null) {
      interactive = Tooltip(message: widget.tooltip!, child: interactive);
    }

    if (widget.semanticLabel != null) {
      interactive = Semantics(
        button: _enabled,
        enabled: _enabled,
        label: widget.semanticLabel,
        child: interactive,
      );
    }

    return interactive;
  }
}
