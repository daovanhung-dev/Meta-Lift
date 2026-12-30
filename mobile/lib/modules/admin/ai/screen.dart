import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/admin/admin_models.dart';
import 'package:metalift_mobile/modules/admin/ai/controller.dart';
import 'package:metalift_mobile/modules/admin/shared/widgets.dart';

/// Findings AI, yêu cầu chờ chỉ thị và góp ý tạm trên thiết bị.
class AdminAiScreen extends StatefulWidget {
  /// Tạo tab Trợ lý AI.
  const AdminAiScreen({
    required this.controller,
    required this.session,
    this.focusRequestId,
    this.onLogout,
    super.key,
  });

  /// Controller API Admin.
  final AdminAiController controller;

  /// Phiên Admin hiện tại.
  final AdminSessionModel session;

  /// Yêu cầu AI cần đưa vào vùng nhìn thấy khi mở từ thông báo.
  final String? focusRequestId;

  /// Thoát phiên Admin hiện tại.
  final VoidCallback? onLogout;

  @override
  State<AdminAiScreen> createState() => _AdminAiScreenState();
}

class _AdminAiScreenState extends State<AdminAiScreen> {
  AdminAiPageData? _data;
  String? _error;
  String? _sendingRequestId;
  String _statusFilter = 'Tất cả';
  bool _loading = true;
  final GlobalKey _focusedRequestKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.controller.loadAiPage();
      if (mounted) {
        setState(() => _data = data);
        _scrollToFocusedRequest();
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = error.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  /// Cuộn tới yêu cầu gắn với thông báo sau khi danh sách được dựng.
  void _scrollToFocusedRequest() {
    if (widget.focusRequestId == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = _focusedRequestKey.currentContext;
      if (!mounted || context == null) return;
      Scrollable.ensureVisible(
        context,
        alignment: 0.12,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _answerRequest(AdminAiInstructionRequestModel request) async {
    final content = await showDialog<String>(
      context: context,
      builder: (context) => _InstructionDialog(request: request),
    );
    if (content == null || content.trim().isEmpty || !mounted) {
      return;
    }
    setState(() => _sendingRequestId = request.requestId);
    try {
      await widget.controller.issueAiInstruction(
        requestId: request.requestId,
        content: content,
      );
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Đã gửi chỉ thị cho AI.')));
        await _load();
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thể gửi chỉ thị: $error')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _sendingRequestId = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final findings = data?.findings ?? const <AdminAiFindingModel>[];
    final allRequests =
        data?.requests ?? const <AdminAiInstructionRequestModel>[];
    final allHistory =
        data?.instructionHistory ?? const <AdminAiInstructionRequestModel>[];
    final requests = allRequests
        .where((request) {
          if (_statusFilter == 'Tất cả') return true;
          if (_statusFilter == 'Chờ chỉ thị') {
            return request.status == 'WAITING';
          }
          return request.status == 'ANSWERED';
        })
        .toList(growable: false);
    final instructionHistory = allHistory
        .where((request) {
          if (_statusFilter == 'Tất cả') return true;
          if (_statusFilter == 'Chờ chỉ thị') {
            return request.status == 'WAITING';
          }
          return request.status == 'ANSWERED';
        })
        .toList(growable: false);
    return AdminPageContainer(
      children: [
        AdminTopHeader(
          session: widget.session,
          onLogout: widget.onLogout,
          onNotifications: () => openAdminNotifications(context),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Trợ lý AI',
                style: TextStyle(
                  color: AdminDesignColors.text,
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            IconButton.filledTonal(
              tooltip: 'Cập nhật dữ liệu AI đã ghi nhận',
              onPressed: _load,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Dữ liệu AI đã được backend lưu. Làm mới chỉ tải lại dữ liệu hiện có.',
          style: TextStyle(
            color: AdminDesignColors.secondaryText,
            fontSize: 12,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 16),
        _AiOverviewCard(
          findingCount: findings.length,
          waitingCount: allRequests
              .where((request) => request.status == 'WAITING')
              .length,
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final status in const [
                'Tất cả',
                'Chờ chỉ thị',
                'Đã gửi chỉ thị',
              ]) ...[
                if (status != 'Tất cả') const SizedBox(width: 7),
                ChoiceChip(
                  label: Text(status),
                  selected: _statusFilter == status,
                  onSelected: (_) => setState(() => _statusFilter = status),
                  selectedColor: AdminDesignColors.darkSurface,
                  labelStyle: TextStyle(
                    color: _statusFilter == status
                        ? Colors.white
                        : AdminDesignColors.text,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.only(top: 5, left: 3),
          child: Text(
            'Backend hỗ trợ gửi chỉ thị và theo dõi phản hồi. Chỉnh sửa hoặc từ chối yêu cầu chưa có API.',
            style: TextStyle(
              color: AdminDesignColors.secondaryText,
              fontSize: 11,
              height: 1.35,
            ),
          ),
        ),
        if (_loading && data == null)
          const AdminStateMessage(
            message: 'Đang tải dữ liệu AI…',
            isLoading: true,
          )
        else if (_error != null && data == null)
          AdminStateMessage(message: _error!, onRetry: _load)
        else ...[
          const SizedBox(height: 20),
          AdminSectionHeader(
            title: 'Yêu cầu chờ chỉ thị',
            trailing: '${requests.length} yêu cầu',
          ),
          const SizedBox(height: 9),
          if (requests.isEmpty)
            const AdminStateMessage(message: 'Không có yêu cầu AI đang chờ.')
          else
            for (final request in requests) ...[
              _AiRequestCard(
                key: request.requestId == widget.focusRequestId
                    ? _focusedRequestKey
                    : null,
                request: request,
                isSending: _sendingRequestId == request.requestId,
                onAnswer: () => _answerRequest(request),
              ),
              const SizedBox(height: 9),
            ],
          const SizedBox(height: 13),
          AdminSectionHeader(
            title: 'Phát hiện đã ghi nhận',
            trailing: '${findings.length} mục',
          ),
          const SizedBox(height: 9),
          if (findings.isEmpty)
            const AdminStateMessage(
              message: 'Backend chưa có phát hiện AI nào.',
            )
          else
            for (final finding in findings) ...[
              _AiFindingCard(finding: finding),
              const SizedBox(height: 9),
            ],
          const SizedBox(height: 13),
          AdminSectionHeader(
            title: 'Chỉ thị đã gửi gần đây',
            trailing: '${instructionHistory.length} mục',
          ),
          const SizedBox(height: 9),
          if (instructionHistory.isEmpty)
            const AdminStateMessage(
              message: 'Chưa có chỉ thị AI được ghi nhận.',
            )
          else
            for (final request in instructionHistory) ...[
              _InstructionHistoryCard(
                key: request.requestId == widget.focusRequestId
                    ? _focusedRequestKey
                    : null,
                request: request,
              ),
              const SizedBox(height: 9),
            ],
        ],
        if (_error != null && data != null) ...[
          const SizedBox(height: 8),
          Text(
            'Làm mới thất bại: $_error',
            style: const TextStyle(
              color: AdminDesignColors.danger,
              fontSize: 12,
            ),
          ),
        ],
      ],
    );
  }
}

class _AiOverviewCard extends StatelessWidget {
  const _AiOverviewCard({
    required this.findingCount,
    required this.waitingCount,
  });

  final int findingCount;
  final int waitingCount;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(17),
    decoration: BoxDecoration(
      color: AdminDesignColors.darkSurface,
      borderRadius: BorderRadius.circular(22),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const CircleAvatar(
              radius: 18,
              backgroundColor: Color(0xFF353538),
              child: Icon(
                Icons.smart_toy_outlined,
                color: AdminDesignColors.gold,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Trung tâm hỗ trợ AI',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            AdminStatusBadge(
              label: '$waitingCount chờ',
              kind: waitingCount > 0
                  ? AdminStatusKind.warning
                  : AdminStatusKind.success,
            ),
          ],
        ),
        const SizedBox(height: 13),
        Text(
          '$findingCount phát hiện • $waitingCount yêu cầu cần Admin xem xét',
          style: const TextStyle(
            color: Color(0xFFD5D5D8),
            fontSize: 12,
            height: 1.4,
          ),
        ),
      ],
    ),
  );
}

class _AiRequestCard extends StatelessWidget {
  const _AiRequestCard({
    required this.request,
    required this.isSending,
    required this.onAnswer,
    super.key,
  });

  final AdminAiInstructionRequestModel request;
  final bool isSending;
  final VoidCallback onAnswer;

  @override
  Widget build(BuildContext context) => AdminCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Expanded(
              child: Text(
                'AI cần hướng dẫn',
                style: TextStyle(
                  color: AdminDesignColors.text,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            AdminStatusBadge(label: 'Đang chờ', kind: AdminStatusKind.warning),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          request.question,
          style: const TextStyle(
            color: AdminDesignColors.text,
            fontSize: 13,
            height: 1.45,
          ),
        ),
        if (request.finding.summary.isNotEmpty) ...[
          const SizedBox(height: 7),
          Text(
            'Phát hiện liên quan: ${request.finding.summary}',
            style: const TextStyle(
              color: AdminDesignColors.secondaryText,
              fontSize: 11,
              height: 1.35,
            ),
          ),
        ],
        const SizedBox(height: 10),
        const Text(
          'Gửi nội dung này tạo chỉ thị AI trên máy chủ.',
          style: TextStyle(
            color: AdminDesignColors.secondaryText,
            fontSize: 10,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: isSending ? null : onAnswer,
            style: FilledButton.styleFrom(
              backgroundColor: AdminDesignColors.darkSurface,
              foregroundColor: Colors.white,
              shape: const StadiumBorder(),
            ),
            icon: isSending
                ? const SizedBox.square(
                    dimension: 17,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.reply_outlined, size: 17),
            label: const Text('Gửi chỉ thị'),
          ),
        ),
        const SizedBox(height: 7),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: null,
                icon: const Icon(Icons.lock_outline_rounded, size: 14),
                label: const Text('Chỉnh sửa'),
              ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: null,
                icon: const Icon(Icons.lock_outline_rounded, size: 14),
                label: const Text('Từ chối'),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _AiFindingCard extends StatelessWidget {
  const _AiFindingCard({required this.finding});

  final AdminAiFindingModel finding;

  @override
  Widget build(BuildContext context) => AdminCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.auto_awesome_outlined,
              color: AdminDesignColors.gold,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                finding.subjectType.isEmpty
                    ? 'Phát hiện AI'
                    : finding.subjectType,
                style: const TextStyle(
                  color: AdminDesignColors.text,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (finding.requiresInstruction)
              const AdminStatusBadge(
                label: 'Cần chỉ thị',
                kind: AdminStatusKind.warning,
              ),
          ],
        ),
        const SizedBox(height: 9),
        Text(
          finding.summary,
          style: const TextStyle(
            color: AdminDesignColors.text,
            fontSize: 13,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          [
            if (finding.subjectId != null) 'Mã ${_shortId(finding.subjectId!)}',
            adminFormatDate(finding.detectedAt),
          ].join(' • '),
          style: const TextStyle(
            color: AdminDesignColors.secondaryText,
            fontSize: 10,
          ),
        ),
        const SizedBox(height: 7),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: null,
                icon: const Icon(Icons.lock_outline_rounded, size: 15),
                label: const Text('Chỉnh sửa'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: null,
                icon: const Icon(Icons.lock_outline_rounded, size: 15),
                label: const Text('Từ chối'),
              ),
            ),
          ],
        ),
        const Text(
          'Backend chưa có API chỉnh sửa hoặc từ chối phát hiện AI.',
          style: TextStyle(
            color: AdminDesignColors.secondaryText,
            fontSize: 10,
          ),
        ),
      ],
    ),
  );
}

class _InstructionDialog extends StatefulWidget {
  const _InstructionDialog({required this.request});

  final AdminAiInstructionRequestModel request;

  @override
  State<_InstructionDialog> createState() => _InstructionDialogState();
}

class _InstructionDialogState extends State<_InstructionDialog> {
  final _contentController = TextEditingController();
  String? _validationMessage;

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Chỉ thị cho AI'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.request.question,
            style: const TextStyle(fontSize: 12, height: 1.4),
          ),
          const SizedBox(height: 13),
          TextField(
            controller: _contentController,
            autofocus: true,
            minLines: 3,
            maxLines: 6,
            decoration: InputDecoration(
              labelText: 'Nội dung chỉ thị',
              errorText: _validationMessage,
              border: const OutlineInputBorder(),
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Hủy'),
      ),
      FilledButton(
        onPressed: () {
          final content = _contentController.text.trim();
          if (content.isEmpty) {
            setState(() => _validationMessage = 'Hãy nhập nội dung chỉ thị.');
            return;
          }
          Navigator.of(context).pop(content);
        },
        child: const Text('Gửi'),
      ),
    ],
  );
}

class _InstructionHistoryCard extends StatelessWidget {
  const _InstructionHistoryCard({required this.request, super.key});

  final AdminAiInstructionRequestModel request;

  @override
  Widget build(BuildContext context) => AdminCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.task_alt_outlined,
              color: AdminDesignColors.success,
            ),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Chỉ thị đã được gửi',
                style: TextStyle(
                  color: AdminDesignColors.text,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              adminFormatDate(
                request.instructionIssuedAt ?? request.requestedAt,
              ),
              style: const TextStyle(
                color: AdminDesignColors.secondaryText,
                fontSize: 10,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          request.instructionContent ??
              'Nội dung chỉ thị không có trong response.',
          style: const TextStyle(
            color: AdminDesignColors.text,
            fontSize: 13,
            height: 1.4,
          ),
        ),
        if (request.finding.summary.isNotEmpty) ...[
          const SizedBox(height: 7),
          Text(
            request.finding.summary,
            style: const TextStyle(
              color: AdminDesignColors.secondaryText,
              fontSize: 11,
              height: 1.35,
            ),
          ),
        ],
      ],
    ),
  );
}

String _shortId(String value) =>
    value.length <= 8 ? value : value.substring(0, 8);
