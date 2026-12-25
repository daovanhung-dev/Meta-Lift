import 'dart:async';

import 'package:flutter/material.dart';
import 'package:metalift_mobile/core/constants/meta_lift_design_tokens.dart';
import 'package:metalift_mobile/modules/shared/meta_lift_components.dart';
import 'package:metalift_mobile/modules/shared/voice_call/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';
import 'package:url_launcher/url_launcher.dart';

class SharedVoiceCallScreen extends StatefulWidget {
  const SharedVoiceCallScreen({
    required this.controller,
    this.phoneNumber,
    this.contactName,
    this.leadId,
    this.projectId,
    super.key,
  });
  final SharedVoiceCallController controller;
  final String? phoneNumber;
  final String? contactName;
  final String? leadId;
  final String? projectId;

  @override
  State<SharedVoiceCallScreen> createState() => _SharedVoiceCallScreenState();
}

class _SharedVoiceCallScreenState extends State<SharedVoiceCallScreen> {
  bool _busy = false;
  String? _notice;
  late String? _phoneNumber = widget.phoneNumber;
  late String? _contactName = widget.contactName;
  bool _loadingContact = false;

  @override
  void initState() {
    super.initState();
    if (widget.leadId != null || widget.projectId != null) {
      _loadingContact = true;
      unawaited(_loadContact());
    }
  }

  Future<void> _loadContact() async {
    final leadId = widget.leadId;
    final projectId = widget.projectId;
    if (leadId == null && projectId == null) return;
    try {
      final data = await widget.controller.read(
        leadId != null ? 'sale.lead.detail' : 'guest.project.technician',
        pathParameters: {'leadId': ?leadId, 'projectId': ?projectId},
      );
      final contact = WorkspaceData.asMap(data);
      if (!mounted) return;
      setState(() {
        _phoneNumber = WorkspaceData.firstValue(contact, const ['phone']);
        _contactName = WorkspaceData.firstValue(contact, const [
          'fullName',
          'displayName',
          'ownerName',
        ]);
      });
    } catch (error) {
      if (mounted) setState(() => _notice = error.toString());
    } finally {
      if (mounted) setState(() => _loadingContact = false);
    }
  }

  Future<void> _call() async {
    final phone = _phoneNumber?.trim() ?? '';
    if (phone.isEmpty) {
      setState(
        () => _notice = 'Không có số điện thoại trong dữ liệu được cấp.',
      );
      return;
    }
    setState(() {
      _busy = true;
      _notice = null;
    });
    final uri = Uri(scheme: 'tel', path: phone);
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (mounted && !opened) {
        setState(() => _notice = 'Thiết bị không mở được ứng dụng điện thoại.');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _notice = 'Không mở được ứng dụng điện thoại.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => MetaLiftPage(
    title: 'Cuộc gọi',
    subtitle: _contactName ?? 'Liên hệ qua ứng dụng điện thoại của thiết bị.',
    children: [
      WorkspaceHeroCard(
        eyebrow: 'Liên hệ khách hàng',
        title: _contactName ?? 'Người liên hệ',
        message:
            _phoneNumber ??
            (_loadingContact
                ? 'Đang tải số điện thoại…'
                : 'Chưa có số điện thoại'),
      ),
      const SizedBox(height: 12),
      MetaLiftCard(
        color: MetaLiftDesignTokens.obsidian,
        child: Column(
          children: [
            const CircleAvatar(
              radius: 36,
              backgroundColor: Color(0xFF3A3A3C),
              child: Icon(
                Icons.person_outline_rounded,
                color: Colors.white,
                size: 34,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Cuộc gọi qua thiết bị',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _phoneNumber ?? 'Ứng dụng sẽ mở trình gọi mặc định.',
              style: const TextStyle(color: Color(0xFFAEAEB2)),
            ),
            const SizedBox(height: 24),
            MetaLiftPrimaryButton(
              label: 'Gọi bằng điện thoại',
              icon: Icons.call_rounded,
              isBusy: _busy,
              onPressed: _phoneNumber == null || _phoneNumber!.isEmpty
                  ? null
                  : _call,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (final action in const [
                  'Tắt mic',
                  'Loa ngoài',
                  'Ghi chú',
                ]) ...[
                  const SizedBox(width: 7),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: null,
                      icon: const Icon(Icons.lock_outline_rounded, size: 13),
                      label: Text(
                        action,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFB9B9BE),
                        side: const BorderSide(color: Color(0xFF545458)),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      const MetaLiftNotice(
        title: 'VoIP và ghi âm chưa được tích hợp',
        message: 'Nút gọi mở trình điện thoại của thiết bị. Mic, loa và ghi chú trong ứng dụng đang bị khóa; Meta Lift chưa theo dõi trạng thái hoặc bản ghi cuộc gọi.',
        kind: MetaLiftStatusKind.warning,
        icon: Icons.mic_off_outlined,
      ),
      if (_notice != null) ...[
        const SizedBox(height: 12),
        MetaLiftNotice(title: 'Không thể gọi', message: _notice!),
      ],
    ],
  );
}

/// Chat dùng để ghi bằng chứng Sale; backend không chuyển phát tin trực tiếp.
