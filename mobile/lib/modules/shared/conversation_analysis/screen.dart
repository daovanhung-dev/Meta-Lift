import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/shared/conversation_analysis/controller.dart';
import 'package:metalift_mobile/modules/shared/role_workspace_controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';

/// Màn Phân tích hội thoại AI — hiển thị phân loại tiềm năng, cảm xúc, audio và transcript.
class SharedAiConversationAnalysisScreen extends StatefulWidget {
  /// Tạo màn đọc insight & đánh giá chăm sóc theo [leadId].
  const SharedAiConversationAnalysisScreen({
    required this.controller,
    required this.leadId,
    super.key,
  });

  final SharedConversationAnalysisController controller;
  final String leadId;

  @override
  State<SharedAiConversationAnalysisScreen> createState() =>
      _SharedAiConversationAnalysisScreenState();
}

class _SharedAiConversationAnalysisScreenState
    extends State<SharedAiConversationAnalysisScreen> {
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<PlayerState>? _playerSub;
  Object? _data;
  String? _error;
  bool _loading = true;
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
    _playerSub = _player.onPlayerStateChanged.listen((state) {
      if (mounted) setState(() => _playing = state == PlayerState.playing);
    });
  }

  @override
  void dispose() {
    unawaited(_playerSub?.cancel());
    unawaited(_player.dispose());
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        widget.controller.read(
          'sale.lead.insights',
          pathParameters: {'leadId': widget.leadId},
          queryParameters: const {'page': 1, 'pageSize': 100},
        ),
        widget.controller.read(
          'sale.lead.care',
          pathParameters: {'leadId': widget.leadId},
          queryParameters: const {'page': 1, 'pageSize': 100},
        ),
      ]);
      if (mounted) {
        setState(() => _data = {'insights': results[0], 'care': results[1]});
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _playAudio(String mediaRef) async {
    try {
      final access = await widget.controller.read(
        'media.access',
        pathParameters: {'mediaRef': mediaRef},
      );
      final map = WorkspaceData.asMap(access);
      final url = WorkspaceData.firstValue(map, const [
        'url',
        'accessUrl',
        'downloadUrl',
      ]);
      if (url.isEmpty) {
        throw const WorkspaceApiException('Chưa có đường dẫn phát bản ghi âm.');
      }
      await _player.play(UrlSource(url));
    } catch (error) {
      if (mounted) {
        showMlToast(context, error.toString(), kind: MlStatusKind.error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final insights = _data is Map ? (_data! as Map)['insights'] : null;
    final care = _data is Map ? (_data! as Map)['care'] : null;
    final insightRows = widget.controller.rows(insights);
    final careRows = widget.controller.rows(care);
    final rows = [...insightRows, ...careRows];
    final latest = insightRows.isNotEmpty
        ? insightRows.first
        : careRows.isNotEmpty
        ? careRows.first
        : const <String, Object?>{};
    final transcript = WorkspaceData.firstValue(latest, const [
      'transcriptText',
      'contentText',
      'contentPreview',
    ]);
    final audioRef = rows
        .map((row) => WorkspaceData.firstValue(row, const ['audioRef']))
        .firstWhere((value) => value.isNotEmpty, orElse: () => '');
    final headlineRaw = WorkspaceData.firstValue(latest, const [
      'potential',
      'subjectType',
    ]);
    final summaryRaw = WorkspaceData.firstValue(latest, const [
      'recommendation',
      'summary',
      'sentiment',
    ]);
    final statusRaw = WorkspaceData.firstValue(latest, const ['status']);

    return MlPageScaffold(
      title: 'Phân tích hội thoại AI',
      subtitle: 'Đánh giá cảm xúc, mức tiềm năng và gợi ý tiếp cận.',
      onRefresh: _load,
      children: [
        if (_loading)
          const MlLoadingState(label: 'Đang tải phân tích AI…')
        else if (_error != null)
          MlErrorState(message: _error!, onRetry: _load)
        else if (rows.isEmpty)
          const MlEmptyState(
            title: 'Chưa có dữ liệu phân tích',
            message: 'AI sẽ tự động đánh giá cảm xúc và tiềm năng sau khi có ghi chú hoặc cuộc trò chuyện.',
            icon: Icons.auto_awesome_outlined,
          )
        else ...[
          MlHeroCard(
            eyebrow: 'Trợ lý AI nhận định',
            title: headlineRaw.isEmpty
                ? 'Hồ sơ hội thoại'
                : WorkspaceData.humanizeValue(headlineRaw),
            subtitle: summaryRaw.isEmpty
                ? null
                : WorkspaceData.humanizeValue(summaryRaw),
            trailing: statusRaw.isEmpty
                ? null
                : MlStatusBadge(
                    label: WorkspaceData.humanizeValue(statusRaw),
                    kind: mlStatusKindFrom(statusRaw),
                  ),
          ),
          const SizedBox(height: MlSpacing.md),
          const MlBanner(
            title: 'Gợi ý hỗ trợ quyết định',
            message: 'Các chỉ số do hệ thống AI tổng hợp từ hội thoại đã lưu; nhân sự kiểm tra thực tế trước khi hành động.',
            kind: MlStatusKind.gold,
          ),
          if (audioRef.isNotEmpty) ...[
            const SizedBox(height: MlSpacing.md),
            MlCard(
              backgroundColor: colors.elevatedHero,
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: colors.gold.withValues(alpha: 0.16),
                      borderRadius: MlShapes.rowRadius,
                    ),
                    child: Icon(
                      Icons.graphic_eq_rounded,
                      color: colors.gold,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Bản ghi hội thoại',
                          style: theme.typography.subheadEmphasized.copyWith(
                            color: colors.onElevatedHero,
                          ),
                        ),
                        Text(
                          _playing ? 'Đang phát bản ghi…' : 'Nhấn để nghe lại',
                          style: theme.typography.caption1.copyWith(
                            color: colors.onElevatedHeroSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  MlIconChip(
                    icon: _playing
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    tooltip: _playing ? 'Tạm dừng' : 'Phát',
                    useGlass: false,
                    tinted: true,
                    onPressed: _playing
                        ? _player.pause
                        : () => _playAudio(audioRef),
                  ),
                ],
              ),
            ),
          ],
          if (latest.isNotEmpty) ...[
            const SizedBox(height: MlSpacing.xl),
            const MlSectionHeader('Chi tiết đánh giá gần nhất'),
            MlInsetGroup(
              dividerIndent: 16,
              children: [
                for (final entry in WorkspaceData.visibleScalarFields(
                  latest,
                ).entries)
                  MlKeyValueRow(
                    label: WorkspaceData.labelFor(entry.key),
                    value: WorkspaceData.humanizeValue(entry.value),
                    tabular: entry.value is num,
                  ),
              ],
            ),
          ],
          if (transcript.isNotEmpty) ...[
            const SizedBox(height: MlSpacing.xl),
            const MlSectionHeader('Nội dung hội thoại'),
            MlCard(
              child: Text(
                transcript,
                style: theme.typography.subhead.copyWith(color: colors.label),
              ),
            ),
          ],
          const SizedBox(height: MlSpacing.xl),
          MlSectionHeader(
            insightRows.isNotEmpty
                ? 'Lịch sử phân tích'
                : 'Lịch sử đánh giá chăm sóc',
            trailingText: '${rows.length} mục',
          ),
          for (final row in rows) ...[
            MlCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final entry in WorkspaceData.visibleScalarFields(
                    row,
                  ).entries.take(5))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '${WorkspaceData.labelFor(entry.key)}: ${WorkspaceData.humanizeValue(entry.value)}',
                        style: theme.typography.footnote.copyWith(
                          color: colors.secondaryLabel,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: MlSpacing.sm),
          ],
        ],
      ],
    );
  }
}
