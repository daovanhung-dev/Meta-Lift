import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Định dạng thời điểm backend theo giờ thiết bị.
String adminFormatDate(String? raw, {String pattern = 'dd/MM/yyyy • HH:mm'}) {
  if (raw == null || raw.isEmpty) {
    return 'Chưa có thời điểm';
  }
  final date = DateTime.tryParse(raw);
  if (date == null) {
    return raw;
  }
  return DateFormat(pattern).format(date.toLocal());
}

/// Tên tiếng Việt của các giai đoạn dự án.
String adminStageLabel(String stage) => switch (stage) {
  'HANDOVER' => 'Chờ phân công',
  'INITIAL_SURVEY' => 'Khảo sát đầu tiên',
  'CONSTRUCTION_TO_OH' => 'Hố pit & OH',
  'INSTALLATION' => 'Đang lắp đặt',
  'COMPLETED' => 'Hoàn thành',
  _ => 'Chưa phân loại',
};

/// Tên hiển thị của loại nhân sự.
String adminEmployeeRoleLabel(String role) => switch (role) {
  'SALE' => 'Sale',
  'TECHNICIAN' => 'Kỹ thuật',
  _ => 'Nhân sự',
};

/// Mở màn Thông báo Admin từ thanh công cụ.
void openAdminNotifications(BuildContext context) {
  context.push('/admin/notifications');
}
