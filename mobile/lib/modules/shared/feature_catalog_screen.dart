import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/core/constants/meta_lift_design_tokens.dart';
import 'package:metalift_mobile/modules/shared/meta_lift_components.dart';

/// Một chức năng trong danh mục role, có thể điều hướng hoặc chỉ hiển thị trạng thái.
class RoleFeatureCatalogItem {
  const RoleFeatureCatalogItem({
    required this.title,
    required this.description,
    required this.status,
    this.location,
  });

  final String title;
  final String description;
  final String status;
  final String? location;

  bool get isAvailable => location != null;
}

/// Danh mục chức năng theo role, sắp theo các chặng trong BD.
class RoleFeatureCatalog {
  static const Map<String, Map<String, List<RoleFeatureCatalogItem>>> groups = {
    'Admin': {
      'Điều hành hệ thống': [
        RoleFeatureCatalogItem(
          title: 'Tổng quan vận hành',
          description: 'Theo dõi tình hình hoạt động và các việc cần xử lý.',
          status: 'Có thể sử dụng',
          location: '/admin',
        ),
        RoleFeatureCatalogItem(
          title: 'Quản lý nhân sự',
          description: 'Xem nhân sự, hồ sơ và thông tin chăm sóc khách hàng.',
          status: 'Có thể sử dụng',
          location: '/admin/employees',
        ),
        RoleFeatureCatalogItem(
          title: 'Quản lý khách hàng tiềm năng',
          description: 'Xem danh sách Lead và tình trạng hiện tại.',
          status: 'Một phần',
          location: '/admin/leads',
        ),
        RoleFeatureCatalogItem(
          title: 'Giám sát và chấm điểm cuộc gọi Sale',
          description:
              'Đánh giá chất lượng chăm sóc dựa trên bằng chứng hội thoại.',
          status: 'Chưa hỗ trợ',
        ),
      ],
      'Dự án và công trình': [
        RoleFeatureCatalogItem(
          title: 'Dự án và yêu cầu bàn giao',
          description: 'Theo dõi yêu cầu và trạng thái công trình.',
          status: 'Có thể sử dụng',
          location: '/admin/projects',
        ),
        RoleFeatureCatalogItem(
          title: 'Phân công kỹ thuật',
          description: 'Chọn nhân sự phụ trách từ yêu cầu công trình.',
          status: 'Có thể sử dụng',
          location: '/admin/projects',
        ),
        RoleFeatureCatalogItem(
          title: 'Theo dõi khảo sát, hố PIT và OH',
          description: 'Xem tiến độ khảo sát và báo cáo công trình.',
          status: 'Một phần',
          location: '/admin/projects',
        ),
      ],
      'Hợp đồng và chăm sóc khách hàng': [
        RoleFeatureCatalogItem(
          title: 'Báo giá và hồ sơ thương mại',
          description: 'Duyệt báo giá, quản lý bảng giá và hồ sơ pháp nhân.',
          status: 'Có thể sử dụng',
          location: '/admin/commercial',
        ),
        RoleFeatureCatalogItem(
          title: 'Duyệt yêu cầu hợp đồng',
          description: 'Kiểm tra hồ sơ, yêu cầu bổ sung hoặc quyết định duyệt.',
          status: 'Có thể sử dụng',
          location: '/admin/contract-requests',
        ),
      ],
      'Thông báo và trợ lý': [
        RoleFeatureCatalogItem(
          title: 'Thông báo',
          description: 'Xem và đánh dấu thông báo đã đọc.',
          status: 'Có thể sử dụng',
          location: '/admin/notifications',
        ),
        RoleFeatureCatalogItem(
          title: 'Trợ lý AI',
          description: 'Xem phát hiện và gửi chỉ thị xử lý.',
          status: 'Có thể sử dụng',
          location: '/admin/ai',
        ),
        RoleFeatureCatalogItem(
          title: 'AI tự quét và hỏi Admin liên tục',
          description: 'Tự động rà soát toàn hệ thống và chờ chỉ thị.',
          status: 'Chưa hỗ trợ',
        ),
        RoleFeatureCatalogItem(
          title: 'Cấu hình hệ thống',
          description: 'API quản lý cấu hình chưa được cung cấp.',
          status: 'Chưa hỗ trợ',
        ),
      ],
    },
    'Sale': {
      'Khách hàng và chăm sóc': [
        RoleFeatureCatalogItem(
          title: 'Danh sách khách hàng',
          description: 'Tìm và theo dõi Lead được giao.',
          status: 'Có thể sử dụng',
          location: '/sale/customers',
        ),
        RoleFeatureCatalogItem(
          title: 'Tạo khách hàng tiềm năng',
          description: 'Ghi nhận thông tin khách hàng mới.',
          status: 'Có thể sử dụng',
          location: '/sale/customers/new',
        ),
        RoleFeatureCatalogItem(
          title: 'CRM và lịch sử chăm sóc',
          description: 'Xem hội thoại, đánh giá và thông tin Lead.',
          status: 'Có thể sử dụng',
          location: '/sale/customers',
        ),
        RoleFeatureCatalogItem(
          title: 'Gọi điện và ghi âm trong ứng dụng',
          description: 'Ứng dụng hiện chỉ chuyển sang cuộc gọi điện thoại; chưa có VoIP hoặc ghi âm.',
          status: 'Một phần',
          location: '/sale/customers',
        ),
        RoleFeatureCatalogItem(
          title: 'Phân tích cảm xúc và gợi ý tiếp cận',
          description: 'Mở từ hồ sơ Lead; không tự tạo bản ghi hội thoại.',
          status: 'Một phần',
          location: '/sale/customers',
        ),
        RoleFeatureCatalogItem(
          title: 'Tự động phân loại khách sau hội thoại',
          description: 'Tự nhận diện và cập nhật tiềm năng từ cuộc trò chuyện.',
          status: 'Chưa hỗ trợ',
        ),
      ],
      'Hợp đồng và bàn giao': [
        RoleFeatureCatalogItem(
          title: 'Lập phương án và báo giá',
          description: 'Cấu hình nhiều thang, tạo bản vẽ sơ bộ và trình duyệt báo giá.',
          status: 'Có thể sử dụng',
          location: '/sale/contracts/commercial',
        ),
        RoleFeatureCatalogItem(
          title: 'Hợp đồng và lịch ký',
          description: 'Theo dõi yêu cầu hợp đồng và lịch xác nhận.',
          status: 'Có thể sử dụng',
          location: '/sale/contracts',
        ),
        RoleFeatureCatalogItem(
          title: 'Xác nhận ký hợp đồng',
          description: 'Mở danh sách lịch ký rồi chọn hồ sơ cần xác nhận.',
          status: 'Có thể sử dụng',
          location: '/sale/contracts',
        ),
        RoleFeatureCatalogItem(
          title: 'Bàn giao dự án cho Admin',
          description: 'Liên kết khách hàng và gửi thông tin công trình.',
          status: 'Có thể sử dụng',
          location: '/sale/handover',
        ),
        RoleFeatureCatalogItem(
          title: 'Hiệu suất chăm sóc',
          description: 'Xem dữ liệu hiệu suất được API trả về.',
          status: 'Một phần',
          location: '/sale/performance',
        ),
      ],
    },
    'Kỹ thuật': {
      'Khảo sát công trình': [
        RoleFeatureCatalogItem(
          title: 'Lịch trình và nhắc lịch',
          description: 'Xem lịch khảo sát và lịch công trình.',
          status: 'Một phần',
          location: '/engineer',
        ),
        RoleFeatureCatalogItem(
          title: 'Dự án được phân công',
          description: 'Xem công trình và thông tin hiện trạng.',
          status: 'Có thể sử dụng',
          location: '/engineer/projects',
        ),
        RoleFeatureCatalogItem(
          title: 'Lên hoặc đề nghị đổi lịch khảo sát',
          description: 'Mở dự án để chọn lịch liên quan.',
          status: 'Có thể sử dụng',
          location: '/engineer/projects',
        ),
        RoleFeatureCatalogItem(
          title: 'Check-in GPS và cập nhật hiện trạng',
          description:
              'Chọn lịch khảo sát để check-in; tải ảnh chưa được hỗ trợ.',
          status: 'Một phần',
          location: '/engineer',
        ),
        RoleFeatureCatalogItem(
          title: 'Nhắc lịch ba ngày liên tiếp',
          description: 'Tự gửi một thông báo mỗi ngày trong ba ngày.',
          status: 'Chưa hỗ trợ',
        ),
        RoleFeatureCatalogItem(
          title: 'Khách đánh giá sau mỗi lần khảo sát',
          description: 'Gửi phản hồi gắn với lần ghé công trình.',
          status: 'Có thể sử dụng',
          location: '/engineer/projects',
        ),
        RoleFeatureCatalogItem(
          title: 'Báo cáo hoàn thiện OH',
          description: 'Chọn công trình và lần khảo sát liên quan.',
          status: 'Có thể sử dụng',
          location: '/engineer',
        ),
      ],
      'Lắp đặt và bảo trì': [
        RoleFeatureCatalogItem(
          title: 'Theo dõi lắp đặt',
          description: 'Ghi nhận thỏa thuận, tiến độ và checklist.',
          status: 'Một phần',
          location: '/engineer/installation',
        ),
        RoleFeatureCatalogItem(
          title: 'Hoàn tất các mốc lắp đặt',
          description: 'Cập nhật checklist và mốc theo kế hoạch.',
          status: 'Có thể sử dụng',
          location: '/engineer/installation',
        ),
        RoleFeatureCatalogItem(
          title: 'Lịch bảo trì',
          description: 'Xem các lịch bảo trì được giao.',
          status: 'Có thể sử dụng',
          location: '/engineer/maintenance',
        ),
        RoleFeatureCatalogItem(
          title: 'Thực hiện bảo trì và checklist',
          description: 'API cập nhật thao tác bảo trì chưa được cung cấp.',
          status: 'Chưa hỗ trợ',
        ),
      ],
    },
    'Khách hàng': {
      'Công trình của tôi': [
        RoleFeatureCatalogItem(
          title: 'Tổng quan dự án',
          description: 'Xem dự án được liên kết với tài khoản.',
          status: 'Có thể sử dụng',
          location: '/customer',
        ),
        RoleFeatureCatalogItem(
          title: 'Tiến độ công trình',
          description: 'Chọn dự án để xem timeline và tiến độ.',
          status: 'Có thể sử dụng',
          location: '/customer/progress',
        ),
        RoleFeatureCatalogItem(
          title: 'Liên hệ kỹ thuật phụ trách',
          description: 'Xem kỹ thuật và chuyển sang gọi điện hoặc chat.',
          status: 'Một phần',
          location: '/customer/engineer',
        ),
        RoleFeatureCatalogItem(
          title: 'Đánh giá sau buổi khảo sát',
          description: 'Chọn dự án và lần ghé để gửi phản hồi.',
          status: 'Có thể sử dụng',
          location: '/customer/progress',
        ),
      ],
      'Bảo trì': [
        RoleFeatureCatalogItem(
          title: 'Lịch và lịch sử bảo trì',
          description: 'Xem lịch sử bảo trì khi dữ liệu có sẵn.',
          status: 'Một phần',
          location: '/customer/maintenance',
        ),
        RoleFeatureCatalogItem(
          title: 'Yêu cầu hoặc xác nhận bảo trì',
          description:
              'API thao tác bảo trì phía khách hàng chưa được cung cấp.',
          status: 'Chưa hỗ trợ',
        ),
      ],
    },
  };
}

/// Hiển thị danh mục chức năng đã lọc theo role hiện tại.
class RoleFeatureCatalogScreen extends StatelessWidget {
  const RoleFeatureCatalogScreen({required this.role, super.key});

  final String role;

  @override
  Widget build(BuildContext context) {
    final groups = RoleFeatureCatalog.groups[role] ?? const {};
    return MetaLiftPage(
      title: 'Tính năng',
      subtitle: 'Các chức năng dành cho $role theo quy trình Meta Lift.',
      children: [
        for (final group in groups.entries) ...[
          Text(
            group.key,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          for (final item in group.value) ...[
            MetaLiftCard(
              onTap: item.isAvailable ? () => context.go(item.location!) : null,
              color: item.isAvailable
                  ? MetaLiftDesignTokens.surface
                  : const Color(0xFFF5F5F6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    item.isAvailable
                        ? Icons.arrow_outward_rounded
                        : Icons.lock_outline_rounded,
                    color: item.isAvailable
                        ? MetaLiftDesignTokens.link
                        : MetaLiftDesignTokens.secondaryText,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.description,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: MetaLiftDesignTokens.secondaryText,
                                height: 1.35,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          item.status,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: item.isAvailable
                                    ? MetaLiftDesignTokens.link
                                    : MetaLiftDesignTokens.secondaryText,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}
