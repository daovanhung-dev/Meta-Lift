import 'dart:async';

import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/admin/admin_models.dart';
import 'package:metalift_mobile/modules/admin/ai/controller.dart';
import 'package:metalift_mobile/modules/admin/shared/widgets.dart';

/// Trung tâm Trợ lý AI — chat chỉ đọc database, phát hiện vận hành và chỉ thị.
class AdminAiScreen extends StatefulWidget {
  /// Tạo tab Trợ lý AI.
  const AdminAiScreen({
    required this.controller,
    required this.session,
    this.focusRequestId,
    this.focusSessionId,
    this.onLogout,
    super.key,
  });

  final AdminAiController controller;
  final AdminSessionModel session;
  final String? focusRequestId;
  final String? focusSessionId;
  final VoidCallback? onLogout;

  @override
  State<AdminAiScreen> createState() => _AdminAiScreenState();
}

enum _AiMode { chat, directives }

class _AdminAiScreenState extends State<AdminAiScreen> {
  static const _quickPrompts = <String>[
    'Tổng quan hệ thống hôm nay',
    'Khách tự đăng ký và Lead mới',
    'Lịch bảo trì nào đang quá hạn?',
    'Tiến độ các dự án hiện tại',
    'Hiệu suất chăm sóc của Sale',
  ];

  final _chatInput = TextEditingController();
  late _AiMode _mode = widget.focusRequestId != null
      ? _AiMode.directives
      : _AiMode.chat;

  AdminAiPageData? _data;
  String? _error;
  String? _sendingRequestId;
  String _statusFilter = 'Tất cả';
  bool _loading = true;
  final GlobalKey _focusedRequestKey = GlobalKey();

  List<AdminAiChatSessionModel> _sessions = const [];
  List<AdminAiChatMessageModel> _messages = const [];
  String? _activeSessionId;
  String? _chatError;
  String? _notifyingMessageId;
  bool _chatLoading = false;
  bool _chatSending = false;

  @override
  void initState() {
    super.initState();
    _activeSessionId = widget.focusSessionId;
    unawaited(_load());
    unawaited(_loadChatSessions(initialSessionId: widget.focusSessionId));
  }

  @override
  void didUpdateWidget(covariant AdminAiScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.focusSessionId != null &&
        widget.focusSessionId != oldWidget.focusSessionId) {
      setState(() => _mode = _AiMode.chat);
      unawaited(_selectSession(widget.focusSessionId!));
    } else if (widget.focusRequestId != null &&
        widget.focusRequestId != oldWidget.focusRequestId) {
      setState(() => _mode = _AiMode.directives);
      _scrollToFocusedRequest();
    }
  }

  @override
  void dispose() {
    _chatInput.dispose();
    super.dispose();
  }

  Future<void> _loadChatSessions({String? initialSessionId}) async {
    setState(() {
      _chatLoading = true;
      _chatError = null;
    });
    try {
      final sessions = await widget.controller.loadChatSessions();
      if (!mounted) return;
      setState(() => _sessions = sessions);
      final targetId = initialSessionId?.isNotEmpty == true
          ? initialSessionId
          : _activeSessionId;
      if (targetId != null && targetId.isNotEmpty) {
        await _selectSession(targetId);
      }
    } catch (error) {
      if (mounted) setState(() => _chatError = error.toString());
    } finally {
      if (mounted) setState(() => _chatLoading = false);
    }
  }

  Future<void> _selectSession(String sessionId) async {
    setState(() {
      _activeSessionId = sessionId;
      _chatLoading = true;
      _chatError = null;
    });
    try {
      final messages = await widget.controller.loadChatMessages(sessionId);
      if (!mounted) return;
      setState(() => _messages = messages);
    } catch (error) {
      if (mounted) setState(() => _chatError = error.toString());
    } finally {
      if (mounted) setState(() => _chatLoading = false);
    }
  }

  void _startNewChat() {
    setState(() {
      _activeSessionId = null;
      _messages = const [];
      _chatError = null;
    });
  }

  Future<void> _sendMessage([String? preset]) async {
    final text = (preset ?? _chatInput.text).trim();
    if (text.isEmpty || _chatSending) return;
    if (preset == null) _chatInput.clear();
    setState(() {
      _chatSending = true;
      _chatError = null;
    });
    try {
      final result = await widget.controller.sendChatMessage(
        message: text,
        sessionId: _activeSessionId,
      );
      if (!mounted) return;
      setState(() {
        _activeSessionId = result.sessionId;
        _messages = [..._messages, result.userMessage, result.assistantMessage];
      });
      if (result.notifiedAdminsCount > 0) {
        showMlToast(
          context,
          'AI phát hiện cảnh báo và đã gửi thông báo tới ${result.notifiedAdminsCount} Admin.',
          kind: MlStatusKind.warning,
        );
      }
      final updatedSessions = await widget.controller.loadChatSessions();
      if (mounted) setState(() => _sessions = updatedSessions);
    } catch (error) {
      if (mounted) {
        setState(() => _chatError = error.toString());
      }
    } finally {
      if (mounted) setState(() => _chatSending = false);
    }
  }

  Future<void> _notifyMessage(AdminAiChatMessageModel msg) async {
    if (_notifyingMessageId != null || msg.notifiedAdmins) return;
    setState(() => _notifyingMessageId = msg.messageId);
    try {
      final recipients = await widget.controller.notifyChatMessage(
        msg.messageId,
      );
      if (!mounted) return;
      setState(() {
        _messages = _messages
            .map(
              (item) => item.messageId == msg.messageId
                  ? AdminAiChatMessageModel(
                      messageId: item.messageId,
                      sessionId: item.sessionId,
                      sender: item.sender,
                      content: item.content,
                      dataSources: item.dataSources,
                      alerts: item.alerts,
                      notifiedAdmins: true,
                      createdAt: item.createdAt,
                    )
                  : item,
            )
            .toList(growable: false);
      });
      showMlToast(
        context,
        'Đã gửi báo cáo AI vào thông báo ($recipients Admin).',
        kind: MlStatusKind.success,
      );
    } catch (error) {
      if (mounted) {
        showMlToast(
          context,
          'Không gửi được thông báo: $error',
          kind: MlStatusKind.error,
        );
      }
    } finally {
      if (mounted) setState(() => _notifyingMessageId = null);
    }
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
      subtitle: 'Hỏi đáp chỉ đọc dữ liệu hệ thống và gửi báo cáo cho Admin.',
      showBackButton: false,
      onRefresh: () async {
        await Future.wait([
          _load(),
          _loadChatSessions(initialSessionId: _activeSessionId),
        ]);
      },
      actions: [
        if (_mode == _AiMode.chat)
          MlIconChip(
            icon: Icons.add_comment_outlined,
            tooltip: 'Cuộc trò chuyện mới',
            onPressed: _chatSending ? null : _startNewChat,
          ),
        MlIconChip(
          icon: Icons.refresh_rounded,
          tooltip: 'Làm mới',
          onPressed: _loading
              ? null
              : () {
                  unawaited(_load());
                  unawaited(
                    _loadChatSessions(initialSessionId: _activeSessionId),
                  );
                },
        ),
      ],
      stickyBottom: _mode == _AiMode.chat ? _buildChatComposer(context) : null,
      children: [
        MlSegmentedControl<_AiMode>(
          options: [
            const MlSegmentOption(value: _AiMode.chat, label: 'Chat với AI'),
            MlSegmentOption(
              value: _AiMode.directives,
              label: waitingCount > 0
                  ? 'Chỉ thị ($waitingCount)'
                  : 'Phát hiện & Chỉ thị',
            ),
          ],
          selected: _mode,
          onChanged: (value) => setState(() => _mode = value),
        ),
        const SizedBox(height: MlSpacing.md),
        if (_mode == _AiMode.chat)
          ..._buildChatView(context)
        else ...[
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
      ],
    );
  }

  List<Widget> _buildChatView(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    return [
      const MlBanner(
        message: 'Chế độ chỉ đọc: AI chỉ truy vấn số liệu tổng hợp an toàn từ database, không chỉnh sửa dữ liệu hay đọc mật khẩu/token.',
        kind: MlStatusKind.info,
      ),
      if (_sessions.isNotEmpty) ...[
        const SizedBox(height: MlSpacing.md),
        const MlSectionHeader('Phiên gần đây'),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: MlSpacing.sm),
                child: MlButton(
                  label: 'Phiên mới',
                  icon: Icons.add_rounded,
                  variant: _activeSessionId == null
                      ? MlButtonVariant.primary
                      : MlButtonVariant.secondary,
                  size: MlButtonSize.compact,
                  onPressed: _chatSending ? null : _startNewChat,
                ),
              ),
              for (final session in _sessions.take(8))
                Padding(
                  padding: const EdgeInsets.only(right: MlSpacing.sm),
                  child: MlButton(
                    label: session.title.length > 22
                        ? '${session.title.substring(0, 22)}…'
                        : session.title,
                    variant: session.sessionId == _activeSessionId
                        ? MlButtonVariant.tonal
                        : MlButtonVariant.secondary,
                    size: MlButtonSize.compact,
                    onPressed: _chatSending
                        ? null
                        : () => unawaited(_selectSession(session.sessionId)),
                  ),
                ),
            ],
          ),
        ),
      ],
      if (_chatError != null) ...[
        const SizedBox(height: MlSpacing.md),
        MlBanner(message: _chatError!, kind: MlStatusKind.error),
      ],
      const SizedBox(height: MlSpacing.md),
      if (_chatLoading && _messages.isEmpty)
        const MlLoadingState(label: 'Đang tải hội thoại AI…')
      else if (_messages.isEmpty) ...[
        MlCard(
          padding: const EdgeInsets.all(MlSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.auto_awesome_rounded,
                    color: colors.gold,
                    size: 22,
                  ),
                  const SizedBox(width: MlSpacing.sm),
                  Expanded(
                    child: Text(
                      'Dạ chào Sếp, em là Trợ lý AI Meta Lift',
                      style: theme.typography.headline.copyWith(
                        color: colors.label,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: MlSpacing.xs),
              Text(
                'Dạ Sếp cần em kiểm tra số liệu hay hỗ trợ việc gì hôm nay ạ? '
                'Sếp cứ chọn gợi ý bên dưới hoặc nhắn trực tiếp cho em nhé!',
                style: theme.typography.footnote.copyWith(
                  color: colors.secondaryLabel,
                ),
              ),
              const SizedBox(height: MlSpacing.md),
              Wrap(
                spacing: MlSpacing.sm,
                runSpacing: MlSpacing.sm,
                children: [
                  for (final prompt in _quickPrompts)
                    MlButton(
                      label: prompt,
                      variant: MlButtonVariant.tonal,
                      size: MlButtonSize.compact,
                      onPressed: _chatSending
                          ? null
                          : () => unawaited(_sendMessage(prompt)),
                    ),
                ],
              ),
            ],
          ),
        ),
      ] else ...[
        for (final msg in _messages) ...[
          _AiChatBubble(
            message: msg,
            isNotifying: _notifyingMessageId == msg.messageId,
            onNotify: () => unawaited(_notifyMessage(msg)),
          ),
          const SizedBox(height: MlSpacing.sm),
        ],
        if (_chatSending)
          const MlLoadingState(
            label: 'Dạ Sếp chờ em một chút, em đang tổng hợp báo cáo ngay ạ…',
          ),
      ],
      const SizedBox(height: 84),
    ];
  }

  Widget _buildChatComposer(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: TextField(
            controller: _chatInput,
            enabled: !_chatSending,
            minLines: 1,
            maxLines: 4,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => unawaited(_sendMessage()),
            style: theme.typography.subhead.copyWith(color: colors.label),
            decoration: InputDecoration(
              hintText: 'Dạ Sếp muốn hỏi về Lead, dự án, bảo trì…',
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
          icon: _chatSending
              ? Icons.hourglass_top_rounded
              : Icons.arrow_upward_rounded,
          tooltip: 'Gửi câu hỏi',
          useGlass: false,
          tinted: true,
          onPressed: _chatSending ? null : () => unawaited(_sendMessage()),
        ),
      ],
    );
  }
}

class _AiChatBubble extends StatelessWidget {
  const _AiChatBubble({
    required this.message,
    required this.isNotifying,
    required this.onNotify,
  });

  final AdminAiChatMessageModel message;
  final bool isNotifying;
  final VoidCallback onNotify;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final isAi = message.isAssistant;
    return Align(
      alignment: isAi ? Alignment.centerLeft : Alignment.centerRight,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: MlCard(
          backgroundColor: isAi ? colors.surface : colors.accent,
          padding: const EdgeInsets.all(MlSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isAi) ...[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 16,
                      color: colors.gold,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Trợ lý AI',
                      style: theme.typography.caption1Emphasized.copyWith(
                        color: colors.secondaryLabel,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
              ],
              Text(
                message.content,
                style: theme.typography.body.copyWith(
                  color: isAi ? colors.label : colors.onAccent,
                ),
              ),
              if (isAi && message.alerts.isNotEmpty) ...[
                const SizedBox(height: MlSpacing.sm),
                MlBanner(
                  message: message.alerts
                      .map((alert) => '${alert.label}: ${alert.count}')
                      .join(' • '),
                  kind: message.alerts.any((a) => a.severity == 'error')
                      ? MlStatusKind.error
                      : MlStatusKind.warning,
                ),
              ],
              if (isAi && message.dataSources.isNotEmpty) ...[
                const SizedBox(height: MlSpacing.sm),
                Text(
                  'Nguồn đọc: ${message.dataSources.join(', ')}',
                  style: theme.typography.caption2.copyWith(
                    color: colors.tertiaryLabel,
                  ),
                ),
              ],
              if (isAi) ...[
                const SizedBox(height: MlSpacing.sm),
                if (message.notifiedAdmins)
                  const MlStatusBadge(
                    label: 'Đã gửi thông báo Admin',
                    kind: MlStatusKind.success,
                  )
                else
                  MlButton(
                    label: 'Gửi vào thông báo Admin',
                    icon: Icons.notifications_active_outlined,
                    variant: MlButtonVariant.tonal,
                    size: MlButtonSize.compact,
                    isBusy: isNotifying,
                    onPressed: isNotifying ? null : onNotify,
                  ),
              ],
            ],
          ),
        ),
      ),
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
