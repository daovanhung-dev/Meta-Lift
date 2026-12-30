import 'dart:async';

import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/shared/voice_call/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:url_launcher/url_launcher.dart';

/// Màn thực hiện cuộc gọi qua trình quay số thiết bị theo phong cách Apple Contacts.
class SharedVoiceCallScreen extends StatefulWidget {
  /// Tạo màn gọi điện cho một số điện thoại, Lead hoặc Kỹ thuật của dự án.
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
      setState(() => _notice = 'Chưa có số điện thoại cho người liên hệ này.');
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
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final displayName = _contactName?.trim().isNotEmpty == true
        ? _contactName!
        : 'Người liên hệ';

    return MlPageScaffold(
      title: 'Cuộc gọi',
      subtitle: 'Kết nối qua ứng dụng điện thoại trên thiết bị.',
      maxWidth: 480,
      children: [
        MlCard(
          radius: MlShapes.radiusPanel,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
          child: Column(
            children: [
              MlAvatar(
                initials: MlAvatar.initialsFrom(displayName),
                size: 76,
                backgroundColor: colors.elevatedHero,
                foregroundColor: colors.gold,
              ),
              const SizedBox(height: MlSpacing.lg),
              Text(
                displayName,
                textAlign: TextAlign.center,
                style: theme.typography.title2Emphasized.copyWith(
                  color: colors.label,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _loadingContact
                    ? 'Đang tải số điện thoại…'
                    : (_phoneNumber?.isNotEmpty == true
                          ? _phoneNumber!
                          : 'Chưa có số điện thoại'),
                style: theme.typography.callout.tabular.copyWith(
                  color: colors.secondaryLabel,
                ),
              ),
              const SizedBox(height: MlSpacing.xl),
              MlButton(
                label: 'Gọi bằng điện thoại',
                icon: Icons.call_rounded,
                size: MlButtonSize.large,
                isBusy: _busy,
                expand: true,
                onPressed: _phoneNumber == null || _phoneNumber!.isEmpty
                    ? null
                    : _call,
              ),
            ],
          ),
        ),
        const SizedBox(height: MlSpacing.md),
        const MlBanner(
          title: 'Gọi qua trình quay số thiết bị',
          message:
              'Cuộc gọi được chuyển sang trình điện thoại mặc định. Sau khi gọi xong, bạn có thể lưu lại ghi chú trao đổi trong hồ sơ khách hàng.',
          kind: MlStatusKind.info,
          icon: Icons.phone_forwarded_rounded,
        ),
        if (_notice != null) ...[
          const SizedBox(height: MlSpacing.md),
          MlBanner(
            title: 'Không thể thực hiện cuộc gọi',
            message: _notice!,
            kind: MlStatusKind.warning,
          ),
        ],
      ],
    );
  }
}
