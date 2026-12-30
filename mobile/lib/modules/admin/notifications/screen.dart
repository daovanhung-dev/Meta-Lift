import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/modules/admin/admin_models.dart';
import 'package:metalift_mobile/modules/admin/notifications/controller.dart';
import 'package:metalift_mobile/modules/admin/shared/widgets.dart';

/// Danh sách thông báo Admin và đánh dấu đã đọc qua API.
class AdminNotificationsScreen extends StatefulWidget {
  /// Tạo màn Thông báo.
  const AdminNotificationsScreen({
    required this.controller,
    required this.session,
    super.key,
  });

  /// Controller API Admin.
  final AdminNotificationsController controller;

  /// Phiên Admin.
  final AdminSessionModel session;

  @override
  State<AdminNotificationsScreen> createState() =>
      _AdminNotificationsScreenState();
}

class _AdminNotificationsScreenState extends State<AdminNotificationsScreen>
    with WidgetsBindingObserver {
  List<AdminNotificationModel> _notifications = const [];
  String? _error;
  bool _loading = false;
  bool _markingAll = false;
  bool _unreadOnly = false;
  Timer? _webRefreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_load());
    if (kIsWeb) {
      _webRefreshTimer = Timer.periodic(const Duration(seconds: 3), (_) {
        if (WidgetsBinding.instance.lifecycleState ==
            AppLifecycleState.resumed) {
          unawaited(_load(quiet: true));
        }
      });
    }
  }

  @override
  void dispose() {
    _webRefreshTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Tải lại danh sách sau khi người dùng quay lại tab trình duyệt.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (kIsWeb && state == AppLifecycleState.resumed) {
      unawaited(_load(quiet: true));
    }
  }

  Future<void> _load({bool quiet = false}) async {
    if (_loading || _markingAll) return;
    setState(() {
      _loading = true;
      if (!quiet) _error = null;
    });
    try {
      final notifications = await widget.controller.loadNotifications();
      if (mounted) {
        setState(() => _notifications = notifications);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = error.toString());
      }
    } finally {
      if (mounted && _loading) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _markRead(AdminNotificationModel notification) async {
    if (!notification.isRead) {
      try {
        await widget.controller.markNotificationRead(
          notification.notificationId,
        );
        if (mounted) _replaceReadState(notification.notificationId);
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Không thể đánh dấu đã đọc: $error')),
          );
        }
        return;
      }
    }
    if (!mounted) return;
    final id = notification.relatedEntityId;
    final type = notification.relatedEntityType?.toUpperCase();
    final destination = switch (type) {
      'PROJECT' => id == null ? null : '/admin/projects/$id',
      'LEAD' => id == null ? null : '/admin/leads',
      'AI_INSTRUCTION_REQUEST' =>
        id == null ? null : '/admin/ai?requestId=${Uri.encodeComponent(id)}',
      _ => null,
    };
    if (destination != null) {
      await context.push<void>(destination);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Thông báo không liên kết tới hồ sơ.')),
      );
    }
  }

  Future<void> _markAllVisible() async {
    final unread = _visibleNotifications.where((item) => !item.isRead).toList();
    if (unread.isEmpty) {
      return;
    }
    setState(() => _markingAll = true);
    var succeeded = 0;
    String? firstError;
    for (final notification in unread) {
      try {
        await widget.controller.markNotificationRead(
          notification.notificationId,
        );
        succeeded++;
        if (mounted) {
          _replaceReadState(notification.notificationId);
        }
      } catch (error) {
        firstError ??= error.toString();
      }
    }
    if (mounted) {
      setState(() => _markingAll = false);
      final message = firstError == null
          ? 'Đã đánh dấu $succeeded thông báo.'
          : 'Đã xử lý $succeeded/${unread.length}; lỗi đầu tiên: $firstError';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  List<AdminNotificationModel> get _visibleNotifications => _unreadOnly
      ? _notifications.where((item) => !item.isRead).toList()
      : _notifications;

  void _replaceReadState(String notificationId) {
    setState(() {
      _notifications = [
        for (final item in _notifications)
          if (item.notificationId == notificationId)
            AdminNotificationModel(
              notificationId: item.notificationId,
              kind: item.kind,
              message: item.message,
              createdAt: item.createdAt,
              isRead: true,
              relatedEntityType: item.relatedEntityType,
              relatedEntityId: item.relatedEntityId,
            )
          else
            item,
      ];
    });
  }

  @override
  Widget build(BuildContext context) {
    final unreadCount = _notifications.where((item) => !item.isRead).length;
    final visible = _visibleNotifications;
    return AdminPageContainer(
      children: [
        AdminDetailHeader(onBack: () => context.pop()),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const Expanded(
              child: Text(
                'Thông báo',
                style: TextStyle(
                  color: AdminDesignColors.text,
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            TextButton(
              onPressed: _markingAll || unreadCount == 0
                  ? null
                  : _markAllVisible,
              child: _markingAll
                  ? const SizedBox.square(
                      dimension: 17,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Đọc hết'),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          '${widget.session.displayName} • $unreadCount chưa đọc',
          style: const TextStyle(
            color: AdminDesignColors.secondaryText,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 13),
        _NotificationFilter(
          unreadOnly: _unreadOnly,
          onChanged: (value) => setState(() => _unreadOnly = value),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: [
            const ChoiceChip(
              label: Text('Admin'),
              selected: true,
              onSelected: null,
              avatar: Icon(Icons.shield_outlined, size: 15),
            ),
            for (final role in const ['Sale', 'Kỹ thuật', 'Khách hàng'])
              ChoiceChip(
                label: Text(role),
                selected: false,
                onSelected: null,
                avatar: const Icon(Icons.lock_outline_rounded, size: 14),
              ),
          ],
        ),
        const Padding(
          padding: EdgeInsets.only(top: 5, left: 3),
          child: Text(
            'Mỗi vai trò chỉ xem thông báo của tài khoản đó. Đăng nhập bằng vai trò tương ứng để mở hộp thư.',
            style: TextStyle(
              color: AdminDesignColors.secondaryText,
              fontSize: 11,
              height: 1.35,
            ),
          ),
        ),
        if (_loading && _notifications.isEmpty)
          const AdminStateMessage(
            message: 'Đang tải thông báo…',
            isLoading: true,
          )
        else if (_error != null && _notifications.isEmpty)
          AdminStateMessage(message: _error!, onRetry: _load)
        else if (visible.isEmpty)
          const AdminStateMessage(message: 'Không có thông báo trong mục này.')
        else ...[
          const SizedBox(height: 12),
          for (final notification in visible) ...[
            _NotificationCard(
              notification: notification,
              onTap: () => _markRead(notification),
            ),
            const SizedBox(height: 9),
          ],
        ],
        if (_error != null && _notifications.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            'Làm mới thất bại: $_error',
            style: const TextStyle(
              color: AdminDesignColors.danger,
              fontSize: 12,
            ),
          ),
        ],
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: _load,
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Làm mới'),
          ),
        ),
      ],
    );
  }
}

class _NotificationFilter extends StatelessWidget {
  const _NotificationFilter({
    required this.unreadOnly,
    required this.onChanged,
  });

  final bool unreadOnly;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    children: [
      ChoiceChip(
        label: const Text('Tất cả'),
        selected: !unreadOnly,
        onSelected: (_) => onChanged(false),
      ),
      ChoiceChip(
        label: const Text('Chưa đọc'),
        selected: unreadOnly,
        onSelected: (_) => onChanged(true),
      ),
    ],
  );
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.notification, required this.onTap});

  final AdminNotificationModel notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final kind = notification.kind.toLowerCase();
    final icon = kind.contains('project')
        ? Icons.apartment_outlined
        : kind.contains('ai')
        ? Icons.smart_toy_outlined
        : kind.contains('visit') || kind.contains('schedule')
        ? Icons.event_note_outlined
        : Icons.notifications_none;
    return AdminCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 19,
            backgroundColor: notification.isRead
                ? const Color(0xFFEFEFF2)
                : const Color(0xFFFFF3D7),
            child: Icon(
              icon,
              size: 19,
              color: notification.isRead
                  ? AdminDesignColors.secondaryText
                  : const Color(0xFF9A6800),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _notificationKindLabel(notification.kind),
                        style: const TextStyle(
                          color: AdminDesignColors.text,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (!notification.isRead)
                      const AdminStatusBadge(
                        label: 'Mới',
                        kind: AdminStatusKind.warning,
                      ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  notification.message,
                  style: const TextStyle(
                    color: AdminDesignColors.secondaryText,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  adminFormatDate(notification.createdAt),
                  style: const TextStyle(
                    color: AdminDesignColors.secondaryText,
                    fontSize: 10,
                  ),
                ),
                if (notification.relatedEntityType != null &&
                    notification.relatedEntityId != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    '${notification.relatedEntityType} · ${_shortId(notification.relatedEntityId!)}',
                    style: const TextStyle(
                      color: AdminDesignColors.secondaryText,
                      fontSize: 10,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _notificationKindLabel(String kind) => switch (kind.toUpperCase()) {
  'AI_INSTRUCTION_REQUEST' => 'Yêu cầu AI',
  'PROJECT_HANDOVER' => 'Bàn giao dự án',
  'PROJECT_OVERDUE' => 'Dự án quá hạn',
  'VISIT_OVERDUE' => 'Lịch khảo sát quá hạn',
  _ => kind.isEmpty ? 'Thông báo' : kind,
};

String _shortId(String value) =>
    value.length <= 8 ? value : value.substring(0, 8);
