// ignore_for_file: sort_constructors_first

import '../shared/model.dart';

/// Thông báo của Admin.
class AdminNotificationModel {
  /// Tạo một thông báo chuẩn hóa.
  const AdminNotificationModel({
    required this.notificationId,
    required this.kind,
    required this.message,
    required this.createdAt,
    required this.isRead,
    required this.relatedEntityType,
    required this.relatedEntityId,
  });

  /// ID thông báo.
  final String notificationId;

  /// Loại thông báo.
  final String kind;

  /// Nội dung.
  final String message;

  /// Thời điểm phát.
  final String? createdAt;

  /// Đã đọc.
  final bool isRead;

  /// Loại resource liên quan.
  final String? relatedEntityType;

  /// ID resource liên quan.
  final String? relatedEntityId;

  /// Đọc AdminNotification.
  factory AdminNotificationModel.fromJson(AdminJson json) =>
      AdminNotificationModel(
        notificationId: (json['notificationId'] ?? '').toString(),
        kind: (json['kind'] ?? '').toString(),
        message: (json['message'] ?? '').toString(),
        createdAt: adminOptionalString(json['createdAt']),
        isRead: json['readAt'] != null,
        relatedEntityType: adminOptionalString(json['relatedEntityType']),
        relatedEntityId: adminOptionalString(json['relatedEntityId']),
      );
}
