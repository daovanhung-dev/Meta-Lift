import 'dart:async';

import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/shared/chat/controller.dart';
import 'package:metalift_mobile/modules/shared/meta_lift_components.dart';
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
  bool _busy = false;
  String? _notice;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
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
      const WorkspaceScreenIdBadge(screenId: 'S10'),
      const SizedBox(height: 12),
      MetaLiftNotice(
        title: widget.customerMode
            ? 'Chat trực tiếp chưa được tích hợp'
            : 'Chỉ lưu bằng chứng',
        message: widget.customerMode
            ? 'Guest API chưa có endpoint gửi tin nhắn. Màn hình không tạo bằng chứng Sale hoặc hiển thị tin nhắn giả.'
            : 'POST conversations không gửi tin tới khách. Hãy dùng kênh liên lạc đã được doanh nghiệp phê duyệt để trao đổi trực tiếp.',
        kind: MetaLiftStatusKind.warning,
      ),
      if (!widget.customerMode) ...[
        const SizedBox(height: 14),
        MetaLiftTextField(
          controller: _text,
          label: 'Nội dung đã trao đổi',
          hint: 'Ghi lại nội dung để hệ thống phân tích sau khi tiếp nhận.',
          maxLines: 7,
        ),
        const SizedBox(height: 12),
        MetaLiftPrimaryButton(
          label: 'Lưu bằng chứng hội thoại',
          icon: Icons.save_outlined,
          isBusy: _busy,
          onPressed: _saveEvidence,
        ),
      ],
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

/// Phân tích hội thoại dùng API Sale và trình phát audio cho mediaRef có quyền.
