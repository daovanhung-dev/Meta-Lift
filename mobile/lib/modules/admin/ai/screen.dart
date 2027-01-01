import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/admin/admin_models.dart';
import 'package:metalift_mobile/modules/admin/ai/controller.dart';
import 'package:metalift_mobile/modules/admin/ai/widgets/ai_chat_bubble.dart';
import 'package:metalift_mobile/modules/admin/ai/widgets/ai_sheets.dart';
import 'package:metalift_mobile/modules/admin/ai/widgets/ai_welcome_view.dart';
import 'package:metalift_mobile/modules/admin/shared/widgets.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';

/// Trung tâm Trợ lý AI điều hành — chat streaming SSE chỉ đọc DB, KPI sống và chỉ thị.
class AdminAiScreen extends StatefulWidget {
  /// Tạo màn Trợ lý AI với controller được inject từ composition root.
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

class _ScopeOption {
  const _ScopeOption(this.id, this.label);
  final String id;
  final String label;
}

class _AdminAiScreenState extends State<AdminAiScreen> {
  static const _scopes = <_ScopeOption>[
    _ScopeOption('all', 'Tất cả'),
    _ScopeOption('approvals', 'Chờ duyệt'),
    _ScopeOption('projects', 'Dự án'),
    _ScopeOption('leads', 'Lead & KH'),
    _ScopeOption('sales', 'Sale'),
    _ScopeOption('maintenance', 'Bảo trì'),
    _ScopeOption('finance', 'Tài chính'),
    _ScopeOption('employees', 'Nhân sự'),
  ];

  static const _rootBranchRoutes = <String>{
    '/admin',
    '/admin/projects',
    '/admin/employees',
    '/admin/ai',
    '/admin/features',
  };

  final _chatInput = TextEditingController();
  final _scrollController = ScrollController();
  final GlobalKey _focusedRequestKey = GlobalKey();

  late _AiMode _mode = widget.focusRequestId != null
      ? _AiMode.directives
      : _AiMode.chat;

  AdminAiPageData? _data;
  String? _error;
  String? _sendingRequestId;
  String _statusFilter = 'Tất cả';
  bool _loading = true;

  AdminAiBriefingModel? _briefing;
  bool _briefingLoading = false;

  List<AdminAiChatSessionModel> _sessions = const [];
  List<AdminAiChatMessageModel> _messages = const [];
  String? _activeSessionId;
  String? _activeSessionTitle;
  String _selectedScope = 'all';
  String? _chatError;
  String? _notifyingMessageId;
  String? _streamingAssistantId;
  String? _streamingStatus;
  CancelToken? _activeCancelToken;
  bool _chatLoading = false;
  bool _chatSending = false;
  bool _showJumpToBottom = false;

  @override
  void initState() {
    super.initState();
    _activeSessionId = widget.focusSessionId;
    _scrollController.addListener(_onScrollChanged);
    unawaited(_load());
    unawaited(_loadBriefing());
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
    _activeCancelToken?.cancel();
    _scrollController
      ..removeListener(_onScrollChanged)
      ..dispose();
    _chatInput.dispose();
    super.dispose();
  }

  void _onScrollChanged() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    final distFromBottom = pos.maxScrollExtent - pos.pixels;
    final shouldShow = distFromBottom > 180;
    if (shouldShow != _showJumpToBottom) {
      setState(() => _showJumpToBottom = shouldShow);
    }
  }

  bool get _isNearBottom {
    if (!_scrollController.hasClients) return true;
    final pos = _scrollController.position;
    return (pos.maxScrollExtent - pos.pixels) < 160;
  }

  void _scrollToBottom({bool force = false}) {
    if (!force && !_isNearBottom) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final target = _scrollController.position.maxScrollExtent;
      unawaited(
        _scrollController.animateTo(
          target,
          duration: MlMotion.resolveDuration(context, MlMotion.fast),
          curve: MlMotion.easeOut,
        ),
      );
    });
  }

  Future<void> _loadBriefing() async {
    setState(() => _briefingLoading = true);
    try {
      final briefing = await widget.controller.loadBriefing();
      if (mounted) setState(() => _briefing = briefing);
    } catch (_) {
      // Giữ trạng thái chào mặc định nếu briefing lỗi tạm thời.
    } finally {
      if (mounted) setState(() => _briefingLoading = false);
    }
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
        final match = sessions.where((s) => s.sessionId == targetId);
        if (match.isNotEmpty) {
          _activeSessionTitle = match.first.title;
        }
        await _selectSession(targetId);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _chatError = WorkspaceData.userFriendlyError(error));
      }
    } finally {
      if (mounted) setState(() => _chatLoading = false);
    }
  }

  Future<void> _selectSession(String sessionId) async {
    final matched = _sessions.where((s) => s.sessionId == sessionId);
    setState(() {
      _activeSessionId = sessionId;
      if (matched.isNotEmpty) _activeSessionTitle = matched.first.title;
      _chatLoading = true;
      _chatError = null;
    });
    try {
      final messages = await widget.controller.loadChatMessages(sessionId);
      if (!mounted) return;
      setState(() => _messages = messages);
      _scrollToBottom(force: true);
    } catch (error) {
      if (mounted) {
        setState(() => _chatError = WorkspaceData.userFriendlyError(error));
      }
    } finally {
      if (mounted) setState(() => _chatLoading = false);
    }
  }

  void _startNewChat() {
    if (_chatSending) _stopStreaming();
    setState(() {
      _activeSessionId = null;
      _activeSessionTitle = null;
      _messages = const [];
      _chatError = null;
      _streamingAssistantId = null;
      _streamingStatus = null;
      _showJumpToBottom = false;
    });
    unawaited(_loadBriefing());
  }

  void _stopStreaming() {
    _activeCancelToken?.cancel();
    _activeCancelToken = null;
    final streamId = _streamingAssistantId;
    if (!mounted) return;
    setState(() {
      _chatSending = false;
      _streamingAssistantId = null;
      _streamingStatus = null;
      if (streamId != null) {
        _messages = _messages
            .map((msg) {
              if (msg.messageId != streamId) return msg;
              final text = msg.content.trim().isEmpty
                  ? 'Dạ Sếp đã dừng phản hồi này ạ.'
                  : msg.content;
              return msg.copyWith(content: text);
            })
            .toList(growable: false);
      }
    });
  }

  Future<void> _sendMessage([
    String? preset,
    String? overrideScope,
    String? contextNote,
  ]) async {
    final text = (preset ?? _chatInput.text).trim();
    if (text.isEmpty || _chatSending) return;
    final scope = overrideScope ?? _selectedScope;
    if (preset == null) _chatInput.clear();

    final tempUserId = 'temp-u-${DateTime.now().microsecondsSinceEpoch}';
    final tempAiId = 'temp-a-${DateTime.now().microsecondsSinceEpoch}';
    final nowIso = DateTime.now().toIso8601String();
    final cancelToken = CancelToken();
    _activeCancelToken = cancelToken;

    final optimisticUser = AdminAiChatMessageModel(
      messageId: tempUserId,
      sessionId: _activeSessionId ?? '',
      sender: 'ADMIN',
      content: text,
      dataSources: const [],
      alerts: const [],
      notifiedAdmins: false,
      metaInfo: {if (scope != 'all') 'scope': scope},
      createdAt: nowIso,
    );
    final optimisticAi = AdminAiChatMessageModel(
      messageId: tempAiId,
      sessionId: _activeSessionId ?? '',
      sender: 'ASSISTANT',
      content: '',
      dataSources: const [],
      alerts: const [],
      notifiedAdmins: false,
      createdAt: nowIso,
    );

    setState(() {
      _mode = _AiMode.chat;
      if (overrideScope != null) _selectedScope = overrideScope;
      _chatSending = true;
      _chatError = null;
      _streamingAssistantId = tempAiId;
      _streamingStatus = 'Em đang tiếp nhận câu hỏi của Sếp…';
      _messages = [..._messages, optimisticUser, optimisticAi];
    });
    _scrollToBottom(force: true);

    var completedNormally = false;
    try {
      await for (final event in widget.controller.streamChatMessage(
        message: text,
        sessionId: _activeSessionId,
        scope: scope,
        contextNote: contextNote,
        cancelToken: cancelToken,
      )) {
        if (!mounted || cancelToken.isCancelled) break;
        switch (event) {
          case AdminAiStreamStatusEvent(:final label):
            setState(() => _streamingStatus = label);
          case AdminAiStreamMetaEvent(
            :final dataSources,
            :final alerts,
            :final metrics,
            :final actionLinks,
            :final followUps,
          ):
            setState(() {
              _messages = _messages
                  .map(
                    (msg) => msg.messageId == tempAiId
                        ? msg.copyWith(
                            dataSources: dataSources,
                            alerts: alerts,
                            metrics: metrics,
                            actionLinks: actionLinks,
                            followUps: followUps,
                          )
                        : msg,
                  )
                  .toList(growable: false);
            });
            _scrollToBottom();
          case AdminAiStreamDeltaEvent(:final text):
            setState(() {
              _messages = _messages
                  .map(
                    (msg) => msg.messageId == tempAiId
                        ? msg.copyWith(content: msg.content + text)
                        : msg,
                  )
                  .toList(growable: false);
            });
            _scrollToBottom();
          case AdminAiStreamReplaceEvent(:final content, :final usedFallback):
            setState(() {
              _messages = _messages
                  .map(
                    (msg) => msg.messageId == tempAiId
                        ? msg.copyWith(
                            content: content,
                            metaInfo: {
                              ...msg.metaInfo,
                              'usedFallback': usedFallback,
                            },
                          )
                        : msg,
                  )
                  .toList(growable: false);
            });
            _scrollToBottom();
          case AdminAiStreamDoneEvent(:final result):
            completedNormally = true;
            setState(() {
              _activeSessionId = result.sessionId;
              if (result.sessionTitle.isNotEmpty) {
                _activeSessionTitle = result.sessionTitle;
              }
              _streamingAssistantId = null;
              _streamingStatus = null;
              _messages =
                  _messages
                      .where(
                        (msg) =>
                            msg.messageId != tempUserId &&
                            msg.messageId != tempAiId,
                      )
                      .toList()
                    ..add(result.userMessage)
                    ..add(result.assistantMessage);
            });
            _scrollToBottom(force: true);
            unawaited(_refreshSessionsSilently());
        }
      }
      if (!completedNormally && !cancelToken.isCancelled && mounted) {
        setState(() {
          _messages = _messages
              .where(
                (msg) =>
                    msg.messageId != tempUserId && msg.messageId != tempAiId,
              )
              .toList(growable: false);
        });
      }
    } catch (error) {
      if (mounted && !cancelToken.isCancelled) {
        if (preset == null && _chatInput.text.isEmpty) {
          _chatInput.text = text;
        }
        setState(() {
          _chatError = WorkspaceData.userFriendlyError(error);
          _messages = _messages
              .where(
                (msg) =>
                    msg.messageId != tempUserId && msg.messageId != tempAiId,
              )
              .toList(growable: false);
        });
      }
    } finally {
      if (mounted && identical(_activeCancelToken, cancelToken)) {
        _activeCancelToken = null;
        setState(() {
          _chatSending = false;
          _streamingAssistantId = null;
          _streamingStatus = null;
        });
      }
    }
  }

  Future<void> _refreshSessionsSilently() async {
    try {
      final updated = await widget.controller.loadChatSessions();
      if (!mounted) return;
      setState(() => _sessions = updated);
    } catch (_) {
      // Bỏ qua lỗi làm mới nền danh sách phiên.
    }
  }

  Future<void> _regenerateLastReply() async {
    if (_chatSending) return;
    final lastUser = _messages.lastWhere(
      (msg) => !msg.isAssistant,
      orElse: () => const AdminAiChatMessageModel(
        messageId: '',
        sessionId: '',
        sender: 'ADMIN',
        content: '',
        dataSources: [],
        alerts: [],
        notifiedAdmins: false,
      ),
    );
    if (lastUser.content.trim().isEmpty) return;
    await _sendMessage(lastUser.content, lastUser.scopeTag ?? _selectedScope);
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
                  ? item.copyWith(notifiedAdmins: true)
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
          'Không gửi được thông báo: ${WorkspaceData.userFriendlyError(error)}',
          kind: MlStatusKind.error,
        );
      }
    } finally {
      if (mounted) setState(() => _notifyingMessageId = null);
    }
  }

  Future<void> _openHistorySheet() async {
    final action = await showMlGlassSheet<AiHistorySheetAction>(
      context: context,
      title: 'Lịch sử trò chuyện AI',
      subtitle: '${_sessions.length} phiên đã lưu • Chạm để mở lại',
      builder: (_) => AiHistorySheet(
        sessions: _sessions,
        activeSessionId: _activeSessionId,
        onTogglePin: (session) async {
          try {
            final updated = await widget.controller.updateChatSession(
              sessionId: session.sessionId,
              isPinned: !session.isPinned,
            );
            if (mounted) {
              unawaited(_refreshSessionsSilently());
              showMlToast(
                context,
                updated.isPinned ? 'Đã ghim phiên chat.' : 'Đã bỏ ghim.',
                kind: MlStatusKind.success,
              );
            }
            return updated;
          } catch (error) {
            if (mounted) {
              showMlToast(
                context,
                'Không cập nhật được: $error',
                kind: MlStatusKind.error,
              );
            }
            return null;
          }
        },
        onRename: (session, title) async {
          try {
            final updated = await widget.controller.updateChatSession(
              sessionId: session.sessionId,
              title: title,
            );
            if (mounted) {
              if (_activeSessionId == session.sessionId) {
                setState(() => _activeSessionTitle = updated.title);
              }
              unawaited(_refreshSessionsSilently());
              showMlToast(
                context,
                'Đã đổi tên phiên trò chuyện.',
                kind: MlStatusKind.success,
              );
            }
            return updated;
          } catch (error) {
            if (mounted) {
              showMlToast(
                context,
                'Không đổi tên được: $error',
                kind: MlStatusKind.error,
              );
            }
            return null;
          }
        },
        onDelete: (session) async {
          try {
            await widget.controller.deleteChatSession(session.sessionId);
            if (mounted) {
              if (_activeSessionId == session.sessionId) {
                _startNewChat();
              }
              unawaited(_refreshSessionsSilently());
              showMlToast(
                context,
                'Đã xóa phiên trò chuyện.',
                kind: MlStatusKind.success,
              );
            }
            return true;
          } catch (error) {
            if (mounted) {
              showMlToast(
                context,
                'Không xóa được phiên: $error',
                kind: MlStatusKind.error,
              );
            }
            return false;
          }
        },
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case AiNewSessionAction():
        _startNewChat();
      case AiSelectSessionAction(:final sessionId):
        setState(() => _mode = _AiMode.chat);
        await _selectSession(sessionId);
    }
  }

  Future<void> _openPromptLibrary() async {
    final tpl = await showMlGlassSheet<AiPromptTemplate>(
      context: context,
      title: 'Thư viện lệnh nhanh',
      subtitle: 'Chọn mẫu phân tích để AI đọc số liệu thực ngay lập tức.',
      builder: (_) => const AiPromptLibrarySheet(),
    );
    if (tpl == null || !mounted) return;
    await _sendMessage(tpl.prompt, tpl.scope);
  }

  void _openRoute(String route) {
    final clean = route.trim();
    if (clean.isEmpty) return;
    if (clean == '/admin/ai') {
      setState(() => _mode = _AiMode.directives);
      return;
    }
    final pathOnly = clean.split('?').first;
    if (_rootBranchRoutes.contains(pathOnly)) {
      context.go(clean);
    } else {
      unawaited(context.push(clean));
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
      if (mounted) {
        setState(() => _error = WorkspaceData.userFriendlyError(error));
      }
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
          'Không thể gửi chỉ thị: ${WorkspaceData.userFriendlyError(error)}',
          kind: MlStatusKind.error,
        );
      }
    } finally {
      if (mounted) setState(() => _sendingRequestId = null);
    }
  }

  void _askAiAboutDirective({
    required String prompt,
    required String contextNote,
  }) {
    _startNewChat();
    unawaited(_sendMessage(prompt, 'all', contextNote));
  }

  @override
  Widget build(BuildContext context) {
    final chrome = MlWorkspaceChromeScope.maybeOf(context);
    final colors = context.ml.colors;
    final viewportWidth = MediaQuery.sizeOf(context).width;
    final hPad = MlSpacing.pageHorizontalPadding(viewportWidth);
    final topSafe = chrome?.hasTopShellChrome == true
        ? chrome!.topInset
        : MediaQuery.paddingOf(context).top;
    final bottomSafe = MediaQuery.paddingOf(context).bottom;
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final keyboardOpen = keyboardInset > 80;
    final shellBottomInset = keyboardOpen ? 0.0 : (chrome?.bottomInset ?? 0.0);
    final waitingCount = (_data?.requests ?? const [])
        .where((request) => request.status == 'WAITING')
        .length;

    const subHeaderHeight = 56.0;
    final bottomDockOffset =
        (shellBottomInset > bottomSafe ? shellBottomInset : bottomSafe) +
        (keyboardOpen ? 6.0 : 8.0);
    const composerReserve = 122.0;

    return Scaffold(
      backgroundColor: chrome?.hasTopShellChrome == true
          ? Colors.transparent
          : colors.ground,
      body: MlAmbientGround(
        child: Stack(
          children: [
            Positioned.fill(
              child: _mode == _AiMode.chat
                  ? _buildChatViewport(
                      context,
                      hPad: hPad,
                      topPadding: topSafe + subHeaderHeight + 8,
                      bottomPadding: bottomDockOffset + composerReserve,
                    )
                  : _buildDirectivesViewport(
                      context,
                      hPad: hPad,
                      topPadding: topSafe + subHeaderHeight + 8,
                      bottomPadding:
                          (shellBottomInset > bottomSafe
                              ? shellBottomInset
                              : bottomSafe) +
                          28,
                    ),
            ),
            // Sub-header Liquid Glass mỏng gọn — giữ vùng đọc tin tối đa & chặn chữ đè top bar.
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.0, 0.72, 1.0],
                    colors: [
                      colors.ground,
                      colors.ground.withValues(alpha: 0.94),
                      colors.ground.withValues(alpha: 0.0),
                    ],
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(hPad, topSafe + 4, hPad, 14),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: MlSpacing.contentMaxWidth,
                      ),
                      child: _buildCompactSubHeader(
                        context,
                        waitingCount: waitingCount,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (_mode == _AiMode.chat &&
                _showJumpToBottom &&
                _messages.isNotEmpty)
              Positioned(
                right: hPad + 2,
                bottom: bottomDockOffset + composerReserve - 6,
                child: MlIconChip(
                  icon: Icons.keyboard_arrow_down_rounded,
                  tooltip: 'Xuống tin nhắn mới nhất',
                  onPressed: () => _scrollToBottom(force: true),
                ),
              ),
            if (_mode == _AiMode.chat)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.0, 0.35, 0.80, 1.0],
                      colors: [
                        colors.ground.withValues(alpha: 0.0),
                        colors.ground.withValues(alpha: 0.78),
                        colors.ground.withValues(alpha: 0.96),
                        colors.ground,
                      ],
                    ),
                  ),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      hPad,
                      12,
                      hPad,
                      bottomDockOffset,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: MlSpacing.contentMaxWidth,
                        ),
                        child: _buildComposerDock(context),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactSubHeader(
    BuildContext context, {
    required int waitingCount,
  }) {
    final theme = context.ml;
    final colors = theme.colors;
    final sessionLabel = _activeSessionTitle?.trim().isNotEmpty == true
        ? _activeSessionTitle!.trim()
        : (_sessions.isNotEmpty
              ? 'Lịch sử (${_sessions.length})'
              : 'Trợ lý AI');

    return BackdropGroup(
      child: Row(
        children: [
          if (_mode == _AiMode.chat)
            Expanded(
              child: MlPressable(
                onTap: () => unawaited(_openHistorySheet()),
                borderRadius: MlShapes.pillRadius,
                haptic: true,
                minTouchTarget: true,
                child: MlGlassSurface(
                  borderRadius: MlShapes.pillRadius,
                  useBackdropGroup: true,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.history_rounded,
                        size: 18,
                        color: colors.accent,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          sessionLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.footnoteEmphasized.copyWith(
                            color: colors.label,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 18,
                        color: colors.secondaryLabel,
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            Expanded(
              child: MlPressable(
                onTap: () => setState(() => _mode = _AiMode.chat),
                borderRadius: MlShapes.pillRadius,
                haptic: true,
                minTouchTarget: true,
                child: MlGlassSurface(
                  borderRadius: MlShapes.pillRadius,
                  useBackdropGroup: true,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: 17,
                        color: colors.accent,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Quay lại Chat với AI',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.footnoteEmphasized.copyWith(
                            color: colors.label,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(width: 8),
          MlIconChip(
            icon: _mode == _AiMode.chat
                ? Icons.assignment_late_outlined
                : Icons.assignment_late_rounded,
            tooltip: waitingCount > 0
                ? 'Phát hiện & Chỉ thị ($waitingCount chờ)'
                : 'Phát hiện & Chỉ thị',
            badgeCount: waitingCount > 0 ? waitingCount : null,
            tinted: _mode == _AiMode.directives,
            useBackdropGroup: true,
            onPressed: () => setState(
              () => _mode = _mode == _AiMode.chat
                  ? _AiMode.directives
                  : _AiMode.chat,
            ),
          ),
          const SizedBox(width: 6),
          MlIconChip(
            icon: _mode == _AiMode.chat
                ? Icons.add_comment_outlined
                : Icons.refresh_rounded,
            tooltip: _mode == _AiMode.chat ? 'Cuộc trò chuyện mới' : 'Làm mới',
            useBackdropGroup: true,
            onPressed: _mode == _AiMode.chat
                ? _startNewChat
                : (_loading ? null : () => unawaited(_load())),
          ),
        ],
      ),
    );
  }

  Widget _buildChatViewport(
    BuildContext context, {
    required double hPad,
    required double topPadding,
    required double bottomPadding,
  }) {
    final lastAssistantIndex = _messages.lastIndexWhere((m) => m.isAssistant);

    if (_chatLoading && _messages.isEmpty) {
      return ListView(
        padding: EdgeInsets.fromLTRB(hPad, topPadding, hPad, bottomPadding),
        children: const [MlLoadingState(label: 'Đang tải cuộc trò chuyện AI…')],
      );
    }

    if (_messages.isEmpty) {
      return RefreshIndicator.adaptive(
        onRefresh: () async {
          await Future.wait([_loadBriefing(), _refreshSessionsSilently()]);
        },
        edgeOffset: topPadding,
        child: ListView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(hPad, topPadding, hPad, bottomPadding),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: MlSpacing.contentMaxWidth,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_chatError != null) ...[
                      MlBanner(message: _chatError!, kind: MlStatusKind.error),
                      const SizedBox(height: MlSpacing.md),
                    ],
                    AiWelcomeView(
                      briefing: _briefing,
                      loading: _briefingLoading,
                      onAskPrompt: (prompt, {scope = 'all'}) =>
                          unawaited(_sendMessage(prompt, scope)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    final headerItems = _chatError != null ? 1 : 0;
    return RefreshIndicator.adaptive(
      onRefresh: () async {
        final sid = _activeSessionId;
        if (sid != null && sid.isNotEmpty) {
          await _selectSession(sid);
        }
      },
      edgeOffset: topPadding,
      child: ListView.builder(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(hPad, topPadding, hPad, bottomPadding),
        itemCount: headerItems + _messages.length,
        itemBuilder: (context, index) {
          if (_chatError != null && index == 0) {
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: MlSpacing.contentMaxWidth,
                ),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: MlSpacing.sm),
                  child: MlBanner(
                    message: _chatError!,
                    kind: MlStatusKind.error,
                  ),
                ),
              ),
            );
          }
          final msgIndex = index - headerItems;
          final msg = _messages[msgIndex];
          final isStreamingThis =
              _chatSending && msg.messageId == _streamingAssistantId;
          final isLatestAssistant = msgIndex == lastAssistantIndex;
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: MlSpacing.contentMaxWidth,
              ),
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: isLatestAssistant ? 4 : MlSpacing.sm,
                ),
                child: AiChatBubble(
                  key: ValueKey(msg.messageId),
                  message: msg,
                  isNotifying: _notifyingMessageId == msg.messageId,
                  isStreaming: isStreamingThis,
                  streamingStatus: isStreamingThis ? _streamingStatus : null,
                  showFollowUps: isLatestAssistant && !_chatSending,
                  onRegenerate: isLatestAssistant && !_chatSending
                      ? () => unawaited(_regenerateLastReply())
                      : null,
                  onNotify: () => unawaited(_notifyMessage(msg)),
                  onOpenRoute: _openRoute,
                  onSelectFollowUp: (prompt) => unawaited(_sendMessage(prompt)),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildComposerDock(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    return MlGlassSurface(
      variant: MlGlassVariant.text,
      borderRadius: MlShapes.panelRadius,
      padding: const EdgeInsets.fromLTRB(8, 7, 8, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 30,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _scopes.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (context, index) {
                final scope = _scopes[index];
                final selected = _selectedScope == scope.id;
                return MlPressable(
                  onTap: _chatSending
                      ? null
                      : () => setState(() => _selectedScope = scope.id),
                  borderRadius: MlShapes.pillRadius,
                  child: AnimatedContainer(
                    duration: MlMotion.resolveDuration(context, MlMotion.fast),
                    padding: const EdgeInsets.symmetric(horizontal: 11),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected
                          ? colors.accentSoft
                          : colors.surfaceSecondary,
                      borderRadius: MlShapes.pillRadius,
                    ),
                    child: Text(
                      scope.label,
                      style:
                          (selected
                                  ? theme.typography.caption1Emphasized
                                  : theme.typography.caption1)
                              .copyWith(
                                color: selected
                                    ? colors.accent
                                    : colors.secondaryLabel,
                              ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              MlIconChip(
                icon: Icons.auto_awesome_rounded,
                tooltip: 'Thư viện lệnh nhanh',
                useGlass: false,
                iconColor: colors.gold,
                onPressed: _chatSending
                    ? null
                    : () => unawaited(_openPromptLibrary()),
              ),
              const SizedBox(width: 6),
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
                    hintText: 'Hỏi Trợ lý AI Meta Lift…',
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
              const SizedBox(width: 6),
              if (_chatSending)
                MlIconChip(
                  icon: Icons.stop_rounded,
                  tooltip: 'Dừng phản hồi',
                  useGlass: false,
                  iconColor: colors.error,
                  onPressed: _stopStreaming,
                )
              else
                MlIconChip(
                  icon: Icons.arrow_upward_rounded,
                  tooltip: 'Gửi câu hỏi',
                  useGlass: false,
                  tinted: true,
                  onPressed: () => unawaited(_sendMessage()),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDirectivesViewport(
    BuildContext context, {
    required double hPad,
    required double topPadding,
    required double bottomPadding,
  }) {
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

    return RefreshIndicator.adaptive(
      onRefresh: _load,
      edgeOffset: topPadding,
      child: ListView(
        padding: EdgeInsets.fromLTRB(hPad, topPadding, hPad, bottomPadding),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: MlSpacing.contentMaxWidth,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MlHeroCard(
                    eyebrow: 'Phát hiện & Chỉ thị AI',
                    title: waitingCount > 0
                        ? '$waitingCount yêu cầu cần chỉ thị'
                        : 'Mọi yêu cầu AI đã được xử lý',
                    subtitle:
                        '${findings.length} phát hiện đã ghi nhận • '
                        '${allHistory.length} chỉ thị đã gửi.',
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
                      MlSegmentOption(
                        value: 'Chờ chỉ thị',
                        label: 'Chờ chỉ thị',
                      ),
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
                          onAskAi: () => _askAiAboutDirective(
                            prompt: 'Phân tích yêu cầu chỉ thị này và đề xuất phương án xử lý ngắn gọn cho Sếp',
                            contextNote:
                                'Câu hỏi AI: ${request.question} | Phát hiện: ${request.finding.summary}',
                          ),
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
                        message: 'Các phân tích từ hội thoại và dự án sẽ xuất hiện tại đây.',
                        icon: Icons.insights_outlined,
                      )
                    else
                      for (final finding in findings) ...[
                        _AiFindingCard(
                          finding: finding,
                          onAskAi: () => _askAiAboutDirective(
                            prompt: 'Phân tích kỹ phát hiện này và gợi ý bước xử lý phù hợp cho Sếp',
                            contextNote:
                                'Phát hiện (${finding.subjectType}): ${finding.summary}',
                          ),
                        ),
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
                        message:
                            'Các phản hồi Admin đã gửi cho AI sẽ lưu tại đây.',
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
              ),
            ),
          ),
        ],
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
    required this.onAskAi,
    super.key,
  });

  final AdminAiInstructionRequestModel request;
  final bool focused;
  final bool isSending;
  final VoidCallback onAnswer;
  final VoidCallback onAskAi;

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
          Row(
            children: [
              Expanded(
                child: MlButton(
                  label: 'Hỏi AI',
                  icon: Icons.auto_awesome_outlined,
                  variant: MlButtonVariant.tonal,
                  size: MlButtonSize.compact,
                  onPressed: onAskAi,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: MlButton(
                  label: 'Gửi chỉ thị',
                  icon: Icons.reply_rounded,
                  isBusy: isSending,
                  size: MlButtonSize.compact,
                  onPressed: onAnswer,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AiFindingCard extends StatelessWidget {
  const _AiFindingCard({required this.finding, required this.onAskAi});

  final AdminAiFindingModel finding;
  final VoidCallback onAskAi;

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
                      ? 'Phát hiện vận hành'
                      : WorkspaceData.humanizeValue(finding.subjectType),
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
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  adminFormatDate(finding.detectedAt),
                  style: theme.typography.caption2.tabular.copyWith(
                    color: colors.tertiaryLabel,
                  ),
                ),
              ),
              MlButton(
                label: 'Hỏi AI phân tích',
                icon: Icons.auto_awesome_outlined,
                variant: MlButtonVariant.tonal,
                size: MlButtonSize.compact,
                onPressed: onAskAi,
              ),
            ],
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
