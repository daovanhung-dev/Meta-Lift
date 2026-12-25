import 'dart:async';

import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/shared/chat/controller.dart';
import 'package:metalift_mobile/modules/shared/meta_lift_components.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// Chat dùng để ghi bằng chứng Sale; backend không chuyển phát tin trực tiếp.
class SharedChatScreen extends StatefulWidget {
  const SharedChatScreen({
    required this.controller,
    this.leadId,
    this.projectId,
    this.customerMode = false,
    this.customerName,
    super.key,
  });
  final SharedChatController controller;
  final String? leadId;
  final String? projectId;
  final bool customerMode;
  final String? customerName;

  @override
  State<SharedChatScreen> createState() => _SharedChatScreenState();
}

class _SharedChatScreenState extends State<SharedChatScreen> {
  final _text = TextEditingController();
  List<Map<String, Object?>> _conversations = const [];
  bool _loading = false;
  bool _busy = false;
  String? _notice;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (!widget.customerMode && widget.leadId?.isNotEmpty == true) {
      unawaited(_load());
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final leadId = widget.leadId;
    if (widget.customerMode || leadId == null || leadId.isEmpty) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final state = await widget.controller.loadFeature(
        'sale.lead.conversations',
        pathParameters: {'leadId': leadId},
        queryParameters: const {'page': 1, 'pageSize': 100},
      );
      if (mounted) {
        setState(() {
          _conversations = state.records;
          _error = state.error;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveEvidence() async {
    final leadId = widget.leadId;
    if (leadId == null || leadId.isEmpty) {
      setState(
        () => _notice = widget.customerMode
            ? 'Khách hàng hiện chưa có API chat trực tiếp; không có tin nhắn nào được gửi.'
            : 'Cần mở hồ sơ Lead Sale để ghi nhận hội thoại.',
      );
      return;
    }
    if (_text.text.trim().isEmpty) {
      setState(() => _notice = 'Nhập nội dung cần lưu.');
      return;
    }
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      await widget.controller.submit(
        'sale.conversation.create',
        pathParameters: {'leadId': leadId},
        data: {
          'kind': 'MESSAGE',
          'channel': 'IN_APP',
          'occurredAt': DateTime.now().toIso8601String(),
          'contentText': _text.text.trim(),
          'audioRef': null,
          'consentCaptured': false,
          'consentedAt': null,
        },
      );
      if (mounted) {
        setState(() {
          _text.clear();
          _notice = 'Bằng chứng đã được API tiếp nhận để xử lý nền.';
        });
      }
      await _load();
    } catch (error) {
      if (mounted) setState(() => _notice = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => MetaLiftPage(
    title: widget.customerName ?? 'Tin nhắn',
    subtitle: widget.customerMode
        ? 'Trao đổi với kỹ thuật phụ trách dự án'
        : 'Ghi nhận tương tác chăm sóc',
    children: [
      WorkspaceHeroCard(
        eyebrow: widget.customerMode ? 'Hỗ trợ dự án' : 'Hồ sơ chăm sóc',
        title: widget.customerName ?? 'Trao đổi với khách hàng',
        message: widget.customerMode
            ? 'Thông tin dự án ${widget.projectId ?? ''}'.trim()
            : 'Các mục bên dưới là bằng chứng hội thoại đã được lưu.',
      ),
      const SizedBox(height: 12),
      MetaLiftNotice(
        title: widget.customerMode
            ? 'Chat trực tiếp chưa được tích hợp'
            : 'Ghi nhận bằng chứng, không gửi tin',
        message: widget.customerMode
            ? 'Guest API chưa có endpoint gửi tin nhắn. Màn hình không tạo bằng chứng Sale hoặc hiển thị tin nhắn giả.'
            : 'POST conversations không gửi tin tới khách. Hãy dùng kênh liên lạc đã được doanh nghiệp phê duyệt để trao đổi trực tiếp.',
        kind: MetaLiftStatusKind.warning,
      ),
      const SizedBox(height: 16),
      const MetaLiftSectionTitle('Hội thoại đã ghi nhận'),
      const SizedBox(height: 8),
      if (widget.customerMode)
        const MetaLiftEmptyState(
          title: 'Chưa có lịch sử tin nhắn',
          message:
              'Tài khoản Khách hàng chưa có API đọc hoặc gửi chat trực tiếp.',
          icon: Icons.chat_bubble_outline_rounded,
        )
      else if (widget.leadId == null || widget.leadId!.isEmpty)
        const MetaLiftEmptyState(
          title: 'Mở một hồ sơ Lead',
          message:
              'Hội thoại chỉ hiển thị trong phạm vi Lead Sale được phân công.',
          icon: Icons.person_search_outlined,
        )
      else if (_loading && _conversations.isEmpty)
        const MetaLiftLoadingState(label: 'Đang tải bằng chứng…')
      else if (_error != null && _conversations.isEmpty)
        MetaLiftNotice(
          title: 'Không tải được lịch sử',
          message: _error!,
          kind: MetaLiftStatusKind.error,
        )
      else if (_conversations.isEmpty)
        const MetaLiftEmptyState(
          title: 'Chưa có bằng chứng hội thoại',
          message: 'Các tương tác đã lưu sẽ xuất hiện tại đây.',
          icon: Icons.forum_outlined,
        )
      else
        for (final conversation in _conversations) ...[
          _ConversationEvidenceBubble(data: conversation),
          const SizedBox(height: 8),
        ],
      const SizedBox(height: 18),
      MetaLiftCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.customerMode ? 'Gửi tin nhắn' : 'Nội dung đã trao đổi',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 9),
            if (widget.customerMode)
              const TextField(
                enabled: false,
                minLines: 3,
                maxLines: 5,
                decoration: InputDecoration(
                  labelText: 'Tin nhắn',
                  hintText: 'Chat trực tiếp chưa được hỗ trợ',
                  border: OutlineInputBorder(),
                ),
              )
            else
              MetaLiftTextField(
                controller: _text,
                label: 'Ghi bằng chứng',
                hint: 'Nội dung này chỉ được lưu cho hồ sơ và phân tích sau.',
                maxLines: 5,
              ),
            const SizedBox(height: 11),
            MetaLiftPrimaryButton(
              label: widget.customerMode
                  ? 'Gửi tin nhắn chưa hỗ trợ'
                  : 'Lưu bằng chứng hội thoại',
              icon: widget.customerMode
                  ? Icons.lock_outline_rounded
                  : Icons.save_outlined,
              isBusy: _busy,
              onPressed:
                  widget.customerMode ||
                      widget.leadId == null ||
                      widget.leadId!.isEmpty
                  ? null
                  : _saveEvidence,
            ),
          ],
        ),
      ),
      const SizedBox(height: 10),
      const MetaLiftNotice(
        title: 'Tệp đính kèm',
        message: 'Backend hiện chưa có API upload tệp hội thoại dùng chung.',
        icon: Icons.attach_file_rounded,
      ),
      if (_notice != null) ...[
        const SizedBox(height: 12),
        MetaLiftNotice(title: 'Trạng thái', message: _notice!),
      ],
    ],
  );
}

class _ConversationEvidenceBubble extends StatelessWidget {
  const _ConversationEvidenceBubble({required this.data});

  final Map<String, Object?> data;

  @override
  Widget build(BuildContext context) {
    final direction = WorkspaceData.firstValue(data, const ['direction']);
    final isOutgoing = direction.toUpperCase().contains('OUT');
    final content = WorkspaceData.firstValue(data, const [
      'contentText',
      'transcriptText',
      'contentPreview',
      'summary',
    ]);
    final time = WorkspaceData.firstValue(data, const [
      'occurredAt',
      'createdAt',
    ]);
    final channel = WorkspaceData.firstValue(data, const ['channel', 'kind']);
    return Align(
      alignment: isOutgoing ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: MetaLiftCard(
          color: isOutgoing ? const Color(0xFFF0E9D9) : Colors.white,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (content.isNotEmpty)
                Text(content, style: const TextStyle(height: 1.4))
              else
                Text(
                  'Bằng chứng ${WorkspaceData.humanizeValue(channel).toLowerCase()}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              const SizedBox(height: 7),
              Text(
                [
                  if (channel.isNotEmpty) WorkspaceData.humanizeValue(channel),
                  if (time.isNotEmpty) WorkspaceData.humanizeValue(time),
                ].join(' • '),
                style: const TextStyle(color: Color(0xFF68686D), fontSize: 10),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Phân tích hội thoại dùng API Sale và trình phát audio cho mediaRef có quyền.
