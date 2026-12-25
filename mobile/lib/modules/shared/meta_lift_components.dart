import 'package:flutter/material.dart';
import 'package:metalift_mobile/core/constants/meta_lift_design_tokens.dart';

/// Dựng khung màn hình responsive theo khoảng lề và màu Stitch.
class MetaLiftPage extends StatelessWidget {
  const MetaLiftPage({
    required this.title,
    required this.children,
    this.subtitle,
    this.onBack,
    this.trailing,
    this.bottomNavigationBar,
    this.backgroundColor = MetaLiftDesignTokens.background,
    super.key,
  });

  final String title;
  final String? subtitle;
  final List<Widget> children;
  final VoidCallback? onBack;
  final Widget? trailing;
  final Widget? bottomNavigationBar;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: backgroundColor,
    bottomNavigationBar: bottomNavigationBar,
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  MetaLiftDesignTokens.pageMargin,
                  10,
                  MetaLiftDesignTokens.pageMargin,
                  28,
                ),
                sliver: SliverList.list(
                  children: [
                    Row(
                      children: [
                        if (onBack != null) ...[
                          IconButton(
                            onPressed: onBack,
                            tooltip: 'Quay lại',
                            icon: const Icon(Icons.arrow_back_ios_new_rounded),
                          ),
                          const SizedBox(width: 4),
                        ],
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  fontSize: 28,
                                  height: 1.18,
                                  letterSpacing: -0.5,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                        ?trailing,
                      ],
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        subtitle!,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: MetaLiftDesignTokens.secondaryText,
                          height: 1.4,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    ...children,
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Card trắng có đường viền mảnh và bo góc theo design system.
class MetaLiftCard extends StatelessWidget {
  const MetaLiftCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.color = MetaLiftDesignTokens.surface,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final content = Padding(padding: padding, child: child);
    return Container(
      decoration: BoxDecoration(
        color: color,
        border: Border.all(color: MetaLiftDesignTokens.border),
        borderRadius: BorderRadius.circular(MetaLiftDesignTokens.cardRadius),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: onTap == null
          ? content
          : Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(
                MetaLiftDesignTokens.cardRadius,
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(
                  MetaLiftDesignTokens.cardRadius,
                ),
                onTap: onTap,
                child: content,
              ),
            ),
    );
  }
}

/// Card số liệu gọn cho dashboard và hiệu suất.
class MetaLiftMetricCard extends StatelessWidget {
  const MetaLiftMetricCard({
    required this.label,
    required this.value,
    this.caption,
    this.icon,
    this.accent = MetaLiftDesignTokens.gold,
    super.key,
  });

  final String label;
  final String value;
  final String? caption;
  final IconData? icon;
  final Color accent;

  @override
  Widget build(BuildContext context) => MetaLiftCard(
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: MetaLiftDesignTokens.secondaryText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (icon != null) Icon(icon, size: 18, color: accent),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: MetaLiftDesignTokens.text,
          ),
        ),
        if (caption != null) ...[
          const SizedBox(height: 2),
          Text(
            caption!,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: MetaLiftDesignTokens.secondaryText),
          ),
        ],
      ],
    ),
  );
}

/// Nhãn trạng thái dùng màu nền dịu, chữ đậm dễ đọc.
class MetaLiftStatusBadge extends StatelessWidget {
  const MetaLiftStatusBadge({
    required this.label,
    this.kind = MetaLiftStatusKind.neutral,
    super.key,
  });

  final String label;
  final MetaLiftStatusKind kind;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (kind) {
      MetaLiftStatusKind.success => (
        MetaLiftDesignTokens.successContainer,
        MetaLiftDesignTokens.success,
      ),
      MetaLiftStatusKind.warning => (
        MetaLiftDesignTokens.warningContainer,
        MetaLiftDesignTokens.warning,
      ),
      MetaLiftStatusKind.error => (
        MetaLiftDesignTokens.errorContainer,
        MetaLiftDesignTokens.error,
      ),
      MetaLiftStatusKind.neutral => (
        const Color(0xFFECECF0),
        MetaLiftDesignTokens.secondaryText,
      ),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: foreground, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

/// Kiểu màu cho badge trạng thái.
enum MetaLiftStatusKind { neutral, success, warning, error }

/// Thông báo nghiệp vụ giúp phân biệt trạng thái API với dữ liệu mẫu.
class MetaLiftNotice extends StatelessWidget {
  const MetaLiftNotice({
    required this.title,
    required this.message,
    this.icon = Icons.info_outline_rounded,
    this.kind = MetaLiftStatusKind.neutral,
    super.key,
  });

  final String title;
  final String message;
  final IconData icon;
  final MetaLiftStatusKind kind;

  @override
  Widget build(BuildContext context) {
    final color = switch (kind) {
      MetaLiftStatusKind.success => MetaLiftDesignTokens.success,
      MetaLiftStatusKind.warning => MetaLiftDesignTokens.warning,
      MetaLiftStatusKind.error => MetaLiftDesignTokens.error,
      MetaLiftStatusKind.neutral => MetaLiftDesignTokens.link,
    };
    return MetaLiftCard(
      color: Color.alphaBlend(color.withAlpha(12), Colors.white),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: const TextStyle(
                    color: MetaLiftDesignTokens.secondaryText,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Tiêu đề phân đoạn thống nhất giữa các module.
class MetaLiftSectionTitle extends StatelessWidget {
  const MetaLiftSectionTitle(this.title, {this.trailing, super.key});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontSize: 17, fontWeight: FontWeight.w700),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

/// Field có margin và viền khớp với các form trong Stitch.
class MetaLiftTextField extends StatelessWidget {
  const MetaLiftTextField({
    required this.controller,
    required this.label,
    this.hint,
    this.keyboardType,
    this.maxLines = 1,
    this.obscureText = false,
    this.validator,
    this.prefixIcon,
    this.readOnly = false,
    this.onTap,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final TextInputType? keyboardType;
  final int maxLines;
  final bool obscureText;
  final String? Function(String?)? validator;
  final IconData? prefixIcon;
  final bool readOnly;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    keyboardType: keyboardType,
    maxLines: maxLines,
    obscureText: obscureText,
    validator: validator,
    readOnly: readOnly,
    onTap: onTap,
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: prefixIcon == null ? null : Icon(prefixIcon),
      filled: true,
      fillColor: MetaLiftDesignTokens.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(MetaLiftDesignTokens.inputRadius),
        borderSide: const BorderSide(color: MetaLiftDesignTokens.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(MetaLiftDesignTokens.inputRadius),
        borderSide: const BorderSide(color: MetaLiftDesignTokens.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(MetaLiftDesignTokens.inputRadius),
        borderSide: const BorderSide(
          color: MetaLiftDesignTokens.obsidian,
          width: 1.5,
        ),
      ),
    ),
  );
}

/// Hành động pill dùng chung, hỗ trợ trạng thái đang gửi.
class MetaLiftPrimaryButton extends StatelessWidget {
  const MetaLiftPrimaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.isBusy = false,
    this.expand = true,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isBusy;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final button = FilledButton.icon(
      onPressed: isBusy ? null : onPressed,
      icon: isBusy
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(icon ?? Icons.arrow_forward_rounded, size: 18),
      label: Text(label),
      style: FilledButton.styleFrom(
        backgroundColor: MetaLiftDesignTokens.obsidian,
        foregroundColor: Colors.white,
        minimumSize: const Size(52, 52),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// Skeleton-safe loading state cho màn hình API-backed.
class MetaLiftLoadingState extends StatelessWidget {
  const MetaLiftLoadingState({this.label = 'Đang tải dữ liệu…', super.key});

  final String label;

  @override
  Widget build(BuildContext context) => MetaLiftCard(
    child: Row(
      children: [
        const SizedBox.square(
          dimension: 22,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        const SizedBox(width: 12),
        Expanded(child: Text(label)),
      ],
    ),
  );
}

/// Empty state có lời giải thích thay vì tạo dữ liệu giả.
class MetaLiftEmptyState extends StatelessWidget {
  const MetaLiftEmptyState({
    required this.title,
    required this.message,
    this.icon = Icons.inbox_outlined,
    super.key,
  });

  final String title;
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => MetaLiftCard(
    child: Column(
      children: [
        Icon(icon, size: 32, color: MetaLiftDesignTokens.secondaryText),
        const SizedBox(height: 10),
        Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: MetaLiftDesignTokens.secondaryText,
            height: 1.4,
          ),
        ),
      ],
    ),
  );
}
