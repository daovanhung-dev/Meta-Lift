import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/admin/admin_models.dart';
import 'package:metalift_mobile/modules/admin/ai/controller.dart';
import 'package:metalift_mobile/modules/admin/shared/widgets.dart';

/// Trung tâm Trợ lý AI — phát hiện vận hành, yêu cầu chỉ thị và lịch sử phản hồi.
class AdminAiScreen extends StatefulWidget {
  /// Tạo tab Trợ lý AI.
  const AdminAiScreen({
    required this.controller,
    required this.session,
    this.focusRequestId,
    this.onLogout,
    super.key,
  });

  final AdminAiController controller;
  final AdminSessionModel session;
  final String? focusRequestId;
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
    unawaited(_load());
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
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _scrollToFocusedRequest() {
    if (widget.focusRequestId == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _focusedRequestKey.currentContext;
      if (!mounted || ctx == null) return;
      unawaited(
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.14,
          duration: MlMotion.resolveDuration(context, MlMotion.normal),
          curve: MlMotion.easeOut,
        ),
      );
    });
  }

  Future<void> _answerRequest(AdminAiInstructionRequestModel request) async {
    final content = await showMlGlassSheet<String>(
      context: context,
      title: 'Gửi chỉ thị cho AI',
      subtitle: 'Phản hồi của bạn sẽ được hệ thống ghi nhận và áp dụng.',
      builder: (_) => _InstructionSheet(request: request),
    );
    if (content == null || content.trim().isEmpty || !mounted) return;
    setState(() => _sendingRequestId = request.requestId);
    try {
      await widget.controller.issueAiInstruction(
        requestId: request.requestId,
        content: content,
      );
      if (mounted) {
        showMlToast(
          context,
          'Đã gửi chỉ thị cho AI.',
          kind: MlStatusKind.success,
        );
        await _load();
      }
    } catch (error) {
      if (mounted) {
        showMlToast(
          context,
          'Không thể gửi chỉ thị: $error',
          kind: MlStatusKind.error,
        );
      }
    } finally {
      if (mounted) setState(() => _sendingRequestId = null);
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
    final waitingCount = allRequests
        .where((request) => request.status == 'WAITING')
        .length;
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

    return MlPageScaffold(
      title: 'Trợ lý AI',
      subtitle: 'Giám sát phát hiện vận hành và gửi chỉ thị điều phối.',
      showBackButton: false,
      onRefresh: _load,
      actions: [
        MlIconChip(
          icon: Icons.refresh_rounded,
          tooltip: 'Làm mới',
          onPressed: _loading ? null : _load,
        ),
        MlIconChip(
          icon: Icons.notifications_none_rounded,
          tooltip: 'Thông báo',
          onPressed: () => openAdminNotifications(context),
        ),
        if (widget.onLogout != null)
          MlGlassMenuButton<String>(
            tooltip: 'Tài khoản',
            items: const [
              MlMenuItem(
                value: 'chat',
                label: 'Tin nhắn',
                icon: Icons.chat_bubble_outline_rounded,
              ),
              MlMenuItem(
                value: 'profile',
                label: 'Hồ sơ cá nhân',
                icon: Icons.person_outline_rounded,
              ),
              MlMenuItem(
                value: 'logout',
                label: 'Đăng xuất',
                icon: Icons.logout_rounded,
                destructive: true,
              ),
            ],
            onSelected: (value) {
              if (value == 'chat') context.push('/shared/chat');
              if (value == 'profile') context.go('/admin/profile');
              if (value == 'logout') widget.onLogout!();
            },
          ),
      ],
      children: [
        MlHeroCard(
          eyebrow: 'Trung tâm hỗ trợ AI',
          title: waitingCount > 0
              ? '$waitingCount yêu cầu cần chỉ thị'
              : 'Mọi yêu cầu AI đã được xử lý',
          subtitle:
              '${findings.length} phát hiện đã ghi nhận • ${allHistory.length} chỉ thị đã gửi.',
          trailing: MlStatusBadge(
            label: '$waitingCount chờ',
            kind: waitingCount > 0
                ? MlStatusKind.warning
                : MlStatusKind.success,
          ),
        ),
        const SizedBox(height: MlSpacing.md),
        MlSegmentedControl<String>(
          options: const [
            MlSegmentOption(value: 'Tất cả', label: 'Tất cả'),
            MlSegmentOption(value: 'Chờ chỉ thị', label: 'Chờ chỉ thị'),
            MlSegmentOption(value: 'Đã gửi chỉ thị', label: 'Đã gửi'),
          ],
          selected: _statusFilter,
          onChanged: (value) => setState(() => _statusFilter = value),
        ),
        if (_loading && data == null) ...[
          const SizedBox(height: MlSpacing.lg),
          const MlLoadingState(label: 'Đang tải dữ liệu AI…'),
        ] else if (_error != null && data == null) ...[
          const SizedBox(height: MlSpacing.lg),
          MlErrorState(message: _error!, onRetry: _load),
        ] else ...[
          const SizedBox(height: MlSpacing.xl),
          MlSectionHeader(
            'Yêu cầu chờ chỉ thị',
            trailingText: '${requests.length} yêu cầu',
          ),
          if (requests.isEmpty)
            const MlEmptyState(
              title: 'Không có yêu cầu chờ',
              message: 'Khi AI cần hướng dẫn nghiệp vụ từ Admin, mục đó sẽ hiện tại đây.',
              icon: Icons.auto_awesome_outlined,
            )
          else
            for (final request in requests) ...[
              _AiRequestCard(
                key: request.requestId == widget.focusRequestId
                    ? _focusedRequestKey
                    : null,
                request: request,
                focused: request.requestId == widget.focusRequestId,
                isSending: _sendingRequestId == request.requestId,
                onAnswer: () => _answerRequest(request),
              ),
              const SizedBox(height: MlSpacing.sm),
            ],
          const SizedBox(height: MlSpacing.xl),
          MlSectionHeader(
            'Phát hiện đã ghi nhận',
            trailingText: '${findings.length} mục',
          ),
          if (findings.isEmpty)
            const MlEmptyState(
              title: 'Chưa có phát hiện mới',
              message:
                  'Các phân tích từ hội thoại và dự án sẽ xuất hiện tại đây.',
              icon: Icons.insights_outlined,
            )
          else
            for (final finding in findings) ...[
              _AiFindingCard(finding: finding),
              const SizedBox(height: MlSpacing.sm),
            ],
          const SizedBox(height: MlSpacing.xl),
          MlSectionHeader(
            'Chỉ thị đã gửi gần đây',
            trailingText: '${instructionHistory.length} mục',
          ),
          if (instructionHistory.isEmpty)
            const MlEmptyState(
              title: 'Chưa có chỉ thị nào',
              message: 'Các phản hồi Admin đã gửi cho AI sẽ lưu tại đây.',
              icon: Icons.history_rounded,
            )
          else
            for (final request in instructionHistory) ...[
              _InstructionHistoryCard(
                key: request.requestId == widget.focusRequestId
                    ? _focusedRequestKey
                    : null,
                request: request,
              ),
              const SizedBox(height: MlSpacing.sm),
            ],
        ],
        if (_error != null && data != null) ...[
          const SizedBox(height: MlSpacing.md),
          MlBanner(
            message: 'Làm mới thất bại: $_error',
            kind: MlStatusKind.error,
          ),
        ],
      ],
    );
  }
}

class _AiRequestCard extends StatelessWidget {
  const _AiRequestCard({
    required this.request,
    required this.focused,
    required this.isSending,
    required this.onAnswer,
    super.key,
  });

  final AdminAiInstructionRequestModel request;
  final bool focused;
  final bool isSending;
  final VoidCallback onAnswer;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    return MlCard(
      backgroundColor: focused
          ? Color.alphaBlend(colors.goldSoft, colors.surface)
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'AI cần hướng dẫn',
                  style: theme.typography.headline.copyWith(
                    color: colors.label,
                  ),
                ),
              ),
              const MlStatusBadge(
                label: 'Đang chờ',
                kind: MlStatusKind.warning,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            request.question,
            style: theme.typography.subhead.copyWith(color: colors.label),
          ),
          if (request.finding.summary.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Phát hiện liên quan: ${request.finding.summary}',
              style: theme.typography.caption1.copyWith(
                color: colors.secondaryLabel,
              ),
            ),
          ],
          const SizedBox(height: MlSpacing.md),
          MlButton(
            label: 'Gửi chỉ thị',
            icon: Icons.reply_rounded,
            isBusy: isSending,
            expand: true,
            onPressed: onAnswer,
          ),
        ],
      ),
    );
  }
}

class _AiFindingCard extends StatelessWidget {
  const _AiFindingCard({required this.finding});

  final AdminAiFindingModel finding;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    return MlCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome_outlined, color: colors.gold, size: 19),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  finding.subjectType.isEmpty
                      ? 'Phát hiện AI'
                      : finding.subjectType,
                  style: theme.typography.subheadEmphasized.copyWith(
                    color: colors.label,
                  ),
                ),
              ),
              if (finding.requiresInstruction)
                const MlStatusBadge(
                  label: 'Cần chỉ thị',
                  kind: MlStatusKind.warning,
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            finding.summary,
            style: theme.typography.footnote.copyWith(color: colors.label),
          ),
          const SizedBox(height: 6),
          Text(
            adminFormatDate(finding.detectedAt),
            style: theme.typography.caption2.tabular.copyWith(
              color: colors.tertiaryLabel,
            ),
          ),
        ],
      ),
    );
  }
}

class _InstructionSheet extends StatefulWidget {
  const _InstructionSheet({required this.request});

  final AdminAiInstructionRequestModel request;

  @override
  State<_InstructionSheet> createState() => _InstructionSheetState();
}

class _InstructionSheetState extends State<_InstructionSheet> {
  final _contentController = TextEditingController();
  String? _validationMessage;

  @override
  void dispose() {
    _contentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MlBanner(
          title: 'Câu hỏi từ AI',
          message: widget.request.question,
          kind: MlStatusKind.info,
          icon: Icons.auto_awesome_outlined,
        ),
        const SizedBox(height: MlSpacing.md),
        MlTextField(
          controller: _contentController,
          label: 'Nội dung chỉ thị *',
          hint: 'Nhập hướng dẫn xử lý để AI áp dụng.',
          minLines: 3,
          maxLines: 6,
          onChanged: (_) {
            if (_validationMessage != null) {
              setState(() => _validationMessage = null);
            }
          },
        ),
        if (_validationMessage != null) ...[
          const SizedBox(height: 6),
          Text(
            _validationMessage!,
            style: context.ml.typography.caption1.copyWith(
              color: context.ml.colors.error,
            ),
          ),
        ],
        const SizedBox(height: MlSpacing.lg),
        Row(
          children: [
            Expanded(
              child: MlButton(
                label: 'Hủy',
                variant: MlButtonVariant.secondary,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: MlButton(
                label: 'Gửi chỉ thị',
                icon: Icons.send_rounded,
                onPressed: () {
                  final content = _contentController.text.trim();
                  if (content.isEmpty) {
                    setState(
                      () => _validationMessage = 'Hãy nhập nội dung chỉ thị.',
                    );
                    return;
                  }
                  Navigator.of(context).pop(content);
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _InstructionHistoryCard extends StatelessWidget {
  const _InstructionHistoryCard({required this.request, super.key});

  final AdminAiInstructionRequestModel request;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    return MlCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.task_alt_rounded, color: colors.success, size: 19),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Chỉ thị đã gửi',
                  style: theme.typography.subheadEmphasized.copyWith(
                    color: colors.label,
                  ),
                ),
              ),
              Text(
                adminFormatDate(
                  request.instructionIssuedAt ?? request.requestedAt,
                ),
                style: theme.typography.caption2.tabular.copyWith(
                  color: colors.tertiaryLabel,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            request.instructionContent ?? 'Đã ghi nhận phản hồi chỉ thị.',
            style: theme.typography.footnote.copyWith(color: colors.label),
          ),
          if (request.finding.summary.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              request.finding.summary,
              style: theme.typography.caption1.copyWith(
                color: colors.secondaryLabel,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
