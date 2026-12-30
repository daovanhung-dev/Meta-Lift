import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/shared/conversation_analysis/controller.dart';
import 'package:metalift_mobile/modules/shared/meta_lift_components.dart';
import 'package:metalift_mobile/modules/shared/role_workspace_controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// Phân tích hội thoại dùng API Sale và trình phát audio cho mediaRef có quyền.
class SharedAiConversationAnalysisScreen extends StatefulWidget {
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
  Object? _data;
  String? _error;
  bool _loading = true;
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
    _player.onPlayerStateChanged.listen((state) {
      if (mounted) setState(() => _playing = state == PlayerState.playing);
    });
  }

  @override
  void dispose() {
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
        throw const WorkspaceApiException('API chưa trả URL phát media.');
      }
      await _player.play(UrlSource(url));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final insights = _data is Map ? (_data as Map)['insights'] : null;
    final care = _data is Map ? (_data as Map)['care'] : null;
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
    return MetaLiftPage(
      title: 'Phân tích hội thoại AI',
      subtitle: 'Lead ${widget.leadId}',
      children: [
        WorkspaceHeroCard(
          eyebrow: 'Phân tích chăm sóc',
          title:
              WorkspaceData.firstValue(latest, const [
                'potential',
                'subjectType',
              ]).isEmpty
              ? 'Hồ sơ hội thoại'
              : WorkspaceData.humanizeValue(
                  WorkspaceData.firstValue(latest, const [
                    'potential',
                    'subjectType',
                  ]),
                ),
          message: WorkspaceData.humanizeValue(
            WorkspaceData.firstValue(latest, const [
              'sentiment',
              'summary',
              'recommendation',
            ]),
          ),
          status: WorkspaceData.firstValue(latest, const ['status']),
        ),
        const SizedBox(height: 12),
        const MetaLiftNotice(
          title: 'Hỗ trợ quyết định',
          message: 'Insight và điểm chăm sóc do API trả về; nhân sự cần kiểm tra trước khi hành động.',
          icon: Icons.auto_awesome_outlined,
        ),
        const SizedBox(height: 14),
        if (_loading)
          const MetaLiftLoadingState()
        else if (_error != null)
          MetaLiftNotice(
            title: 'Không tải được phân tích',
            message: _error!,
            kind: MetaLiftStatusKind.error,
          )
        else if (rows.isEmpty)
          const MetaLiftEmptyState(
            title: 'Chưa có phân tích',
            message: 'Chưa có insight hoặc bằng chứng phân tích được trả về cho Lead này.',
            icon: Icons.auto_awesome_outlined,
          )
        else ...[
          if (latest.isNotEmpty) ...[
            const MetaLiftSectionTitle('Điểm và cảm nhận'),
            const SizedBox(height: 8),
            _InsightSummaryCard(data: latest),
          ],
          if (audioRef.isNotEmpty) ...[
            const SizedBox(height: 14),
            _AnalysisAudioCard(
              isPlaying: _playing,
              onTap: _playing ? _player.pause : () => _playAudio(audioRef),
            ),
          ],
          if (transcript.isNotEmpty) ...[
            const SizedBox(height: 14),
            MetaLiftCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const MetaLiftSectionTitle('Nội dung hội thoại'),
                  const SizedBox(height: 8),
                  Text(transcript, style: const TextStyle(height: 1.5)),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          MetaLiftSectionTitle(
            insightRows.isNotEmpty
                ? 'Phân tích theo lần ghi nhận'
                : 'Đánh giá chăm sóc',
          ),
          const SizedBox(height: 8),
          for (final row in rows) ...[
            WorkspaceRecordCard(data: row),
            const SizedBox(height: 9),
          ],
        ],
      ],
    );
  }
}

class _InsightSummaryCard extends StatelessWidget {
  const _InsightSummaryCard({required this.data});

  final Map<String, Object?> data;

  @override
  Widget build(BuildContext context) {
    final fields = WorkspaceData.visibleScalarFields(data);
    return WorkspaceSummaryCard(fields: fields);
  }
}

class _AnalysisAudioCard extends StatelessWidget {
  const _AnalysisAudioCard({required this.isPlaying, required this.onTap});

  final bool isPlaying;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => MetaLiftCard(
    color: const Color(0xFF18181A),
    child: Row(
      children: [
        const Icon(
          Icons.graphic_eq_rounded,
          color: Color(0xFFE5B84B),
          size: 26,
        ),
        const SizedBox(width: 11),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bản ghi hội thoại',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Media được cấp quyền từ máy chủ',
                style: TextStyle(color: Color(0xFFB9B9BE), fontSize: 11),
              ),
            ],
          ),
        ),
        IconButton.filledTonal(
          onPressed: onTap,
          icon: Icon(
            isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
          ),
        ),
      ],
    ),
  );
}
