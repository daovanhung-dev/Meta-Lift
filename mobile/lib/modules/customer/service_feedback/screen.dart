import 'dart:async';

import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/customer/service_feedback/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';

/// Màn đánh giá buổi khảo sát/làm việc trực tiếp bằng 5 sao cảm ứng chuẩn Apple.
class CustomerServiceFeedbackScreen extends StatefulWidget {
  const CustomerServiceFeedbackScreen({
    required this.controller,
    required this.projectId,
    required this.siteVisitId,
    super.key,
  });

  final CustomerServiceFeedbackController controller;
  final String projectId;
  final String siteVisitId;

  @override
  State<CustomerServiceFeedbackScreen> createState() =>
      _CustomerServiceFeedbackScreenState();
}

class _CustomerServiceFeedbackScreenState
    extends State<CustomerServiceFeedbackScreen> {
  final _commentController = TextEditingController();
  Map<String, Object?> _detail = const {};
  int _rating = 0;
  bool _loading = true;
  bool _submitting = false;
  String? _error;
  String? _formError;
  String? _success;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final model = await widget.controller.loadFeature(
      'guest.site.visit.detail',
      pathParameters: {
        'projectId': widget.projectId,
        'siteVisitId': widget.siteVisitId,
      },
    );
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = model.error;
      _detail = WorkspaceData.asMap(model.data);
    });
  }

  Future<void> _submit() async {
    if (_rating < 1 || _rating > 5) {
      setState(() => _formError = 'Vui lòng chọn số sao từ 1 đến 5.');
      return;
    }
    setState(() {
      _submitting = true;
      _formError = null;
      _success = null;
    });
    final comment = _commentController.text.trim();
    final result = await widget.controller.submitModel(
      'guest.site.visit.feedback',
      pathParameters: {
        'projectId': widget.projectId,
        'siteVisitId': widget.siteVisitId,
      },
      data: {
        'rating': _rating,
        if (comment.isNotEmpty) 'comment': comment,
      },
    );
    if (!mounted) return;
    if (result.error != null) {
      setState(() {
        _submitting = false;
        _formError = result.error;
      });
      return;
    }
    setState(() {
      _submitting = false;
      _success = 'Cảm ơn bạn đã gửi đánh giá dịch vụ Meta Lift.';
    });
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final purpose = WorkspaceData.firstValue(_detail, const [
      'purpose',
      'visitType',
      'projectName',
      'title',
    ]);
    final visitedAt = WorkspaceData.firstValue(_detail, const [
      'visitedAt',
      'scheduledAt',
    ]);
    final existingFeedback = _extractFeedback(_detail);

    return MlPageScaffold(
      title: 'Đánh giá dịch vụ',
      subtitle: 'Chia sẻ mức độ hài lòng của bạn về buổi làm việc vừa qua.',
      onRefresh: _load,
      children: [
        if (_loading)
          const MlLoadingState(label: 'Đang tải thông tin buổi làm việc…')
        else if (_error != null)
          MlErrorState(message: _error!, onRetry: _load)
        else ...[
          if (_success != null) ...[
            MlBanner(message: _success!, kind: MlStatusKind.success),
            const SizedBox(height: MlSpacing.md),
          ],
          MlHeroCard(
            eyebrow: 'Trải nghiệm khách hàng',
            title: purpose.isEmpty
                ? 'Buổi khảo sát công trình'
                : WorkspaceData.humanizeValue(purpose),
            subtitle: visitedAt.isEmpty
                ? null
                : WorkspaceData.humanizeValue(visitedAt),
            trailing: MlStatusBadge(
              label: WorkspaceData.humanizeValue(
                WorkspaceData.firstValue(_detail, const ['status']),
              ),
              kind: mlStatusKindFrom(_detail['status']),
            ),
          ),
          const SizedBox(height: MlSpacing.lg),
          if (existingFeedback != null)
            MlCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Đánh giá của bạn',
                          style: theme.typography.headline.copyWith(
                            color: colors.label,
                          ),
                        ),
                      ),
                      MlStatusBadge(
                        label: '${existingFeedback['rating']}/5 sao',
                        kind: MlStatusKind.success,
                      ),
                    ],
                  ),
                  const SizedBox(height: MlSpacing.md),
                  MlStarRatingInput(
                    rating: int.tryParse('${existingFeedback['rating']}') ?? 0,
                    readOnly: true,
                    onChanged: null,
                  ),
                  if (WorkspaceData.firstValue(existingFeedback, const [
                    'comment',
                  ]).isNotEmpty) ...[
                    const SizedBox(height: MlSpacing.md),
                    Text(
                      WorkspaceData.firstValue(existingFeedback, const [
                        'comment',
                      ]),
                      style: theme.typography.subhead.copyWith(
                        color: colors.label,
                      ),
                    ),
                  ],
                ],
              ),
            )
          else
            MlCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Bạn đánh giá buổi làm việc này thế nào?',
                    textAlign: TextAlign.center,
                    style: theme.typography.headline.copyWith(
                      color: colors.label,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Mỗi buổi làm việc hoàn tất được gửi một lần đánh giá.',
                    textAlign: TextAlign.center,
                    style: theme.typography.caption1.copyWith(
                      color: colors.secondaryLabel,
                    ),
                  ),
                  const SizedBox(height: MlSpacing.lg),
                  MlStarRatingInput(
                    rating: _rating,
                    onChanged: _submitting
                        ? null
                        : (star) => setState(() {
                            _rating = star;
                            _formError = null;
                          }),
                  ),
                  const SizedBox(height: MlSpacing.lg),
                  MlTextField(
                    controller: _commentController,
                    label: 'Nhận xét (tùy chọn)',
                    hint: 'Chia sẻ cảm nhận về thái độ phục vụ và chuyên môn…',
                    maxLines: 4,
                    minLines: 3,
                  ),
                  if (_formError != null) ...[
                    const SizedBox(height: MlSpacing.sm),
                    MlBanner(message: _formError!, kind: MlStatusKind.error),
                  ],
                  const SizedBox(height: MlSpacing.lg),
                  MlButton(
                    label: 'Gửi đánh giá',
                    icon: Icons.send_rounded,
                    isBusy: _submitting,
                    expand: true,
                    onPressed: _submit,
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }

  Map<String, Object?>? _extractFeedback(Map<String, Object?> detail) {
    for (final key in const ['feedback', 'myFeedback']) {
      if (detail[key] is Map) {
        final map = WorkspaceData.asMap(detail[key]);
        if (map.containsKey('rating')) return map;
      }
    }
    for (final entry in detail.entries) {
      if (entry.value is List) {
        for (final item in entry.value as List) {
          if (item is Map) {
            final map = WorkspaceData.asMap(item);
            if (map.containsKey('rating')) return map;
          }
        }
      }
    }
    return null;
  }
}
