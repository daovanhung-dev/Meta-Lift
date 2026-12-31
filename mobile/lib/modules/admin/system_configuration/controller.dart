import 'package:metalift_mobile/modules/admin/system_configuration/model.dart';

/// Chuẩn bị trạng thái cấu hình dựa trên contract backend hiện có.
class AdminSystemConfigurationController {
  /// Tạo controller cho màn cấu hình chỉ đọc.
  const AdminSystemConfigurationController();

  /// State không bật thao tác khi backend chưa có endpoint cấu hình.
  AdminSystemConfigurationModel get state =>
      const AdminSystemConfigurationModel(
        isAvailable: false,
        message: 'Các danh mục chuẩn đang ở chế độ chỉ đọc để giữ nhất quán quy trình vận hành. Liên hệ quản trị kỹ thuật khi cần cập nhật quy chuẩn.',
        sections: [
          AdminConfigurationSectionModel(
            title: 'Checklist theo quy trình',
            subtitle: 'Khảo sát ban đầu, PIT, tầng, OH, lắp đặt và bảo trì',
          ),
          AdminConfigurationSectionModel(
            title: 'Nhắc lịch và chu kỳ bảo trì',
            subtitle: 'Lịch nhắc, tần suất và quy tắc gia hạn',
          ),
          AdminConfigurationSectionModel(
            title: 'Thông báo theo vai trò',
            subtitle: 'Admin, Sale, Kỹ thuật và Khách hàng',
          ),
          AdminConfigurationSectionModel(
            title: 'Tiêu chí đánh giá và audit',
            subtitle: 'Đánh giá chăm sóc Sale, SiteVisit và lịch sử hệ thống',
          ),
        ],
      );
}
