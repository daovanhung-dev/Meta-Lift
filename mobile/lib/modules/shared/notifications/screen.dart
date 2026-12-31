import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/shared/notifications/controller.dart';
import 'package:metalift_mobile/modules/shared/notifications/notification_routing.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';

/// Hộp thư thông báo dùng chung cho Sale, Kỹ thuật và Khách hàng.
class RoleNotificationsScreen extends StatefulWidget {
  /// Tạo hộp thư với controller và vai trò phiên đã được xác thực.
  const RoleNotificationsScreen({
    required this.controller,
    required this.role,
    this.onBack,
    super.key,
  });

  final SharedNotificationsController controller;
  final String role;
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
  bool _unreadOnly = false;
  String? _error;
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
    if (_loading || _readingIds.isNotEmpty || _markingAll) return;
    setState(() {
      _loading = true;
      if (!quiet) _error = null;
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
      if (mounted) {
        showMlToast(context, error.toString(), kind: MlStatusKind.error);
      }
      return false;
    } finally {
      if (mounted) setState(() => _readingIds.remove(id));
    }
  }

  Future<void> _openNotification(Map<String, Object?> notification) async {
    final id = _id(notification);
    if (_isUnread(notification) && id.isNotEmpty) {
      final marked = await _markRead(id);
      if (marked && mounted) unawaited(_load(quiet: true));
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
      showMlToast(context, 'Không có thông báo chưa đọc.');
      return;
    }
    setState(() => _markingAll = true);
    var succeeded = 0;
    for (final id in unreadIds) {
      if (await _markRead(id)) succeeded++;
    }
    await _load();
    if (mounted) {
      setState(() => _markingAll = false);
      showMlToast(
        context,
        'Đã đánh dấu $succeeded/${unreadIds.length} thông báo là đã đọc.',
        kind: MlStatusKind.success,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final unreadCount = _notifications.where(_isUnread).length;
    final visible = _unreadOnly
        ? _notifications.where(_isUnread).toList(growable: false)
        : _notifications;

    return MlPageScaffold(
      title: 'Thông báo',
      subtitle: unreadCount > 0
          ? '$unreadCount thông báo chưa đọc'
          : 'Bạn đã đọc hết tất cả thông báo.',
      onBack: widget.onBack,
      onRefresh: _load,
      actions: [
        MlButton(
          label: 'Đọc hết',
          icon: Icons.done_all_rounded,
          variant: MlButtonVariant.glass,
          size: MlButtonSize.compact,
          isBusy: _markingAll,
          onPressed: unreadCount == 0 ? null : _markAllRead,
        ),
      ],
      children: [
        MlSegmentedControl<bool>(
          options: [
            MlSegmentOption(
              value: false,
              label: 'Tất cả (${_notifications.length})',
            ),
            MlSegmentOption(value: true, label: 'Chưa đọc ($unreadCount)'),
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
            title: _unreadOnly ? 'Không còn mục chưa đọc' : 'Hộp thư trống',
            message: _unreadOnly
                ? 'Tất cả thông báo của bạn đều đã được xem.'
                : 'Các nhắc lịch và cập nhật công việc sẽ hiển thị tại đây.',
            icon: Icons.notifications_none_rounded,
          )
        else
          MlInsetGroup(
            dividerIndent: 28,
            children: [
              for (final notification in visible)
                _RoleNotificationTile(
                  notification: notification,
                  isUnread: _isUnread(notification),
                  isReading: _readingIds.contains(_id(notification)),
                  onTap: () => _openNotification(notification),
                ),
            ],
          ),
      ],
    );
  }
}

class _RoleNotificationTile extends StatelessWidget {
  const _RoleNotificationTile({
    required this.notification,
    required this.isUnread,
    required this.isReading,
    required this.onTap,
  });

  final Map<String, Object?> notification;
  final bool isUnread;
  final bool isReading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final kind = WorkspaceData.humanizeValue(
      notification['kind'] ?? 'Thông báo',
    );
    final message = '${notification['message'] ?? notification['title'] ?? ''}';
    final createdAt = notification['createdAt'] == null
        ? ''
        : WorkspaceData.humanizeValue(notification['createdAt']);
    final hasLink = WorkspaceData.firstValue(notification, const [
      'referenceId',
      'relatedEntityId',
    ]).isNotEmpty;

    return MlPressable(
      onTap: onTap,
      borderRadius: MlShapes.rowRadius,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: isUnread ? colors.accent : Colors.transparent,
                  shape: BoxShape.circle,
                ),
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
                          kind,
                          style: theme.typography.subheadEmphasized.copyWith(
                            color: colors.label,
                          ),
                        ),
                      ),
                      if (createdAt.isNotEmpty)
                        Text(
                          createdAt,
                          style: theme.typography.caption2.tabular.copyWith(
                            color: colors.tertiaryLabel,
                          ),
                        ),
                    ],
                  ),
                  if (message.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      message,
                      style: theme.typography.footnote.copyWith(
                        color: isUnread ? colors.label : colors.secondaryLabel,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (isReading)
              const Padding(
                padding: EdgeInsets.only(left: 8, top: 4),
                child: SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            else if (hasLink)
              Padding(
                padding: const EdgeInsets.only(left: 6, top: 2),
                child: Icon(
                  Icons.chevron_right_rounded,
                  size: 19,
                  color: colors.tertiaryLabel,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
