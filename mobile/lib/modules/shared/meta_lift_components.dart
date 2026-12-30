import 'package:flutter/material.dart';
import 'package:metalift_mobile/core/constants/meta_lift_design_tokens.dart';

/// Dựng khung màn hình responsive theo khoảng lề và màu Stitch.
///
/// Nội dung nằm trong vùng cuộn có chiều rộng tối đa; thanh dưới được giữ cố định.
class MetaLiftPage extends StatelessWidget {
  /// Tạo khung trang với tiêu đề, nội dung và các vùng tùy chọn.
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

  /// Tiêu đề chính hiển thị ở đầu trang.
  final String title;

  /// Mô tả ngắn tùy chọn nằm dưới tiêu đề.
  final String? subtitle;

  /// Nội dung được đặt trong vùng cuộn của trang.
  final List<Widget> children;

  /// Callback bật nút quay lại.
  final VoidCallback? onBack;

  /// Widget phụ đặt cạnh tiêu đề, ví dụ badge trạng thái.
  final Widget? trailing;

  /// Thanh thao tác cố định ở cuối trang.
  final Widget? bottomNavigationBar;

  /// Màu nền riêng; mặc định dùng token nền chung.
  final Color backgroundColor;

  /// Dựng scaffold, vùng an toàn và danh sách nội dung có cuộn.
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: backgroundColor,
    bottomNavigationBar: bottomNavigationBar,
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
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
  /// Tạo card với padding, màu nền và thao tác chạm tùy chọn.
  const MetaLiftCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.color = MetaLiftDesignTokens.surface,
    super.key,
  });

  /// Nội dung được đặt bên trong card.
  final Widget child;

  /// Khoảng đệm bao quanh [child].
  final EdgeInsetsGeometry padding;

  /// Callback tùy chọn biến card thành vùng có thể chạm.
  final VoidCallback? onTap;

  /// Màu bề mặt card.
  final Color color;

  /// Chỉ bọc bằng Material và InkWell khi card có callback chạm.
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
  /// Tạo ô metric; caption và icon có thể bỏ khi dữ liệu không có.
  const MetaLiftMetricCard({
    required this.label,
    required this.value,
    this.caption,
    this.icon,
    this.accent = MetaLiftDesignTokens.gold,
    super.key,
  });

  /// Nhãn mô tả metric.
  final String label;

  /// Giá trị metric cần làm nổi bật.
  final String value;

  /// Chú thích tùy chọn bên dưới giá trị.
  final String? caption;

  /// Icon tùy chọn đặt cạnh nhãn.
  final IconData? icon;

  /// Màu nhấn dùng cho icon.
  final Color accent;

  /// Dùng cùng bề mặt card để metric theo design system chung.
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
  /// Tạo badge với sắc thái hiển thị được chọn qua [kind].
  const MetaLiftStatusBadge({
    required this.label,
    this.kind = MetaLiftStatusKind.neutral,
    super.key,
  });

  /// Nội dung trạng thái hiển thị trong badge.
  final String label;

  /// Sắc thái màu của badge.
  final MetaLiftStatusKind kind;

  /// Ánh xạ sắc thái sang màu, không tự suy ra trạng thái nghiệp vụ.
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
///
/// Các giá trị chỉ điều khiển trình bày, không thay thế trạng thái API.
enum MetaLiftStatusKind { neutral, success, warning, error }

/// Thông báo nghiệp vụ giúp phân biệt trạng thái API với dữ liệu mẫu.
class MetaLiftNotice extends StatelessWidget {
  /// Tạo thông báo có sắc thái và biểu tượng tùy chọn.
  const MetaLiftNotice({
    required this.title,
    required this.message,
    this.icon = Icons.info_outline_rounded,
    this.kind = MetaLiftStatusKind.neutral,
    super.key,
  });

  /// Tiêu đề ngắn của thông báo.
  final String title;

  /// Giải thích trạng thái hoặc giới hạn hiện tại.
  final String message;

  /// Biểu tượng đại diện cho sắc thái thông báo.
  final IconData icon;

  /// Sắc thái màu dùng cho icon và nền.
  final MetaLiftStatusKind kind;

  /// Gom tiêu đề, mô tả và thao tác retry trong cùng một vùng thông báo.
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
  /// Tạo tiêu đề section kèm widget phụ tùy chọn ở mép phải.
  const MetaLiftSectionTitle(this.title, {this.trailing, super.key});

  /// Nội dung tiêu đề của section.
  final String title;

  /// Widget tùy chọn đặt ở mép phải tiêu đề.
  final Widget? trailing;

  /// Căn tiêu đề và trailing trên cùng một hàng responsive.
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
  /// Tạo field dùng chung label, validator và cấu hình nhập liệu.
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

  /// Controller giữ nội dung nhập và vị trí con trỏ.
  final TextEditingController controller;

  /// Nhãn nằm trong viền của field.
  final String label;

  /// Gợi ý nhập liệu tùy chọn.
  final String? hint;

  /// Kiểu bàn phím phù hợp với nội dung cần nhập.
  final TextInputType? keyboardType;

  /// Số dòng tối đa của vùng nhập.
  final int maxLines;

  /// Cờ cho biết nội dung nhập có được che như mật khẩu.
  final bool obscureText;

  /// Hàm kiểm tra nội dung, trả về thông báo khi không hợp lệ.
  final String? Function(String?)? validator;

  /// Icon tùy chọn đặt trước nội dung nhập.
  final IconData? prefixIcon;

  /// Cờ cho biết field ở chế độ chỉ đọc và không mở bàn phím.
  final bool readOnly;

  /// Callback tùy chọn chạy khi người dùng chạm field.
  final VoidCallback? onTap;

  /// Chuyển cấu hình field sang `TextFormField` theo design token chung.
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
  /// Tạo CTA chính; callback null hoặc trạng thái busy sẽ khóa nút.
  const MetaLiftPrimaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.isBusy = false,
    this.expand = true,
    super.key,
  });

  /// Nhãn CTA chính.
  final String label;

  /// Callback chạy khi nút được nhấn và không bận.
  final VoidCallback? onPressed;

  /// Icon tùy chọn thay icon mũi tên mặc định.
  final IconData? icon;

  /// Cờ cho biết request đang gửi và nút cần bị khóa.
  final bool isBusy;

  /// Cờ cho biết nút có chiếm toàn bộ chiều rộng khả dụng.
  final bool expand;

  /// Thay icon bằng progress indicator trong khi request đang gửi.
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
  /// Tạo loading state với nhãn theo ngữ cảnh màn hình.
  const MetaLiftLoadingState({this.label = 'Đang tải dữ liệu…', super.key});

  /// Nhãn giải thích tiến trình hiện tại.
  final String label;

  /// Dùng card trung tính để phân biệt loading với dữ liệu đã tải.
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
  /// Tạo empty state kèm icon tùy chọn và lời giải thích.
  const MetaLiftEmptyState({
    required this.title,
    required this.message,
    this.icon = Icons.inbox_outlined,
    super.key,
  });

  /// Tiêu đề của trạng thái rỗng.
  final String title;

  /// Giải thích vì sao hiện không có record để hiển thị.
  final String message;

  /// Icon tùy chọn minh họa trạng thái rỗng.
  final IconData icon;

  /// Hiển thị nguyên nhân danh sách rỗng mà không tạo record giả.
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
