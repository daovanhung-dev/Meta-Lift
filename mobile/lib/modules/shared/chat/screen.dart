import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:uuid/uuid.dart';

import 'controller.dart';

/// Màn Tin nhắn chuẩn Apple Messages — bong bóng đặc tách lớp và thanh soạn thảo Liquid Glass.
class SharedChatScreen extends StatefulWidget {
  /// Tạo màn tin nhắn cho tài khoản nội bộ hoặc khách dùng mã mời.
  const SharedChatScreen({
    required this.controller,
    this.guest = false,
    this.leadId,
    this.projectId,
    this.customerMode = false,
    this.customerName,
    super.key,
  });

  final SharedChatController controller;
  final bool guest;
  final bool customerMode;
  final String? leadId;
  final String? projectId;
  final String? customerName;

  @override
  State<SharedChatScreen> createState() => _ChatState();
}

class _ChatState extends State<SharedChatScreen> {
  final input = TextEditingController();
  Timer? timer;
  String? code;
  String? lead;
  String? peer;
  String? error;
  String? title;
  String? invite;
  String? clientId;
  bool loading = false;
  bool sending = false;
  bool more = false;
  bool guestInviteVerified = false;
  List<Map<String, dynamic>> rows = [];

  bool get opened =>
      widget.guest ? code != null && guestInviteVerified : lead != null;

  @override
  void initState() {
    super.initState();
    if (!widget.guest) unawaited(load());
    timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (opened) unawaited(load());
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    input.dispose();
    super.dispose();
  }

  Future<void> load({bool older = false}) async {
    if (loading) return;
    final verifyingGuestInvite =
        widget.guest && code != null && !guestInviteVerified;
    setState(() => loading = true);
    try {
      final data = await widget.controller.request(
        code != null
            ? 'chat.guest'
            : opened
            ? 'chat.history'
            : 'chat.threads',
        code: code,
        lead: lead,
        peer: peer,
        before: older ? rows.last['id'] as int : null,
      );
      if (!mounted) return;
      final list = (data is Map ? data['messages'] : data) as List;
      final items = list.cast<Map<String, dynamic>>();
      setState(() {
        if (verifyingGuestInvite) guestInviteVerified = true;
        if (data is Map) title = data['name'].toString();
        if (!opened) {
          rows = items
              .where(
                (row) =>
                    (widget.projectId == null ||
                        row['projectId'] == widget.projectId) &&
                    (widget.leadId == null || row['leadId'] == widget.leadId),
              )
              .toList();
        } else {
          if (older || rows.isEmpty) more = items.length == 50;
          final ids = items.map((e) => e['id']).toSet();
          rows = older
              ? [...rows, ...items]
              : [...items, ...rows.where((e) => !ids.contains(e['id']))];
        }
        error = null;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          error = e.toString();
          if (verifyingGuestInvite) {
            input.text = code!;
            code = null;
          }
        });
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> send() async {
    if (sending ||
        input.text.trim().isEmpty ||
        (widget.guest && !guestInviteVerified)) {
      return;
    }
    setState(() => sending = true);
    clientId ??= const Uuid().v4();
    try {
      await widget.controller.request(
        code == null ? 'chat.send' : 'chat.guest.send',
        code: code,
        lead: lead,
        body: {
          'clientId': clientId,
          'recipientId': peer,
          'text': input.text.trim(),
        },
      );
      if (!mounted) return;
      input.clear();
      clientId = null;
      await load();
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> issue(bool revoke) async {
    try {
      final result = await widget.controller.request(
        'chat.invite',
        lead: lead,
        revoke: revoke,
      ) as Map;
      if (mounted) {
        setState(() {
          invite = result['code'] as String?;
          error = revoke ? 'Đã thu hồi mã.' : null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;

    if (!opened && widget.guest) {
      return MlPageScaffold(
        title: 'Tin nhắn khách mời',
        subtitle: 'Nhập mã mời từ nhân viên kinh doanh Meta Lift để bắt đầu trao đổi.',
        maxWidth: 460,
        children: [
          MlCard(
            radius: MlShapes.radiusPanel,
            padding: const EdgeInsets.all(MlSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: colors.accentSoft,
                      borderRadius: MlShapes.panelRadius,
                    ),
                    child: Icon(
                      Icons.mark_chat_unread_rounded,
                      color: colors.accent,
                      size: 28,
                    ),
                  ),
                ),
                const SizedBox(height: MlSpacing.lg),
                if (error != null) ...[
                  MlBanner(message: error!, kind: MlStatusKind.error),
                  const SizedBox(height: MlSpacing.md),
                ],
                MlTextField(
                  controller: input,
                  label: 'Mã mời từ Sale',
                  hint: 'Nhập mã mời gồm chữ và số',
                  prefixIcon: Icons.key_rounded,
                  enabled: !loading,
                  autocorrect: false,
                  enableSuggestions: false,
                  textInputAction: TextInputAction.done,
                  onChanged: (_) {
                    if (error != null) setState(() => error = null);
                  },
                  onFieldSubmitted: (_) {
                    if (loading) return;
                    if (input.text.trim().isEmpty) {
                      setState(() => error = 'Vui lòng nhập mã mời.');
                      return;
                    }
                    setState(() {
                      code = input.text.trim();
                      input.clear();
                      error = null;
                    });
                    unawaited(load());
                  },
                ),
                const SizedBox(height: MlSpacing.lg),
                MlButton(
                  label: 'Mở trò chuyện',
                  icon: Icons.arrow_forward_rounded,
                  isBusy: loading,
                  expand: true,
                  onPressed: () {
                    if (input.text.trim().isEmpty) {
                      setState(() => error = 'Vui lòng nhập mã mời.');
                      return;
                    }
                    setState(() {
                      code = input.text.trim();
                      input.clear();
                      error = null;
                    });
                    unawaited(load());
                  },
                ),
              ],
            ),
          ),
        ],
      );
    }

    if (!opened) {
      return MlPageScaffold(
        title: title ?? 'Tin nhắn',
        subtitle: 'Chọn hội thoại với khách hàng, Sale hoặc Kỹ thuật.',
        onRefresh: load,
        actions: [
          MlIconChip(
            icon: Icons.refresh_rounded,
            tooltip: 'Làm mới',
            onPressed: loading ? null : load,
          ),
        ],
        children: [
          if (error != null) ...[
            MlBanner(message: error!, kind: MlStatusKind.error),
            const SizedBox(height: MlSpacing.md),
          ],
          if (loading && rows.isEmpty)
            const MlLoadingState(label: 'Đang tải danh sách hội thoại…')
          else if (rows.isEmpty)
            const MlEmptyState(
              title: 'Chưa có hội thoại',
              message: 'Các cuộc trao đổi với khách hàng và đồng nghiệp sẽ hiển thị tại đây.',
              icon: Icons.chat_bubble_outline_rounded,
            )
          else
            for (final row in rows) ...[
              MlSectionHeader(row['name'].toString()),
              MlInsetGroup(
                children: [
                  for (final person in row['peers'] as List)
                    MlListRow(
                      title: person['displayName'].toString(),
                      subtitle: _peerRoleLabel(person['role']),
                      leading: MlAvatar(
                        initials: MlAvatar.initialsFrom(
                          person['displayName'].toString(),
                        ),
                        size: 38,
                      ),
                      onTap: () {
                        setState(() {
                          lead = row['leadId'].toString();
                          peer = person['id']?.toString();
                          title = person['displayName'].toString();
                          rows = [];
                        });
                        unawaited(load());
                      },
                    ),
                ],
              ),
              const SizedBox(height: MlSpacing.lg),
            ],
        ],
      );
    }

    // Active Conversation — Apple Messages layout with floating glass header & composer.
    final topSafe = MediaQuery.paddingOf(context).top;
    final bottomSafe = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      backgroundColor: colors.ground,
      body: MlAmbientGround(
        child: Stack(
          children: [
            Column(
              children: [
                SizedBox(height: topSafe + MlSpacing.toolbarHeight + 12),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: MlBanner(message: error!, kind: MlStatusKind.error),
                  ),
                if (lead != null && peer == null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: MlCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              MlButton(
                                label: 'Tạo mã mời 7 ngày',
                                icon: Icons.link_rounded,
                                variant: MlButtonVariant.tonal,
                                size: MlButtonSize.compact,
                                onPressed: () => issue(false),
                              ),
                              MlButton(
                                label: 'Thu hồi mã',
                                icon: Icons.link_off_rounded,
                                variant: MlButtonVariant.destructive,
                                size: MlButtonSize.compact,
                                onPressed: () => issue(true),
                              ),
                            ],
                          ),
                          if (invite != null) ...[
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: SelectableText(
                                    invite!,
                                    style: theme.typography.mono.copyWith(
                                      color: colors.accent,
                                    ),
                                  ),
                                ),
                                MlIconChip(
                                  icon: Icons.copy_rounded,
                                  tooltip: 'Sao chép mã mời',
                                  useGlass: false,
                                  onPressed: () {
                                    Clipboard.setData(
                                      ClipboardData(text: invite!),
                                    );
                                    showMlToast(
                                      context,
                                      'Đã sao chép mã mời.',
                                      kind: MlStatusKind.success,
                                    );
                                  },
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                Expanded(
                  child: ListView.builder(
                    reverse: true,
                    padding: EdgeInsets.fromLTRB(14, 8, 14, 96 + bottomSafe),
                    itemCount: rows.length + (more ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == rows.length) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: MlButton(
                              label: 'Xem tin trước',
                              variant: MlButtonVariant.ghost,
                              size: MlButtonSize.compact,
                              onPressed: () => load(older: true),
                            ),
                          ),
                        );
                      }
                      final row = rows[index];
                      final mine = row['mine'] == true;
                      return _ChatBubble(
                        body: row['body'].toString(),
                        mine: mine,
                        read: row['readAt'] != null,
                      );
                    },
                  ),
                ),
              ],
            ),
            // Floating Liquid Glass Top Header
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(14, topSafe + 6, 14, 0),
                    child: BackdropGroup(
                      child: Row(
                        children: [
                          MlIconChip(
                            icon: Icons.chevron_left_rounded,
                            tooltip: 'Quay lại',
                            useBackdropGroup: true,
                            onPressed: () {
                              if (!widget.guest && opened) {
                                setState(() {
                                  lead = null;
                                  peer = null;
                                  title = null;
                                  rows = [];
                                });
                                unawaited(load());
                              } else {
                                Navigator.of(context).maybePop();
                              }
                            },
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Center(
                              child: MlGlassSurface(
                                borderRadius: MlShapes.pillRadius,
                                useBackdropGroup: true,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 9,
                                ),
                                child: Text(
                                  title ?? 'Tin nhắn',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.typography.subheadEmphasized
                                      .copyWith(color: colors.label),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          if (!widget.guest)
                            MlIconChip(
                              icon: Icons.refresh_rounded,
                              tooltip: 'Làm mới',
                              useBackdropGroup: true,
                              onPressed: loading ? null : load,
                            )
                          else
                            const SizedBox(width: 44),
                        ],
                      ),
                    ),
                  ),
                  const MlScrollEdgeEffect(
                    alignment: Alignment.topCenter,
                    height: 16,
                  ),
                ],
              ),
            ),
            // Floating Liquid Glass Composer Bar
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const MlScrollEdgeEffect(
                    alignment: Alignment.bottomCenter,
                    height: 18,
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(12, 0, 12, bottomSafe + 10),
                    child: MlGlassSurface(
                      variant: MlGlassVariant.text,
                      borderRadius: MlShapes.panelRadius,
                      padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: TextField(
                              controller: input,
                              enabled: !sending,
                              onChanged: (_) => clientId = null,
                              maxLength: 4000,
                              minLines: 1,
                              maxLines: 4,
                              style: theme.typography.subhead.copyWith(
                                color: colors.label,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Nhập tin nhắn',
                                counterText: '',
                                filled: true,
                                fillColor: colors.surface,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                border: const OutlineInputBorder(
                                  borderRadius: MlShapes.pillRadius,
                                  borderSide: BorderSide.none,
                                ),
                                enabledBorder: const OutlineInputBorder(
                                  borderRadius: MlShapes.pillRadius,
                                  borderSide: BorderSide.none,
                                ),
                                focusedBorder: const OutlineInputBorder(
                                  borderRadius: MlShapes.pillRadius,
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          MlIconChip(
                            icon: Icons.arrow_upward_rounded,
                            tooltip: 'Gửi tin nhắn',
                            useGlass: false,
                            tinted: true,
                            onPressed: sending ? null : send,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _peerRoleLabel(Object? role) => switch (role) {
    'GUEST' => 'Khách mời',
    'CUSTOMER' => 'Khách hàng',
    'TECHNICIAN' => 'Kỹ thuật',
    'SALE' => 'Sale',
    _ => 'Admin',
  };
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({
    required this.body,
    required this.mine,
    required this.read,
  });

  final String body;
  final bool mine;
  final bool read;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: mine ? colors.accent : colors.surface,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(mine ? 18 : 6),
              bottomRight: Radius.circular(mine ? 6 : 18),
            ),
            boxShadow: [
              BoxShadow(
                color: colors.cardShadowColor,
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                body,
                style: theme.typography.subhead.copyWith(
                  color: mine ? colors.onAccent : colors.label,
                ),
              ),
              if (mine) ...[
                const SizedBox(height: 3),
                Text(
                  read ? 'Đã đọc' : 'Đã gửi',
                  style: theme.typography.caption2.copyWith(
                    color: colors.onAccent.withValues(alpha: 0.78),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
