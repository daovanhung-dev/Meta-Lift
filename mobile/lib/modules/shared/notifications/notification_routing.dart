/// Ánh xạ thông báo (in-app và OS push) tới đúng màn hình hồ sơ theo vai trò.
String? resolveNotificationTargetRoute({
  required String role,
  String? referenceType,
  String? referenceId,
}) {
  final normalizedRole = role.trim().toUpperCase() == 'ENGINEER'
      ? 'TECHNICIAN'
      : role.trim().toUpperCase();
  final type = (referenceType ?? '').trim().toUpperCase();
  final id = (referenceId ?? '').trim();

  if (normalizedRole == 'ADMIN') {
    return switch (type) {
      'PROJECT' when id.isNotEmpty => '/admin/projects/$id',
      'PROJECT_REQUEST' when id.isNotEmpty => '/admin/projects/assignment/$id',
      'CONTRACT_REQUEST' => '/admin/contract-requests',
      'AI_INSTRUCTION_REQUEST' when id.isNotEmpty =>
        '/admin/ai?requestId=${Uri.encodeComponent(id)}',
      'AI_CHAT_SESSION' || 'AI_CHAT_REPORT' when id.isNotEmpty =>
        '/admin/ai?sessionId=${Uri.encodeComponent(id)}',
      'AI_CHAT_SESSION' || 'AI_CHAT_REPORT' => '/admin/ai',
      'LEAD' || 'CUSTOMER_REGISTRATION' => '/admin/leads',
      'SITE_VISIT' || 'LOCATION_REVIEW' => '/admin/location-reviews',
      'SCHEDULE_CHANGE_REQUEST' => '/admin/schedule-changes',
      'SERVICE_SCHEDULE' => '/admin/projects',
      _ => null,
    };
  }
  if (normalizedRole == 'SALE') {
    return switch (type) {
      'LEAD' when id.isNotEmpty => '/sale/customers/$id',
      'CONVERSATION' when id.isNotEmpty => '/sale/conversation/$id',
      'CONTRACT_REQUEST' when id.isNotEmpty => '/sale/contracts/request/$id',
      'PROJECT' || 'VISIT_SCHEDULE' => '/sale/handover',
      _ => null,
    };
  }
  if (normalizedRole == 'TECHNICIAN') {
    return switch (type) {
      'PROJECT' when id.isNotEmpty => '/engineer/projects/$id',
      'VISIT_SCHEDULE' when id.isNotEmpty => '/engineer/schedule-detail/$id',
      'SITE_VISIT' when id.isNotEmpty => '/engineer/oh/$id',
      'SERVICE_SCHEDULE' when id.isNotEmpty => '/engineer/maintenance/$id',
      'SCHEDULE_CHANGE_REQUEST' => '/engineer',
      _ => null,
    };
  }
  if (normalizedRole == 'CUSTOMER') {
    return switch (type) {
      'PROJECT' when id.isNotEmpty => '/customer/progress/$id',
      'VISIT_SCHEDULE' => '/customer/progress',
      'SERVICE_SCHEDULE' => '/customer/maintenance',
      _ => null,
    };
  }
  return null;
}
