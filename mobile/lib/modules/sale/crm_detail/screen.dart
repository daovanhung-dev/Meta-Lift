import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/sale/crm_detail/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// CRM detail theo leadId và có các lối vào Shared call/chat/analysis.
class SaleCrmDetailScreen extends StatelessWidget {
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
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: controller,
    title: 'Hồ sơ CRM',
    subtitle: 'Lead $leadId',
    screenId: 'S08',
    endpointKey: 'sale.lead.detail',
    pathParameters: {'leadId': leadId},
    action: WorkspaceFormAction(
      label: 'Ghi chú cuộc gọi',
      endpointKey: 'sale.conversation.create',
      pathParameters: {'leadId': leadId},
      dataOverrides: const {
        'kind': 'CALL',
        'channel': 'PHONE',
        'audioRef': null,
        'consentCaptured': false,
        'consentedAt': null,
      },
      mapValues: (values) => {
        ...values,
        'occurredAt': DateTime.now().toUtc().toIso8601String(),
      },
      fields: const [
        WorkspaceFormField(
          keyName: 'contentText',
          label: 'Ghi chú sau cuộc gọi',
          multiline: true,
          hint: 'Ghi lại nhu cầu và bước tiếp theo đã trao đổi.',
        ),
      ],
      notice:
          'Lưu bằng chứng cuộc gọi, không tự thực hiện cuộc gọi hoặc ghi âm.',
    ),
    footerWidgets: [
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: onCall,
              icon: const Icon(Icons.call_outlined),
              label: const Text('Gọi điện'),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: onChat,
              icon: const Icon(Icons.chat_bubble_outline_rounded),
              label: const Text('Tin nhắn'),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.outlined(
            onPressed: onAnalysis,
            tooltip: 'Phân tích AI',
            icon: const Icon(Icons.auto_awesome_outlined),
          ),
        ],
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          OutlinedButton.icon(
            onPressed: onConversations,
            icon: const Icon(Icons.history_rounded),
            label: const Text('Lịch sử chăm sóc'),
          ),
          OutlinedButton.icon(
            onPressed: onCareEvaluations,
            icon: const Icon(Icons.fact_check_outlined),
            label: const Text('Đánh giá AI'),
          ),
          OutlinedButton.icon(
            onPressed: onCreateContractRequest,
            icon: const Icon(Icons.description_outlined),
            label: const Text('Tạo yêu cầu hợp đồng'),
          ),
        ],
      ),
      const SizedBox(height: 14),
      _SaleLeadCarePanel(controller: controller, leadId: leadId),
    ],
  );
}

/// Quản lý trạng thái chăm sóc (Đồng ý ký...) và lịch chăm sóc lại (follow-up).
class _SaleLeadCarePanel extends StatefulWidget {
  const _SaleLeadCarePanel({required this.controller, required this.leadId});

  final SaleCrmDetailController controller;
  final String leadId;

  @override
  State<_SaleLeadCarePanel> createState() => _SaleLeadCarePanelState();
}

class _SaleLeadCarePanelState extends State<_SaleLeadCarePanel> {
  List<Map<String, Object?>> _followUps = const [];
  String _careStatus = 'NEW';
  bool _loading = true;
  bool _busy = false;
  String? _notice;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final leadData = WorkspaceData.asMap(
        await widget.controller.read(
          'sale.lead.detail',
          pathParameters: {'leadId': widget.leadId},
        ),
      );
      final followUpsData = await widget.controller.read(
        'sale.lead.follow_ups',
        pathParameters: {'leadId': widget.leadId},
        queryParameters: const {'page': 1, 'pageSize': 50},
      );
      if (mounted) {
        setState(() {
          final status = WorkspaceData.firstValue(leadData, const [
            'careStatus',
          ]);
          if (status.isNotEmpty) _careStatus = status;
          _followUps = widget.controller.rows(followUpsData);
        });
      }
    } catch (error) {
      if (mounted) setState(() => _notice = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _updateCareStatus(String nextStatus) async {
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      await widget.controller.submit(
        'sale.lead.update',
        pathParameters: {'leadId': widget.leadId},
        data: {'careStatus': nextStatus},
      );
      if (mounted) {
        setState(() {
          _careStatus = nextStatus;
          _notice = 'Đã cập nhật trạng thái khách hàng.';
        });
      }
    } catch (error) {
      if (mounted) setState(() => _notice = error.toString());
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
    final defaultTime = TimeOfDay.fromDateTime(
      now.add(const Duration(minutes: 10)),
    );
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: defaultTime,
    );
    if (pickedTime == null || !mounted) return;
    final purposeController = TextEditingController(
      text: 'Gọi điện chăm sóc lại và tư vấn chốt hợp đồng',
    );
    final purpose = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Đặt lịch chăm sóc lại'),
        content: TextField(
          controller: purposeController,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Nội dung / mục đích hẹn *',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, purposeController.text.trim()),
            child: const Text('Lưu lịch hẹn'),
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
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      await widget.controller.submit(
        'sale.lead.follow_up.create',
        pathParameters: {'leadId': widget.leadId},
        data: {
          'scheduledAt': localDateTime.toUtc().toIso8601String(),
          'purpose': purpose,
        },
      );
      if (mounted) {
        setState(() => _notice = 'Đã tạo lịch chăm sóc lại.');
      }
      await _load();
    } catch (error) {
      if (mounted) setState(() => _notice = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _updateFollowUpStatus(String followUpId, String status) async {
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      await widget.controller.submit(
        'sale.follow_up.update',
        pathParameters: {'followUpId': followUpId},
        data: {'status': status},
      );
      if (mounted) {
        setState(
          () => _notice = status == 'COMPLETED'
              ? 'Đã đánh dấu hoàn thành lịch chăm sóc.'
              : 'Đã hủy lịch chăm sóc.',
        );
      }
      await _load();
    } catch (error) {
      if (mounted) setState(() => _notice = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSigned = _careStatus == 'SIGNED';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Trạng thái chăm sóc khách hàng',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
                const SizedBox(height: 8),
                if (isSigned)
                  const Text('Trạng thái: Đã ký hợp đồng')
                else
                  DropdownButtonFormField<String>(
                    initialValue: const [
                      'NEW',
                      'CARING',
                      'AGREED_TO_SIGN',
                      'NOT_INTERESTED',
                    ].contains(_careStatus)
                        ? _careStatus
                        : 'NEW',
                    decoration: const InputDecoration(
                      labelText: 'Cập nhật trạng thái',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'NEW',
                        child: Text('Mới tiếp nhận'),
                      ),
                      DropdownMenuItem(
                        value: 'CARING',
                        child: Text('Đang chăm sóc'),
                      ),
                      DropdownMenuItem(
                        value: 'AGREED_TO_SIGN',
                        child: Text('Đồng ý ký'),
                      ),
                      DropdownMenuItem(
                        value: 'NOT_INTERESTED',
                        child: Text('Không có nhu cầu'),
                      ),
                    ],
                    onChanged: _busy
                        ? null
                        : (value) {
                            if (value != null && value != _careStatus) {
                              _updateCareStatus(value);
                            }
                          },
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Lịch chăm sóc lại',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: _busy ? null : _createFollowUp,
                      icon: const Icon(Icons.alarm_add_outlined, size: 18),
                      label: const Text('Đặt lịch'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (_loading)
                  const LinearProgressIndicator()
                else if (_followUps.isEmpty)
                  const Text('Chưa có lịch hẹn chăm sóc lại nào.')
                else
                  for (final item in _followUps) ...[
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        WorkspaceData.firstValue(item, const ['purpose']),
                      ),
                      subtitle: Text(
                        '${WorkspaceData.humanizeValue(item['scheduledAt'])} • '
                        '${_followUpStatusLabel(item)}',
                      ),
                      trailing: item['status'] == 'SCHEDULED'
                          ? Wrap(
                              spacing: 4,
                              children: [
                                IconButton(
                                  tooltip: 'Hoàn thành',
                                  onPressed: _busy
                                      ? null
                                      : () => _updateFollowUpStatus(
                                            WorkspaceData.idFrom(
                                              item,
                                              'followUpId',
                                            ),
                                            'COMPLETED',
                                          ),
                                  icon: const Icon(
                                    Icons.check_circle_outline,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Hủy lịch',
                                  onPressed: _busy
                                      ? null
                                      : () => _updateFollowUpStatus(
                                            WorkspaceData.idFrom(
                                              item,
                                              'followUpId',
                                            ),
                                            'CANCELLED',
                                          ),
                                  icon: const Icon(Icons.cancel_outlined),
                                ),
                              ],
                            )
                          : null,
                    ),
                  ],
                if (_notice != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _notice!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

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

/// Lịch sử chăm sóc theo Lead, có thể mở nội dung hội thoại chi tiết.

/// Lịch sử chăm sóc theo Lead, có thể mở nội dung hội thoại chi tiết.
class SaleLeadConversationsScreen extends StatelessWidget {
  /// Tạo danh sách theo Lead hiện tại.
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
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: controller,
    title: 'Lịch sử chăm sóc',
    subtitle: 'Lead $leadId',
    screenId: 'S08',
    endpointKey: 'sale.lead.conversations',
    pathParameters: {'leadId': leadId},
    queryParameters: const {'page': 1, 'pageSize': 100},
    onOpenRecord: (row) {
      final id = WorkspaceData.idFrom(row, 'conversationId');
      if (id.isNotEmpty) onOpenConversation(id);
    },
  );
}

/// Chi tiết bằng chứng hội thoại được phép xem trong phạm vi Sale.

/// Chi tiết bằng chứng hội thoại được phép xem trong phạm vi Sale.
class SaleConversationDetailScreen extends StatelessWidget {
  /// Tạo màn chi tiết conversation đã lưu.
  const SaleConversationDetailScreen({
    required this.controller,
    required this.conversationId,
    super.key,
  });

  final SaleCrmDetailController controller;
  final String conversationId;

  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: controller,
    title: 'Chi tiết hội thoại',
    subtitle: conversationId,
    screenId: 'S08',
    endpointKey: 'sale.conversation.detail',
    pathParameters: {'conversationId': conversationId},
  );
}

/// Danh sách đánh giá chăm sóc và minh chứng nguồn theo Lead.

/// Danh sách đánh giá chăm sóc và minh chứng nguồn theo Lead.
class SaleLeadCareEvaluationsScreen extends StatelessWidget {
  /// Tạo màn lịch sử điểm do AI trả về.
  const SaleLeadCareEvaluationsScreen({
    required this.controller,
    required this.leadId,
    super.key,
  });

  final SaleCrmDetailController controller;
  final String leadId;

  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: controller,
    title: 'Đánh giá chăm sóc',
    subtitle: 'Lead $leadId • minh chứng do API trả về',
    screenId: 'S04',
    endpointKey: 'sale.lead.care',
    pathParameters: {'leadId': leadId},
    queryParameters: const {'page': 1, 'pageSize': 100},
    unavailableMessage: 'Kết quả phụ thuộc việc xử lý hội thoại và evidenceRef hợp lệ; không có điểm nào được tính cục bộ.',
  );
}

/// Tạo yêu cầu hợp đồng từ hồ sơ CRM đã xác định Lead.

/// Tạo yêu cầu hợp đồng từ hồ sơ CRM đã xác định Lead.
class SaleContractRequestCreateScreen extends StatelessWidget {
  /// Tạo form hợp đồng theo body ContractCustomer của API.
  const SaleContractRequestCreateScreen({
    required this.controller,
    required this.leadId,
    super.key,
  });

  final SaleCrmDetailController controller;
  final String leadId;

  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: controller,
    title: 'Yêu cầu tạo hợp đồng',
    subtitle: 'Lead $leadId',
    screenId: 'S03',
    action: WorkspaceFormAction(
      label: 'Gửi Admin xét duyệt',
      endpointKey: 'sale.contract.request.create',
      fields: const [
        WorkspaceFormField(
          keyName: 'fullName',
          label: 'Họ và tên chủ hợp đồng',
          required: true,
        ),
        WorkspaceFormField(
          keyName: 'age',
          label: 'Tuổi',
          keyboardType: TextInputType.number,
        ),
        WorkspaceFormField(
          keyName: 'nationalId',
          label: 'CCCD',
          required: true,
          keyboardType: TextInputType.number,
        ),
        WorkspaceFormField(
          keyName: 'address',
          label: 'Địa chỉ',
          required: true,
        ),
        WorkspaceFormField(
          keyName: 'serviceName',
          label: 'Dịch vụ',
          required: true,
        ),
      ],
      dataOverrides: {'leadId': leadId},
      mapValues: (values) => {'customer': values},
      notice: 'Admin xét duyệt trước khi có thể lập lịch ký. CCCD chỉ gửi tới API được phân quyền.',
    ),
  );
}
