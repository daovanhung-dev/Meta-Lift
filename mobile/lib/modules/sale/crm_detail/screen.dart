import 'dart:async';

import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/sale/crm_detail/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';

/// Trung tâm hồ sơ CRM khách hàng cho Sale theo phong cách Apple Contacts + Linear.
class SaleCrmDetailScreen extends StatefulWidget {
  /// Tạo màn CRM cho một [leadId] cùng các lối mở liên lạc, AI và hợp đồng.
  const SaleCrmDetailScreen({
    required this.controller,
    required this.leadId,
    required this.onCall,
    required this.onChat,
    required this.onAnalysis,
    required this.onConversations,
    required this.onCareEvaluations,
    required this.onCreateContractRequest,
    super.key,
  });

  final SaleCrmDetailController controller;
  final String leadId;
  final VoidCallback onCall;
  final VoidCallback onChat;
  final VoidCallback onAnalysis;
  final VoidCallback onConversations;
  final VoidCallback onCareEvaluations;
  final VoidCallback onCreateContractRequest;

  @override
  State<SaleCrmDetailScreen> createState() => _SaleCrmDetailScreenState();
}

enum _CrmSectionTab { overview, followUps }

class _SaleCrmDetailScreenState extends State<SaleCrmDetailScreen> {
  Map<String, Object?> _lead = const {};
  List<Map<String, Object?>> _followUps = const [];
  String _careStatus = 'NEW';
  _CrmSectionTab _tab = _CrmSectionTab.overview;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        widget.controller.read(
          'sale.lead.detail',
          pathParameters: {'leadId': widget.leadId},
        ),
        widget.controller
            .read(
              'sale.lead.follow_ups',
              pathParameters: {'leadId': widget.leadId},
              queryParameters: const {'page': 1, 'pageSize': 50},
            )
            .catchError((_) => const <Object>[]),
      ]);
      if (!mounted) return;
      final leadData = WorkspaceData.asMap(results[0]);
      final status = WorkspaceData.firstValue(leadData, const ['careStatus']);
      setState(() {
        _lead = leadData;
        if (status.isNotEmpty) _careStatus = status;
        _followUps = widget.controller.rows(results[1]);
      });
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _updateCareStatus(String nextStatus) async {
    if (_busy || nextStatus == _careStatus) return;
    setState(() => _busy = true);
    try {
      await widget.controller.submit(
        'sale.lead.update',
        pathParameters: {'leadId': widget.leadId},
        data: {'careStatus': nextStatus},
      );
      if (!mounted) return;
      setState(() => _careStatus = nextStatus);
      showMlToast(
        context,
        'Đã cập nhật trạng thái khách hàng.',
        kind: MlStatusKind.success,
      );
    } catch (error) {
      if (mounted) {
        showMlToast(context, error.toString(), kind: MlStatusKind.error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openCallNoteSheet() async {
    final noteController = TextEditingController();
    final content = await showMlGlassSheet<String>(
      context: context,
      title: 'Ghi chú cuộc gọi',
      subtitle: 'Lưu bằng chứng chăm sóc lên hệ thống',
      builder: (sheetContext) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MlCard(
            padding: const EdgeInsets.all(MlSpacing.lg),
            child: MlTextField(
              controller: noteController,
              label: 'Nội dung đã trao đổi',
              hint: 'Ghi lại nhu cầu, phản hồi và bước tiếp theo…',
              maxLines: 5,
              minLines: 3,
            ),
          ),
          const SizedBox(height: MlSpacing.md),
          MlButton(
            label: 'Lưu ghi chú cuộc gọi',
            icon: Icons.check_rounded,
            expand: true,
            onPressed: () {
              final text = noteController.text.trim();
              if (text.isEmpty) {
                showMlToast(
                  sheetContext,
                  'Vui lòng nhập nội dung cuộc gọi.',
                  kind: MlStatusKind.warning,
                );
                return;
              }
              Navigator.of(sheetContext).pop(text);
            },
          ),
        ],
      ),
    );
    noteController.dispose();
    if (content == null || !mounted) return;

    setState(() => _busy = true);
    try {
      await widget.controller.submit(
        'sale.conversation.create',
        pathParameters: {'leadId': widget.leadId},
        data: {
          'kind': 'CALL',
          'channel': 'PHONE',
          'audioRef': null,
          'consentCaptured': false,
          'consentedAt': null,
          'contentText': content,
          'occurredAt': DateTime.now().toUtc().toIso8601String(),
        },
      );
      if (!mounted) return;
      showMlToast(
        context,
        'Ghi chú cuộc gọi đã được lưu.',
        kind: MlStatusKind.success,
      );
      await _load();
    } catch (error) {
      if (mounted) {
        showMlToast(context, error.toString(), kind: MlStatusKind.error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _createFollowUp() async {
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5),
    );
    if (pickedDate == null || !mounted) return;
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(now.add(const Duration(minutes: 15))),
    );
    if (pickedTime == null || !mounted) return;

    final purposeController = TextEditingController(
      text: 'Gọi điện chăm sóc lại và tư vấn chốt hợp đồng',
    );
    final purpose = await showMlGlassSheet<String>(
      context: context,
      title: 'Đặt lịch chăm sóc lại',
      subtitle:
          '${pickedDate.day.toString().padLeft(2, '0')}/${pickedDate.month.toString().padLeft(2, '0')}/${pickedDate.year} • '
          '${pickedTime.hour.toString().padLeft(2, '0')}:${pickedTime.minute.toString().padLeft(2, '0')}',
      builder: (sheetContext) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MlCard(
            padding: const EdgeInsets.all(MlSpacing.lg),
            child: MlTextField(
              controller: purposeController,
              label: 'Nội dung / mục đích hẹn',
              maxLines: 3,
              minLines: 2,
            ),
          ),
          const SizedBox(height: MlSpacing.md),
          MlButton(
            label: 'Lưu lịch hẹn',
            icon: Icons.alarm_add_rounded,
            expand: true,
            onPressed: () {
              final text = purposeController.text.trim();
              if (text.isEmpty) return;
              Navigator.of(sheetContext).pop(text);
            },
          ),
        ],
      ),
    );
    purposeController.dispose();
    if (purpose == null || purpose.isEmpty || !mounted) return;

    final localDateTime = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );
    setState(() => _busy = true);
    try {
      await widget.controller.submit(
        'sale.lead.follow_up.create',
        pathParameters: {'leadId': widget.leadId},
        data: {
          'scheduledAt': localDateTime.toUtc().toIso8601String(),
          'purpose': purpose,
        },
      );
      if (!mounted) return;
      showMlToast(
        context,
        'Đã tạo lịch chăm sóc lại.',
        kind: MlStatusKind.success,
      );
      await _load();
    } catch (error) {
      if (mounted) {
        showMlToast(context, error.toString(), kind: MlStatusKind.error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _updateFollowUpStatus(String followUpId, String status) async {
    setState(() => _busy = true);
    try {
      await widget.controller.submit(
        'sale.follow_up.update',
        pathParameters: {'followUpId': followUpId},
        data: {'status': status},
      );
      if (!mounted) return;
      showMlToast(
        context,
        status == 'COMPLETED'
            ? 'Đã đánh dấu hoàn thành lịch chăm sóc.'
            : 'Đã hủy lịch chăm sóc.',
        kind: MlStatusKind.success,
      );
      await _load();
    } catch (error) {
      if (mounted) {
        showMlToast(context, error.toString(), kind: MlStatusKind.error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final name = WorkspaceData.firstValue(_lead, const [
      'fullName',
      'displayName',
      'name',
    ]);
    final phone = WorkspaceData.firstValue(_lead, const ['phone']);
    final address = WorkspaceData.firstValue(_lead, const ['address']);
    final objective = WorkspaceData.firstValue(_lead, const ['objective']);
    final potential = WorkspaceData.firstValue(_lead, const [
      'latestPotential',
      'potential',
      'initialPotential',
    ]);
    final age = WorkspaceData.firstValue(_lead, const ['age']);
    final isSigned = _careStatus == 'SIGNED';

    return MlPageScaffold(
      title: name.isEmpty ? 'Hồ sơ CRM' : name,
      subtitle: phone.isNotEmpty ? phone : 'Chi tiết chăm sóc khách hàng',
      compactTitle: true,
      onRefresh: _load,
      actions: [
        MlButton(
          label: 'Ghi chú gọi',
          icon: Icons.note_add_outlined,
          variant: MlButtonVariant.glassPrimary,
          size: MlButtonSize.compact,
          isBusy: _busy,
          onPressed: _openCallNoteSheet,
        ),
      ],
      children: [
        if (_loading && _lead.isEmpty)
          const MlLoadingState(label: 'Đang tải hồ sơ khách hàng…')
        else if (_error != null && _lead.isEmpty)
          MlErrorState(message: _error!, onRetry: _load)
        else ...[
          MlCard(
            padding: const EdgeInsets.all(MlSpacing.lg),
            child: Column(
              children: [
                Row(
                  children: [
                    MlAvatar(
                      initials: MlAvatar.initialsFrom(
                        name.isEmpty ? 'KH' : name,
                      ),
                      size: 54,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name.isEmpty ? 'Khách hàng' : name,
                            style: theme.typography.title3Emphasized.copyWith(
                              color: colors.label,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              if (potential.isNotEmpty)
                                MlStatusBadge(
                                  label: WorkspaceData.humanizeValue(potential),
                                  kind: mlStatusKindFrom(potential),
                                ),
                              MlStatusBadge(
                                label: _careStatusLabel(_careStatus),
                                kind:
                                    _careStatus == 'SIGNED' ||
                                        _careStatus == 'AGREED_TO_SIGN'
                                    ? MlStatusKind.success
                                    : _careStatus == 'NOT_INTERESTED'
                                    ? MlStatusKind.error
                                    : MlStatusKind.info,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: MlSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: _ContactQuickAction(
                        icon: Icons.call_rounded,
                        label: 'Gọi điện',
                        color: colors.systemGreen,
                        onTap: widget.onCall,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ContactQuickAction(
                        icon: Icons.chat_bubble_rounded,
                        label: 'Tin nhắn',
                        color: colors.accent,
                        onTap: widget.onChat,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ContactQuickAction(
                        icon: Icons.auto_awesome_rounded,
                        label: 'AI',
                        color: colors.gold,
                        onTap: widget.onAnalysis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ContactQuickAction(
                        icon: Icons.description_rounded,
                        label: 'Hợp đồng',
                        color: colors.systemIndigo,
                        onTap: widget.onCreateContractRequest,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: MlSpacing.lg),
          MlSegmentedControl<_CrmSectionTab>(
            options: [
              const MlSegmentOption(
                value: _CrmSectionTab.overview,
                label: 'Hồ sơ & Chăm sóc',
              ),
              MlSegmentOption(
                value: _CrmSectionTab.followUps,
                label: 'Lịch hẹn (${_followUps.length})',
              ),
            ],
            selected: _tab,
            onChanged: (next) => setState(() => _tab = next),
          ),
          const SizedBox(height: MlSpacing.lg),
          if (_tab == _CrmSectionTab.overview) ...[
            const MlSectionHeader('Trạng thái chăm sóc'),
            if (isSigned)
              const MlBanner(
                title: 'Đã ký hợp đồng',
                message: 'Khách hàng này đã hoàn tất ký hợp đồng và chuyển sang giai đoạn bàn giao.',
                kind: MlStatusKind.success,
              )
            else
              MlFilterBar<String>(
                options: const [
                  MlSegmentOption(value: 'NEW', label: 'Mới tiếp nhận'),
                  MlSegmentOption(value: 'CARING', label: 'Đang chăm sóc'),
                  MlSegmentOption(value: 'AGREED_TO_SIGN', label: 'Đồng ý ký'),
                  MlSegmentOption(
                    value: 'NOT_INTERESTED',
                    label: 'Không có nhu cầu',
                  ),
                ],
                selected:
                    const [
                      'NEW',
                      'CARING',
                      'AGREED_TO_SIGN',
                      'NOT_INTERESTED',
                    ].contains(_careStatus)
                    ? _careStatus
                    : 'NEW',
                onChanged: _updateCareStatus,
              ),
            const SizedBox(height: MlSpacing.xl),
            const MlSectionHeader('Thông tin khách hàng'),
            MlInsetGroup(
              dividerIndent: 16,
              children: [
                if (phone.isNotEmpty)
                  MlKeyValueRow(
                    label: 'Số điện thoại',
                    value: phone,
                    tabular: true,
                  ),
                if (age.isNotEmpty)
                  MlKeyValueRow(label: 'Tuổi', value: age, tabular: true),
                if (address.isNotEmpty)
                  MlKeyValueRow(label: 'Địa chỉ công trình', value: address),
                if (objective.isNotEmpty)
                  MlKeyValueRow(label: 'Nhu cầu & mục tiêu', value: objective),
              ],
            ),
            const SizedBox(height: MlSpacing.xl),
            const MlSectionHeader('Hồ sơ liên quan'),
            MlInsetGroup(
              children: [
                MlListRow(
                  title: 'Lịch sử chăm sóc',
                  subtitle: 'Xem toàn bộ ghi chú cuộc gọi và tin nhắn',
                  icon: Icons.history_rounded,
                  iconColor: colors.accent,
                  iconBackground: colors.accentSoft,
                  onTap: widget.onConversations,
                ),
                MlListRow(
                  title: 'Đánh giá chăm sóc AI',
                  subtitle: 'Điểm chất lượng chăm sóc và bằng chứng nguồn',
                  icon: Icons.fact_check_rounded,
                  iconColor: colors.gold,
                  iconBackground: colors.goldSoft,
                  onTap: widget.onCareEvaluations,
                ),
                MlListRow(
                  title: 'Tạo yêu cầu hợp đồng',
                  subtitle: 'Gửi hồ sơ chủ hợp đồng lên Admin phê duyệt',
                  icon: Icons.description_rounded,
                  iconColor: colors.systemIndigo,
                  iconBackground: colors.systemIndigo.withValues(alpha: 0.14),
                  onTap: widget.onCreateContractRequest,
                ),
              ],
            ),
          ] else ...[
            MlSectionHeader(
              'Lịch chăm sóc lại',
              trailing: MlButton(
                label: 'Đặt lịch',
                icon: Icons.alarm_add_rounded,
                size: MlButtonSize.compact,
                isBusy: _busy,
                onPressed: _createFollowUp,
              ),
            ),
            if (_followUps.isEmpty)
              MlEmptyState(
                title: 'Chưa có lịch hẹn nào',
                message: 'Đặt lịch nhắc để theo sát khách hàng đúng thời điểm chốt hợp đồng.',
                icon: Icons.alarm_add_outlined,
                actionLabel: 'Đặt lịch ngay',
                onAction: _createFollowUp,
              )
            else
              MlInsetGroup(
                dividerIndent: 16,
                children: [
                  for (final item in _followUps)
                    MlListRow(
                      title: WorkspaceData.firstValue(item, const ['purpose']),
                      subtitle:
                          '${WorkspaceData.humanizeValue(item['scheduledAt'])} • '
                          '${_followUpStatusLabel(item)}',
                      trailing: item['status'] == 'SCHEDULED'
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                MlIconChip(
                                  icon: Icons.check_rounded,
                                  tooltip: 'Hoàn thành',
                                  useGlass: false,
                                  iconColor: colors.success,
                                  onPressed: _busy
                                      ? null
                                      : () => _updateFollowUpStatus(
                                          WorkspaceData.idFrom(
                                            item,
                                            'followUpId',
                                          ),
                                          'COMPLETED',
                                        ),
                                ),
                                const SizedBox(width: 4),
                                MlIconChip(
                                  icon: Icons.close_rounded,
                                  tooltip: 'Hủy lịch',
                                  useGlass: false,
                                  iconColor: colors.error,
                                  onPressed: _busy
                                      ? null
                                      : () => _updateFollowUpStatus(
                                          WorkspaceData.idFrom(
                                            item,
                                            'followUpId',
                                          ),
                                          'CANCELLED',
                                        ),
                                ),
                              ],
                            )
                          : MlStatusBadge(
                              label: _followUpStatusLabel(item),
                              kind: item['status'] == 'COMPLETED'
                                  ? MlStatusKind.success
                                  : MlStatusKind.neutral,
                            ),
                      showChevron: false,
                    ),
                ],
              ),
          ],
        ],
      ],
    );
  }
}

class _ContactQuickAction extends StatelessWidget {
  const _ContactQuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    return MlPressable(
      onTap: onTap,
      borderRadius: MlShapes.rowRadius,
      haptic: true,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: MlShapes.rowRadius,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(height: 5),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.typography.caption2Emphasized.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}

String _careStatusLabel(String status) => switch (status.toUpperCase()) {
  'NEW' => 'Mới tiếp nhận',
  'CARING' => 'Đang chăm sóc',
  'AGREED_TO_SIGN' => 'Đồng ý ký',
  'SIGNED' => 'Đã ký hợp đồng',
  'NOT_INTERESTED' => 'Không có nhu cầu',
  _ => WorkspaceData.humanizeValue(status),
};

String _followUpStatusLabel(Map<String, Object?> item) {
  final status = (item['status'] ?? '').toString().toUpperCase();
  if (status == 'SCHEDULED' && item['isOverdue'] == true) {
    return 'Quá hạn';
  }
  return switch (status) {
    'SCHEDULED' => 'Sắp tới',
    'COMPLETED' => 'Đã hoàn thành',
    'CANCELLED' => 'Đã hủy',
    _ => status,
  };
}

/// Lịch sử chăm sóc theo Lead — hiển thị gọn theo dòng hội thoại có thể mở chi tiết.
class SaleLeadConversationsScreen extends StatefulWidget {
  /// Tạo danh sách hội thoại của một khách hàng.
  const SaleLeadConversationsScreen({
    required this.controller,
    required this.leadId,
    required this.onOpenConversation,
    super.key,
  });

  final SaleCrmDetailController controller;
  final String leadId;
  final ValueChanged<String> onOpenConversation;

  @override
  State<SaleLeadConversationsScreen> createState() =>
      _SaleLeadConversationsScreenState();
}

class _SaleLeadConversationsScreenState
    extends State<SaleLeadConversationsScreen> {
  List<Map<String, Object?>> _rows = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await widget.controller.loadFeature(
        'sale.lead.conversations',
        pathParameters: {'leadId': widget.leadId},
        queryParameters: const {'page': 1, 'pageSize': 100},
      );
      if (!mounted) return;
      setState(() {
        _rows = result.records;
        _error = result.error;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.ml.colors;
    return MlPageScaffold(
      title: 'Lịch sử chăm sóc',
      subtitle: 'Các cuộc gọi và trao đổi đã ghi nhận.',
      onRefresh: _load,
      children: [
        if (_loading)
          const MlLoadingState(label: 'Đang tải lịch sử chăm sóc…')
        else if (_error != null)
          MlErrorState(message: _error!, onRetry: _load)
        else if (_rows.isEmpty)
          const MlEmptyState(
            title: 'Chưa có lịch sử trao đổi',
            message: 'Ghi chú sau cuộc gọi hoặc nhắn tin để lưu lại tại đây.',
            icon: Icons.history_rounded,
          )
        else
          MlInsetGroup(
            children: [
              for (final row in _rows)
                MlListRow(
                  title:
                      WorkspaceData.firstValue(row, const [
                        'contentPreview',
                        'contentText',
                        'kind',
                      ]).isEmpty
                      ? 'Trao đổi chăm sóc'
                      : WorkspaceData.humanizeValue(
                          WorkspaceData.firstValue(row, const [
                            'contentPreview',
                            'contentText',
                            'kind',
                          ]),
                        ),
                  subtitle: WorkspaceData.humanizeValue(
                    WorkspaceData.firstValue(row, const [
                      'occurredAt',
                      'createdAt',
                    ]),
                  ),
                  icon: WorkspaceData.firstValue(row, const ['kind']) == 'CALL'
                      ? Icons.call_rounded
                      : Icons.chat_bubble_rounded,
                  iconColor: colors.accent,
                  iconBackground: colors.accentSoft,
                  onTap: () {
                    final id = WorkspaceData.idFrom(row, 'conversationId');
                    if (id.isNotEmpty) widget.onOpenConversation(id);
                  },
                ),
            ],
          ),
      ],
    );
  }
}

/// Chi tiết bằng chứng hội thoại đã lưu.
class SaleConversationDetailScreen extends StatefulWidget {
  /// Tạo màn đọc chi tiết một hội thoại.
  const SaleConversationDetailScreen({
    required this.controller,
    required this.conversationId,
    super.key,
  });

  final SaleCrmDetailController controller;
  final String conversationId;

  @override
  State<SaleConversationDetailScreen> createState() =>
      _SaleConversationDetailScreenState();
}

class _SaleConversationDetailScreenState
    extends State<SaleConversationDetailScreen> {
  Map<String, Object?> _detail = const {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await widget.controller.loadFeature(
        'sale.conversation.detail',
        pathParameters: {'conversationId': widget.conversationId},
      );
      if (!mounted) return;
      setState(() {
        _detail = WorkspaceData.asMap(result.data);
        _error = result.error;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fields = WorkspaceData.visibleScalarFields(_detail);
    return MlPageScaffold(
      title: 'Chi tiết hội thoại',
      onRefresh: _load,
      children: [
        if (_loading)
          const MlLoadingState(label: 'Đang tải chi tiết hội thoại…')
        else if (_error != null)
          MlErrorState(message: _error!, onRetry: _load)
        else if (fields.isEmpty)
          const MlEmptyState(
            title: 'Không có nội dung',
            message: 'Hội thoại này chưa có thông tin bổ sung.',
          )
        else
          MlInsetGroup(
            dividerIndent: 16,
            children: [
              for (final entry in fields.entries)
                MlKeyValueRow(
                  label: WorkspaceData.labelFor(entry.key),
                  value: WorkspaceData.humanizeValue(entry.value),
                ),
            ],
          ),
      ],
    );
  }
}

/// Danh sách đánh giá chăm sóc AI theo khách hàng.
class SaleLeadCareEvaluationsScreen extends StatefulWidget {
  /// Tạo màn điểm đánh giá chăm sóc do AI phân tích.
  const SaleLeadCareEvaluationsScreen({
    required this.controller,
    required this.leadId,
    super.key,
  });

  final SaleCrmDetailController controller;
  final String leadId;

  @override
  State<SaleLeadCareEvaluationsScreen> createState() =>
      _SaleLeadCareEvaluationsScreenState();
}

class _SaleLeadCareEvaluationsScreenState
    extends State<SaleLeadCareEvaluationsScreen> {
  List<Map<String, Object?>> _rows = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await widget.controller.loadFeature(
        'sale.lead.care',
        pathParameters: {'leadId': widget.leadId},
        queryParameters: const {'page': 1, 'pageSize': 100},
      );
      if (!mounted) return;
      setState(() {
        _rows = result.records;
        _error = result.error;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    return MlPageScaffold(
      title: 'Đánh giá chăm sóc',
      subtitle: 'Kết quả chấm điểm và nhận xét từ trợ lý AI.',
      onRefresh: _load,
      children: [
        if (_loading)
          const MlLoadingState(label: 'Đang tải đánh giá AI…')
        else if (_error != null)
          MlErrorState(message: _error!, onRetry: _load)
        else if (_rows.isEmpty)
          const MlEmptyState(
            title: 'Chưa có đánh giá',
            message: 'Điểm chăm sóc sẽ xuất hiện sau khi có hội thoại được phân tích.',
            icon: Icons.auto_awesome_outlined,
          )
        else
          for (final row in _rows) ...[
            MlCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          WorkspaceData.firstValue(row, const [
                                'score',
                                'careScore',
                              ]).isEmpty
                              ? 'Đánh giá chăm sóc'
                              : 'Điểm: ${WorkspaceData.firstValue(row, const ['score', 'careScore'])}',
                          style: theme.typography.headline.tabular.copyWith(
                            color: colors.label,
                          ),
                        ),
                      ),
                      if (WorkspaceData.firstValue(row, const [
                        'status',
                        'verdict',
                      ]).isNotEmpty)
                        MlStatusBadge(
                          label: WorkspaceData.humanizeValue(
                            WorkspaceData.firstValue(row, const [
                              'status',
                              'verdict',
                            ]),
                          ),
                          kind: mlStatusKindFrom(
                            WorkspaceData.firstValue(row, const [
                              'status',
                              'verdict',
                            ]),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  for (final entry in WorkspaceData.visibleScalarFields(
                    row,
                  ).entries.take(5))
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '${WorkspaceData.labelFor(entry.key)}: ${WorkspaceData.humanizeValue(entry.value)}',
                        style: theme.typography.footnote.copyWith(
                          color: colors.secondaryLabel,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: MlSpacing.sm),
          ],
      ],
    );
  }
}

/// Form trực tiếp tạo yêu cầu hợp đồng (không đẩy thêm trang trung gian).
class SaleContractRequestCreateScreen extends StatefulWidget {
  /// Tạo màn điền thông tin chủ hợp đồng gửi Admin xét duyệt.
  const SaleContractRequestCreateScreen({
    required this.controller,
    required this.leadId,
    super.key,
  });

  final SaleCrmDetailController controller;
  final String leadId;

  @override
  State<SaleContractRequestCreateScreen> createState() =>
      _SaleContractRequestCreateScreenState();
}

class _SaleContractRequestCreateScreenState
    extends State<SaleContractRequestCreateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullName = TextEditingController();
  final _age = TextEditingController();
  final _nationalId = TextEditingController();
  final _address = TextEditingController();
  final _serviceName = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _fullName.dispose();
    _age.dispose();
    _nationalId.dispose();
    _address.dispose();
    _serviceName.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _submitting = true);
    try {
      final customer = <String, Object?>{
        'fullName': _fullName.text.trim(),
        'nationalId': _nationalId.text.trim(),
        'address': _address.text.trim(),
        'serviceName': _serviceName.text.trim(),
      };
      final parsedAge = int.tryParse(_age.text.trim());
      if (parsedAge != null) customer['age'] = parsedAge;

      await widget.controller.submit(
        'sale.contract.request.create',
        data: {'leadId': widget.leadId, 'customer': customer},
      );
      if (!mounted) return;
      showMlToast(
        context,
        'Đã gửi yêu cầu tạo hợp đồng cho Admin xét duyệt.',
        kind: MlStatusKind.success,
      );
      Navigator.of(context).maybePop(true);
    } catch (error) {
      if (mounted) {
        showMlToast(context, error.toString(), kind: MlStatusKind.error);
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) => MlPageScaffold(
    title: 'Yêu cầu tạo hợp đồng',
    subtitle: 'Điền thông tin chủ hợp đồng để gửi Admin duyệt.',
    maxWidth: MlSpacing.formMaxWidth,
    stickyBottom: MlButton(
      label: 'Gửi Admin xét duyệt',
      icon: Icons.send_rounded,
      isBusy: _submitting,
      expand: true,
      onPressed: _submit,
    ),
    children: [
      Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const MlSectionHeader('Thông tin chủ hợp đồng'),
            MlCard(
              padding: const EdgeInsets.all(MlSpacing.lg),
              child: Column(
                children: [
                  MlTextField(
                    controller: _fullName,
                    label: 'Họ và tên chủ hợp đồng',
                    prefixIcon: Icons.person_outline_rounded,
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Nhập họ và tên.'
                        : null,
                  ),
                  const SizedBox(height: MlSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: MlTextField(
                          controller: _nationalId,
                          label: 'Số CCCD',
                          keyboardType: TextInputType.number,
                          prefixIcon: Icons.badge_outlined,
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Nhập số CCCD.'
                              : null,
                        ),
                      ),
                      const SizedBox(width: MlSpacing.sm),
                      Expanded(
                        flex: 2,
                        child: MlTextField(
                          controller: _age,
                          label: 'Tuổi',
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: MlSpacing.md),
                  MlTextField(
                    controller: _address,
                    label: 'Địa chỉ công trình',
                    prefixIcon: Icons.location_on_outlined,
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Nhập địa chỉ.' : null,
                  ),
                  const SizedBox(height: MlSpacing.md),
                  MlTextField(
                    controller: _serviceName,
                    label: 'Dịch vụ / dòng thang máy',
                    prefixIcon: Icons.elevator_outlined,
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Nhập loại dịch vụ.'
                        : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: MlSpacing.md),
            const MlBanner(
              message: 'Yêu cầu sau khi được Admin duyệt sẽ mở khóa bước lập lịch ký hợp đồng.',
              kind: MlStatusKind.info,
            ),
          ],
        ),
      ),
    ],
  );
}
