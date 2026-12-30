import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/admin/admin_models.dart';
import 'package:metalift_mobile/modules/admin/notifications/controller.dart';
import 'package:metalift_mobile/modules/admin/shared/widgets.dart';
import 'package:metalift_mobile/modules/shared/notifications/notification_routing.dart';

/// Danh sách thông báo Admin chuẩn Apple Notification Center.
class AdminNotificationsScreen extends StatefulWidget {
  /// Tạo màn Thông báo.
  const AdminNotificationsScreen({
    required this.controller,
    required this.session,
    super.key,
  });

  final AdminNotificationsController controller;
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
      if (mounted) setState(() => _notifications = notifications);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted && _loading) setState(() => _loading = false);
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
          showMlToast(
            context,
            'Không thể đánh dấu đã đọc: $error',
            kind: MlStatusKind.error,
          );
        }
        return;
      }
    }
    if (!mounted) return;
    final destination = resolveNotificationTargetRoute(
      role: 'ADMIN',
      referenceType: notification.relatedEntityType,
      referenceId: notification.relatedEntityId,
    );
    if (destination != null) {
      await context.push<void>(destination);
    } else {
      showMlToast(
        context,
        'Thông báo không liên kết tới hồ sơ.',
        kind: MlStatusKind.info,
      );
    }
  }

  Future<void> _markAllVisible() async {
    final unread = _visibleNotifications.where((item) => !item.isRead).toList();
    if (unread.isEmpty) return;
    setState(() => _markingAll = true);
    var succeeded = 0;
    String? firstError;
    for (final notification in unread) {
      try {
        await widget.controller.markNotificationRead(
          notification.notificationId,
        );
        succeeded++;
        if (mounted) _replaceReadState(notification.notificationId);
      } catch (error) {
        firstError ??= error.toString();
      }
    }
    if (mounted) {
      setState(() => _markingAll = false);
      final message = firstError == null
          ? 'Đã đánh dấu $succeeded thông báo.'
          : 'Đã xử lý $succeeded/${unread.length}; lỗi đầu tiên: $firstError';
      showMlToast(
        context,
        message,
        kind: firstError == null ? MlStatusKind.success : MlStatusKind.warning,
      );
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

    return MlPageScaffold(
      title: 'Thông báo',
      subtitle: '${widget.session.displayName} • $unreadCount chưa đọc',
      onBack: () => context.pop(),
      onRefresh: _load,
      actions: [
        if (unreadCount > 0)
          MlButton(
            label: 'Đọc hết',
            variant: MlButtonVariant.glass,
            size: MlButtonSize.compact,
            isBusy: _markingAll,
            onPressed: _markAllVisible,
          ),
        MlIconChip(
          icon: Icons.refresh_rounded,
          tooltip: 'Làm mới',
          onPressed: _loading ? null : _load,
        ),
      ],
      children: [
        MlSegmentedControl<bool>(
          options: const [
            MlSegmentOption(value: false, label: 'Tất cả'),
            MlSegmentOption(value: true, label: 'Chưa đọc'),
          ],
          selected: _unreadOnly,
          onChanged: (value) => setState(() => _unreadOnly = value),
        ),
        const SizedBox(height: MlSpacing.lg),
        if (_loading && _notifications.isEmpty)
          const MlLoadingState(label: 'Đang tải thông báo…')
        else if (_error != null && _notifications.isEmpty)
          MlErrorState(message: _error!, onRetry: _load)
        else if (visible.isEmpty)
          MlEmptyState(
            title: _unreadOnly ? 'Đã đọc tất cả' : 'Chưa có thông báo',
            message: _unreadOnly
                ? 'Bạn đã xem hết các thông báo quan trọng.'
                : 'Các thông báo bàn giao, hợp đồng và yêu cầu AI sẽ xuất hiện tại đây.',
            icon: Icons.notifications_none_rounded,
          )
        else
          for (final notification in visible) ...[
            _NotificationCard(
              notification: notification,
              onTap: () => _markRead(notification),
            ),
            const SizedBox(height: MlSpacing.sm),
          ],
        if (_error != null && _notifications.isNotEmpty) ...[
          const SizedBox(height: MlSpacing.md),
          MlBanner(
            message: 'Làm mới thất bại: $_error',
            kind: MlStatusKind.error,
          ),
        ],
      ],
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.notification, required this.onTap});

  final AdminNotificationModel notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final kind = notification.kind.toLowerCase();
    final icon = kind.contains('project')
        ? Icons.apartment_outlined
        : kind.contains('ai')
        ? Icons.auto_awesome_outlined
        : kind.contains('visit') || kind.contains('schedule')
        ? Icons.event_note_outlined
        : Icons.notifications_none_rounded;
    final isUnread = !notification.isRead;

    return MlCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isUnread ? colors.accentSoft : colors.surfaceSecondary,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              size: 20,
              color: isUnread ? colors.accent : colors.secondaryLabel,
            ),
          ),
          const SizedBox(width: MlSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (isUnread) ...[
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: colors.accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Expanded(
                      child: Text(
                        _notificationKindLabel(notification.kind),
                        style: theme.typography.subheadEmphasized.copyWith(
                          color: colors.label,
                        ),
                      ),
                    ),
                    Text(
                      adminFormatDate(notification.createdAt),
                      style: theme.typography.caption2.tabular.copyWith(
                        color: colors.tertiaryLabel,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  notification.message,
                  style: theme.typography.footnote.copyWith(
                    color: isUnread ? colors.label : colors.secondaryLabel,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: colors.tertiaryLabel,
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
