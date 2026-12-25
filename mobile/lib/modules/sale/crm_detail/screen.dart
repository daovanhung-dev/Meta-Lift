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
      label: 'Ghi nhận hội thoại',
      endpointKey: 'sale.conversation.create',
      pathParameters: {'leadId': leadId},
      fields: [
        const WorkspaceFormField(
          keyName: 'kind',
          label: 'Loại: CALL hoặc MESSAGE',
          required: true,
          initialValue: 'MESSAGE',
        ),
        const WorkspaceFormField(
          keyName: 'channel',
          label: 'Kênh (SMS, ZALO, PHONE hoặc IN_APP_CALL)',
          required: true,
          initialValue: 'SMS',
        ),
        WorkspaceFormField(
          keyName: 'occurredAt',
          label: 'Thời điểm ISO 8601',
          required: true,
          initialValue: DateTime.now().toUtc().toIso8601String(),
        ),
        const WorkspaceFormField(
          keyName: 'contentText',
          label: 'Nội dung ghi nhận',
          multiline: true,
        ),
      ],
      dataOverrides: const {
        'audioRef': null,
        'consentCaptured': false,
        'consentedAt': null,
      },
      notice: 'API này lưu bằng chứng chăm sóc và đưa phân tích vào xử lý nền; không gửi tin nhắn trực tiếp.',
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
    ],
  );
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
