import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/design_system/design_system.dart';

/// Một chức năng trong danh mục role, có thể điều hướng hoặc hiển thị trạng thái.
class RoleFeatureCatalogItem {
  /// Tạo mục tính năng theo vai trò.
  const RoleFeatureCatalogItem({
    required this.title,
    required this.description,
    required this.status,
    required this.icon,
    this.location,
  });

  final String title;
  final String description;
  final String status;
  final IconData icon;
  final String? location;

  bool get isAvailable => location != null;
}

/// Danh mục chức năng theo role, sắp theo các chặng nghiệp vụ trong BD.
class RoleFeatureCatalog {
  static const Map<String, Map<String, List<RoleFeatureCatalogItem>>> groups = {
    'Admin': {
      'Điều hành hệ thống': [
        RoleFeatureCatalogItem(
          title: 'Tổng quan vận hành',
          description: 'Theo dõi tình hình hoạt động và các việc cần xử lý.',
          status: 'Có thể sử dụng',
          icon: Icons.dashboard_rounded,
          location: '/admin',
        ),
        RoleFeatureCatalogItem(
          title: 'Quản lý nhân sự',
          description: 'Xem nhân sự, hồ sơ và thông tin chăm sóc khách hàng.',
          status: 'Có thể sử dụng',
          icon: Icons.groups_rounded,
          location: '/admin/employees',
        ),
        RoleFeatureCatalogItem(
          title: 'Quản lý khách hàng tiềm năng',
          description:
              'Nhập data, phân công Sale và theo dõi trạng thái chăm sóc.',
          status: 'Có thể sử dụng',
          icon: Icons.people_alt_rounded,
          location: '/admin/leads',
        ),
        RoleFeatureCatalogItem(
          title: 'Giám sát và chấm điểm chăm sóc Sale',
          description:
              'Xem điểm đánh giá AI, lịch sử hội thoại và bằng chứng chăm sóc.',
          status: 'Có thể sử dụng',
          icon: Icons.fact_check_rounded,
          location: '/admin/employees',
        ),
      ],
      'Dự án và công trình': [
        RoleFeatureCatalogItem(
          title: 'Dự án và yêu cầu bàn giao',
          description: 'Theo dõi yêu cầu, QT-KT-01 và lịch sử bảo trì.',
          status: 'Có thể sử dụng',
          icon: Icons.apartment_rounded,
          location: '/admin/projects',
        ),
        RoleFeatureCatalogItem(
          title: 'Rà soát vị trí GPS ngoại lệ',
          description: 'Duyệt hoặc từ chối lượt check-in thiếu/lệch GPS.',
          status: 'Có thể sử dụng',
          icon: Icons.location_searching_rounded,
          location: '/admin/location-reviews',
        ),
        RoleFeatureCatalogItem(
          title: 'Duyệt yêu cầu đổi / hủy lịch',
          description:
              'Xét duyệt đổi lịch khảo sát và cập nhật chuỗi nhắc lịch.',
          status: 'Có thể sử dụng',
          icon: Icons.edit_calendar_rounded,
          location: '/admin/schedule-changes',
        ),
        RoleFeatureCatalogItem(
          title: 'Mẫu checklist lắp đặt',
          description:
              'Khởi tạo và kích hoạt mẫu thang kính / thang hố gạch.',
          status: 'Có thể sử dụng',
          icon: Icons.checklist_rtl_rounded,
          location: '/admin/installation-templates',
        ),
      ],
      'Hợp đồng và chăm sóc khách hàng': [
        RoleFeatureCatalogItem(
          title: 'Báo giá và hồ sơ thương mại',
          description: 'Duyệt báo giá, quản lý bảng giá và hồ sơ pháp nhân.',
          status: 'Có thể sử dụng',
          icon: Icons.request_quote_rounded,
          location: '/admin/commercial',
        ),
        RoleFeatureCatalogItem(
          title: 'Duyệt yêu cầu hợp đồng',
          description: 'Kiểm tra hồ sơ, yêu cầu bổ sung hoặc quyết định duyệt.',
          status: 'Có thể sử dụng',
          icon: Icons.description_rounded,
          location: '/admin/contract-requests',
        ),
      ],
      'Thông báo và trợ lý': [
        RoleFeatureCatalogItem(
          title: 'Thông báo',
          description: 'Xem và đánh dấu thông báo đã đọc.',
          status: 'Có thể sử dụng',
          icon: Icons.notifications_rounded,
          location: '/admin/notifications',
        ),
        RoleFeatureCatalogItem(
          title: 'Trợ lý AI & Chỉ thị vận hành',
          description: 'Xem phát hiện AI tự động và gửi chỉ thị tới đúng Sale.',
          status: 'Có thể sử dụng',
          icon: Icons.auto_awesome_rounded,
          location: '/admin/ai',
        ),
      ],
    },
    'Sale': {
      'Khách hàng và chăm sóc': [
        RoleFeatureCatalogItem(
          title: 'Danh sách khách hàng',
          description: 'Tìm và theo dõi Lead được giao.',
          status: 'Có thể sử dụng',
          icon: Icons.person_search_rounded,
          location: '/sale/customers',
        ),
        RoleFeatureCatalogItem(
          title: 'Tạo khách hàng tiềm năng',
          description: 'Ghi nhận thông tin khách hàng mới.',
          status: 'Có thể sử dụng',
          icon: Icons.person_add_alt_1_rounded,
          location: '/sale/customers/new',
        ),
        RoleFeatureCatalogItem(
          title: 'CRM và lịch sử chăm sóc',
          description: 'Xem hội thoại, đánh giá và thông tin Lead.',
          status: 'Có thể sử dụng',
          icon: Icons.history_rounded,
          location: '/sale/customers',
        ),
        RoleFeatureCatalogItem(
          title: 'Gọi điện và ghi âm trong ứng dụng',
          description:
              'Kết nối qua trình gọi điện của thiết bị và lưu ghi chú chăm sóc.',
          status: 'Một phần',
          icon: Icons.call_rounded,
          location: '/sale/customers',
        ),
        RoleFeatureCatalogItem(
          title: 'Phân tích cảm xúc và phân loại AI',
          description:
              'AI tự phân loại tiềm năng, cảm xúc và gợi ý tiếp cận.',
          status: 'Có thể sử dụng',
          icon: Icons.auto_awesome_rounded,
          location: '/sale/customers',
        ),
      ],
      'Hợp đồng và bàn giao': [
        RoleFeatureCatalogItem(
          title: 'Lập phương án và báo giá',
          description:
              'Cấu hình nhiều thang, tạo bản vẽ sơ bộ và trình duyệt báo giá.',
          status: 'Có thể sử dụng',
          icon: Icons.request_quote_rounded,
          location: '/sale/contracts/commercial',
        ),
        RoleFeatureCatalogItem(
          title: 'Hợp đồng và lịch ký',
          description: 'Theo dõi yêu cầu hợp đồng và lịch xác nhận.',
          status: 'Có thể sử dụng',
          icon: Icons.description_rounded,
          location: '/sale/contracts',
        ),
        RoleFeatureCatalogItem(
          title: 'Xác nhận ký hợp đồng',
          description: 'Mở danh sách lịch ký rồi chọn hồ sơ cần xác nhận.',
          status: 'Có thể sử dụng',
          icon: Icons.draw_rounded,
          location: '/sale/contracts',
        ),
        RoleFeatureCatalogItem(
          title: 'Bàn giao dự án cho Admin',
          description: 'Liên kết khách hàng và gửi thông tin công trình.',
          status: 'Có thể sử dụng',
          icon: Icons.outbox_rounded,
          location: '/sale/handover',
        ),
        RoleFeatureCatalogItem(
          title: 'Hiệu suất chăm sóc',
          description: 'Xem các chỉ số hiệu suất chăm sóc đã ghi nhận.',
          status: 'Một phần',
          icon: Icons.insights_rounded,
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
          icon: Icons.calendar_today_rounded,
          location: '/engineer',
        ),
        RoleFeatureCatalogItem(
          title: 'Dự án được phân công',
          description: 'Xem công trình và thông tin hiện trạng.',
          status: 'Có thể sử dụng',
          icon: Icons.apartment_rounded,
          location: '/engineer/projects',
        ),
        RoleFeatureCatalogItem(
          title: 'Lên hoặc đề nghị đổi lịch khảo sát',
          description: 'Mở dự án để chọn lịch liên quan.',
          status: 'Có thể sử dụng',
          icon: Icons.edit_calendar_rounded,
          location: '/engineer/projects',
        ),
        RoleFeatureCatalogItem(
          title: 'Check-in GPS và cập nhật hiện trạng',
          description: 'Chọn lịch khảo sát để xác minh GPS và nhập số đo.',
          status: 'Một phần',
          icon: Icons.my_location_rounded,
          location: '/engineer',
        ),
        RoleFeatureCatalogItem(
          title: 'Nhắc lịch tự động D-3 đến D-1',
          description:
              'Hệ thống tự gửi nhắc lịch khảo sát & bảo trì lúc 09:00 hằng ngày.',
          status: 'Có thể sử dụng',
          icon: Icons.notifications_active_rounded,
          location: '/engineer',
        ),
        RoleFeatureCatalogItem(
          title: 'Khách đánh giá sau mỗi lần khảo sát',
          description: 'Gửi phản hồi gắn với lần ghé công trình.',
          status: 'Có thể sử dụng',
          icon: Icons.star_rounded,
          location: '/engineer/projects',
        ),
        RoleFeatureCatalogItem(
          title: 'Báo cáo hoàn thiện OH',
          description: 'Chọn công trình và lần khảo sát liên quan.',
          status: 'Có thể sử dụng',
          icon: Icons.assignment_turned_in_rounded,
          location: '/engineer',
        ),
      ],
      'Lắp đặt và bảo trì': [
        RoleFeatureCatalogItem(
          title: 'Theo dõi lắp đặt',
          description: 'Ghi nhận thỏa thuận, tiến độ và checklist.',
          status: 'Một phần',
          icon: Icons.precision_manufacturing_rounded,
          location: '/engineer/installation',
        ),
        RoleFeatureCatalogItem(
          title: 'Hoàn tất các mốc lắp đặt',
          description: 'Cập nhật checklist và mốc theo kế hoạch.',
          status: 'Có thể sử dụng',
          icon: Icons.checklist_rtl_rounded,
          location: '/engineer/installation',
        ),
        RoleFeatureCatalogItem(
          title: 'Lịch bảo trì',
          description: 'Xem các lịch bảo trì được giao.',
          status: 'Có thể sử dụng',
          icon: Icons.build_rounded,
          location: '/engineer/maintenance',
        ),
        RoleFeatureCatalogItem(
          title: 'Thực hiện bảo trì BM-11 & Checklist',
          description:
              'Check-in GPS, chụp 5 ảnh hiện trạng, ký 2 bên và tạo kỳ sau.',
          status: 'Có thể sử dụng',
          icon: Icons.verified_rounded,
          location: '/engineer/maintenance',
        ),
      ],
    },
    'Khách hàng': {
      'Công trình của tôi': [
        RoleFeatureCatalogItem(
          title: 'Tổng quan dự án',
          description: 'Xem dự án được liên kết với tài khoản.',
          status: 'Có thể sử dụng',
          icon: Icons.home_rounded,
          location: '/customer',
        ),
        RoleFeatureCatalogItem(
          title: 'Tiến độ công trình',
          description: 'Chọn dự án để xem timeline và tiến độ.',
          status: 'Có thể sử dụng',
          icon: Icons.timeline_rounded,
          location: '/customer/progress',
        ),
        RoleFeatureCatalogItem(
          title: 'Liên hệ kỹ thuật phụ trách',
          description: 'Xem kỹ thuật và chuyển sang gọi điện hoặc chat.',
          status: 'Một phần',
          icon: Icons.engineering_rounded,
          location: '/customer/engineer',
        ),
        RoleFeatureCatalogItem(
          title: 'Đánh giá sau buổi khảo sát',
          description: 'Chọn dự án và lần ghé để gửi phản hồi.',
          status: 'Có thể sử dụng',
          icon: Icons.star_rounded,
          location: '/customer/progress',
        ),
      ],
      'Bảo trì': [
        RoleFeatureCatalogItem(
          title: 'Lịch, lịch sử và đánh giá bảo trì',
          description:
              'Xem lịch bảo trì định kỳ và đánh giá kỹ thuật viên sau hoàn tất.',
          status: 'Có thể sử dụng',
          icon: Icons.build_rounded,
          location: '/customer/maintenance',
        ),
      ],
    },
  };
}

/// Hiển thị danh mục chức năng đã lọc theo vai trò hiện tại dạng Apple Inset Grouped.
class RoleFeatureCatalogScreen extends StatelessWidget {
  /// Tạo màn danh mục tính năng cho [role].
  const RoleFeatureCatalogScreen({required this.role, super.key});

  final String role;

  @override
  Widget build(BuildContext context) {
    final colors = context.ml.colors;
    final groups = RoleFeatureCatalog.groups[role] ?? const {};
    return MlPageScaffold(
      title: 'Tính năng',
      subtitle: 'Tất cả phân hệ dành cho $role theo quy trình Meta Lift.',
      showBackButton: false,
      children: [
        for (final group in groups.entries) ...[
          MlSectionHeader(group.key),
          MlInsetGroup(
            children: [
              for (final item in group.value)
                MlListRow(
                  title: item.title,
                  subtitle: item.description,
                  icon: item.icon,
                  iconColor: item.isAvailable
                      ? colors.accent
                      : colors.secondaryLabel,
                  iconBackground: item.isAvailable
                      ? colors.accentSoft
                      : colors.fill,
                  trailing: item.status == 'Một phần'
                      ? const MlStatusBadge(
                          label: 'Một phần',
                          kind: MlStatusKind.warning,
                          showIcon: false,
                        )
                      : null,
                  showChevron: item.isAvailable,
                  onTap: item.isAvailable
                      ? () => context.go(item.location!)
                      : null,
                ),
            ],
          ),
          const SizedBox(height: MlSpacing.xl),
        ],
      ],
    );
  }
}
