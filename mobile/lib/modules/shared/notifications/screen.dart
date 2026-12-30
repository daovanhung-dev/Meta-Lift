import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/core/constants/meta_lift_design_tokens.dart';
import 'package:metalift_mobile/modules/shared/meta_lift_components.dart';
import 'package:metalift_mobile/modules/shared/notifications/controller.dart';
import 'package:metalift_mobile/modules/shared/notifications/notification_routing.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';

/// Hộp thư Sale, Kỹ thuật hoặc Khách hàng dùng API theo role hiện tại.
class RoleNotificationsScreen extends StatefulWidget {
  /// Tạo hộp thư với controller và role đã xác thực.
  const RoleNotificationsScreen({
    required this.controller,
    required this.role,
    this.onBack,
    super.key,
  });

  /// Điều phối request của ứng dụng.
  final SharedNotificationsController controller;

  /// Role trong phiên đã được backend xác nhận.
  final String role;

  /// Callback quay lại màn hình trước hoặc trang chủ role.
  final VoidCallback? onBack;

  @override
  State<RoleNotificationsScreen> createState() =>
      _RoleNotificationsScreenState();
}

class _RoleNotificationsScreenState extends State<RoleNotificationsScreen>
    with WidgetsBindingObserver {
  List<Map<String, Object?>> _notifications = const [];
  final Set<String> _readingIds = {};
  bool _loading = false;
  bool _markingAll = false;
  String? _error;
  String? _notice;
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

  /// Làm mới hộp thư ngay khi trình duyệt quay lại tab đang mở.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (kIsWeb && state == AppLifecycleState.resumed) {
      unawaited(_load(quiet: true));
    }
  }

  Future<void> _load({bool quiet = false}) async {
    if (_loading) return;
    if (_readingIds.isNotEmpty || _markingAll) return;
    setState(() {
      _loading = true;
      _error = null;
      if (!quiet) _notice = null;
    });
    try {
      final state = await widget.controller.loadNotifications(widget.role);
      if (mounted) {
        setState(() {
          _notifications = state.notifications;
          _error = state.error;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted && _loading) setState(() => _loading = false);
    }
  }

  String _id(Map<String, Object?> notification) =>
      '${notification['notificationId'] ?? notification['id'] ?? ''}';

  bool _isUnread(Map<String, Object?> notification) =>
      notification['readAt'] == null || notification['readAt'] == '';

  Future<bool> _markRead(String id) async {
    if (id.isEmpty || _readingIds.contains(id)) return false;
    setState(() => _readingIds.add(id));
    try {
      await widget.controller.markRead(widget.role, id);
      return true;
    } catch (error) {
      if (mounted) setState(() => _notice = error.toString());
      return false;
    } finally {
      if (mounted) setState(() => _readingIds.remove(id));
    }
  }

  Future<void> _openNotification(Map<String, Object?> notification) async {
    final id = _id(notification);
    if (_isUnread(notification) && id.isNotEmpty) {
      final marked = await _markRead(id);
      if (marked && mounted) {
        unawaited(_load(quiet: true));
      }
    }
    if (!mounted) return;
    final target = resolveNotificationTargetRoute(
      role: widget.role,
      referenceType: WorkspaceData.firstValue(notification, const [
        'referenceType',
        'relatedEntityType',
      ]),
      referenceId: WorkspaceData.firstValue(notification, const [
        'referenceId',
        'relatedEntityId',
      ]),
    );
    if (target != null) {
      await context.push<void>(target);
    }
  }

  Future<void> _markAllRead() async {
    if (_markingAll) return;
    final unreadIds = _notifications
        .where(_isUnread)
        .map(_id)
        .where((id) => id.isNotEmpty)
        .toList(growable: false);
    if (unreadIds.isEmpty) {
      setState(() => _notice = 'Không có thông báo chưa đọc.');
      return;
    }
    setState(() {
      _markingAll = true;
      _notice = null;
    });
    var succeeded = 0;
    for (final id in unreadIds) {
      if (await _markRead(id)) succeeded++;
    }
    await _load();
    if (mounted) {
      setState(() {
        _notice = succeeded == unreadIds.length
            ? 'Đã đánh dấu $succeeded thông báo là đã đọc.'
            : 'Đã lưu $succeeded/${unreadIds.length}; một số mục lỗi và có thể thử lại.';
        _markingAll = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final unreadCount = _notifications.where(_isUnread).length;
    return MetaLiftPage(
      title: 'Thông báo',
      subtitle: '$unreadCount mục chưa đọc',
      onBack: widget.onBack,
      trailing: IconButton(
        onPressed: _loading || _markingAll ? null : _load,
        tooltip: 'Làm mới',
        icon: const Icon(Icons.refresh_rounded),
      ),
      children: [
        MetaLiftPrimaryButton(
          label: 'Đánh dấu tất cả đã đọc',
          icon: Icons.done_all_rounded,
          isBusy: _markingAll,
          onPressed: _markAllRead,
        ),
        if (_notice != null) ...[
          const SizedBox(height: 10),
          MetaLiftNotice(title: 'Trạng thái', message: _notice!),
        ],
        const SizedBox(height: 14),
        if (_loading && _notifications.isEmpty)
          const MetaLiftLoadingState(label: 'Đang tải thông báo…')
        else if (_error != null && _notifications.isEmpty)
          MetaLiftEmptyState(
            title: 'Không tải được thông báo',
            message: _error!,
            icon: Icons.cloud_off_outlined,
          )
        else if (_notifications.isEmpty)
          const MetaLiftEmptyState(
            title: 'Hộp thư trống',
            message: 'Chưa có thông báo nào được gửi cho tài khoản này.',
            icon: Icons.notifications_none_rounded,
          )
        else
          for (final notification in _notifications) ...[
            _NotificationCard(
              notification: notification,
              isReading: _readingIds.contains(_id(notification)),
              onTap: () => _openNotification(notification),
              onMarkRead: _isUnread(notification)
                  ? () async {
                      final success = await _markRead(_id(notification));
                      if (success && mounted) await _load();
                    }
                  : null,
            ),
            const SizedBox(height: 10),
          ],
        if (_error != null && _notifications.isNotEmpty) ...[
          const SizedBox(height: 8),
          MetaLiftNotice(title: 'Không thể làm mới', message: _error!),
        ],
      ],
    );
  }
}

/// Thẻ thông báo hiển thị nội dung API và trạng thái đọc.
class _NotificationCard extends StatelessWidget {
  /// Tạo một hàng thông báo.
  const _NotificationCard({
    required this.notification,
    required this.isReading,
    required this.onTap,
    required this.onMarkRead,
  });

  final Map<String, Object?> notification;
  final bool isReading;
  final VoidCallback onTap;
  final VoidCallback? onMarkRead;

  @override
  Widget build(BuildContext context) {
    final kind = WorkspaceData.humanizeValue(
      notification['kind'] ?? 'Thông báo',
    );
    final message = '${notification['message'] ?? notification['title'] ?? ''}';
    final createdAt = notification['createdAt'] == null
        ? ''
        : WorkspaceData.humanizeValue(notification['createdAt']);
    final isUnread =
        notification['readAt'] == null || notification['readAt'] == '';
    final hasLink = WorkspaceData.firstValue(notification, const [
      'referenceId',
      'relatedEntityId',
    ]).isNotEmpty;
    return MetaLiftCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  kind,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              MetaLiftStatusBadge(
                label: isUnread ? 'Chưa đọc' : 'Đã đọc',
                kind: isUnread
                    ? MetaLiftStatusKind.warning
                    : MetaLiftStatusKind.neutral,
              ),
              if (hasLink) ...[
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: MetaLiftDesignTokens.secondaryText,
                ),
              ],
            ],
          ),
          if (message.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(message, style: const TextStyle(height: 1.4)),
          ],
          if (createdAt.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              createdAt,
              style: const TextStyle(
                color: MetaLiftDesignTokens.secondaryText,
                fontSize: 12,
              ),
            ),
          ],
          if (onMarkRead != null) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: isReading ? null : onMarkRead,
                icon: isReading
                    ? const SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.done_rounded, size: 18),
                label: const Text('Đánh dấu đã đọc'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
