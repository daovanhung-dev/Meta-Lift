import 'package:metalift_mobile/modules/admin/system_configuration/model.dart';

/// Chuẩn bị danh mục quy chuẩn vận hành hiển thị trên màn Cấu hình hệ thống.
class AdminSystemConfigurationController {
  /// Tạo controller cho màn danh mục quy chuẩn hệ thống.
  const AdminSystemConfigurationController();

  /// Trả danh sách các nhóm quy chuẩn đang áp dụng toàn công ty.
  AdminSystemConfigurationModel
  get state => const AdminSystemConfigurationModel(
    isAvailable: false,
    message: 'Các danh mục tiêu chuẩn đang được khóa bảo vệ để đảm bảo quy trình vận hành đồng bộ trên toàn công ty.',
    sections: [
      AdminConfigurationSectionModel(
        title: 'Danh mục kiểm tra theo bước',
        subtitle:
            'Khảo sát ban đầu, hố pit, kiểm tra tầng, OH, lắp đặt và bảo trì',
      ),
      AdminConfigurationSectionModel(
        title: 'Nhắc lịch và chu kỳ bảo trì',
        subtitle:
            'Lịch nhắc tự động, tần suất kiểm tra và gia hạn kỳ tiếp theo',
      ),
      AdminConfigurationSectionModel(
        title: 'Thông báo theo vai trò',
        subtitle: 'Admin, Sale, Kỹ thuật và Khách hàng',
      ),
      AdminConfigurationSectionModel(
        title: 'Tiêu chí đánh giá và nhật ký',
        subtitle: 'Đánh giá chăm sóc khách hàng, khảo sát và nhật ký hoạt động',
      ),
    ],
  );
}
