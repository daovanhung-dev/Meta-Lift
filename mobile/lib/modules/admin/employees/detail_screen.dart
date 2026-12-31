import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/admin/admin_models.dart';
import 'package:metalift_mobile/modules/admin/employees/controller.dart';
import 'package:metalift_mobile/modules/admin/employees/responsibility_panel.dart';
import 'package:metalift_mobile/modules/admin/shared/widgets.dart';
import 'package:metalift_mobile/modules/shared/site_workflow_controller.dart';

/// Hồ sơ nhân viên kèm phân quyền chức trách, KPI, đánh giá và ghi âm cuộc gọi.
class AdminEmployeeDetailScreen extends StatefulWidget {
  /// Tạo màn chi tiết nhân viên.
  const AdminEmployeeDetailScreen({
    required this.controller,
    required this.siteWorkflow,
    required this.employeeId,
    required this.canManageResponsibilities,
    super.key,
  });

  final AdminEmployeesController controller;
  final SiteWorkflowController siteWorkflow;
  final String employeeId;
  final bool canManageResponsibilities;

  @override
  State<AdminEmployeeDetailScreen> createState() =>
      _AdminEmployeeDetailScreenState();
}

class _AdminEmployeeDetailScreenState extends State<AdminEmployeeDetailScreen> {
  final _player = AudioPlayer();
  StreamSubscription<PlayerState>? _playerStateSubscription;
  StreamSubscription<void>? _playerCompleteSubscription;
  AdminEmployeePageData? _data;
  String? _error;
  String? _audioError;
  String? _playingCommunicationId;
  String? _loadingCommunicationId;
  bool _loading = true;
  bool _savingProfile = false;
  bool _audioLoading = false;
  bool _isPlaying = false;

  @override
  void initState() {
    super.initState();
    _playerStateSubscription = _player.onPlayerStateChanged.listen((state) {
      if (mounted) setState(() => _isPlaying = state == PlayerState.playing);
    });
    _playerCompleteSubscription = _player.onPlayerComplete.listen((_) {
      if (mounted) {
        setState(() {
          _isPlaying = false;
          _playingCommunicationId = null;
        });
      }
    });
    unawaited(_load());
  }

  @override
  void dispose() {
    unawaited(_playerStateSubscription?.cancel());
    unawaited(_playerCompleteSubscription?.cancel());
    unawaited(_player.dispose());
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.controller.loadEmployee(widget.employeeId);
      if (mounted) setState(() => _data = data);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _editProfile(AdminEmployeeDetailModel employee) async {
    final draft = await showMlGlassSheet<({String displayName, String phone})>(
      context: context,
      title: 'Sửa thông tin nhân sự',
      subtitle: 'Cập nhật họ tên hiển thị và số điện thoại liên hệ.',
      builder: (_) => _EmployeeEditSheet(
        initialName: employee.displayName,
        initialPhone: employee.phone ?? '',
      ),
    );
    if (draft == null || !mounted) return;
    setState(() => _savingProfile = true);
    try {
      await widget.controller.updateEmployeeProfile(
        employeeId: employee.employeeId,
        displayName: draft.displayName,
        phone: draft.phone,
      );
      if (mounted) {
        showMlToast(
          context,
          'Đã cập nhật thông tin nhân sự.',
          kind: MlStatusKind.success,
        );
      }
      await _load();
    } catch (error) {
      if (mounted) {
        showMlToast(context, error.toString(), kind: MlStatusKind.error);
      }
    } finally {
      if (mounted) setState(() => _savingProfile = false);
    }
  }

  Future<void> _toggleRecording(AdminCommunicationModel communication) async {
    final id = communication.communicationId;
    if (_playingCommunicationId == id && _isPlaying) {
      await _player.pause();
      return;
    }
    if (_playingCommunicationId == id && !_audioLoading) {
      await _player.resume();
      return;
    }
    setState(() {
      _audioLoading = true;
      _loadingCommunicationId = id;
      _audioError = null;
    });
    try {
      await _player.stop();
      final detail = await widget.controller.loadCommunication(id);
      final mediaRef = detail.audioRef;
      if (!detail.recordingAvailable || mediaRef == null || mediaRef.isEmpty) {
        throw const AdminApiException('Bản ghi âm không còn khả dụng.');
      }
      final mediaUrl = await widget.controller.loadMediaUrl(mediaRef);
      await _player.play(UrlSource(mediaUrl.toString()));
      if (mounted) setState(() => _playingCommunicationId = id);
    } catch (error) {
      if (mounted) {
        setState(() {
          _playingCommunicationId = null;
          _loadingCommunicationId = null;
          _audioError = error.toString();
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _audioLoading = false;
          _loadingCommunicationId = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final employee = data?.employee;

    return MlPageScaffold(
      title: employee?.displayName ?? 'Hồ sơ nhân sự',
      subtitle: employee == null
          ? null
          : '${employee.role == 'SALE' ? 'Nhân viên Sale' : 'Kỹ thuật viên'}${employee.phone == null ? '' : ' • ${employee.phone}'}',
      onBack: () => context.pop(),
      onRefresh: _load,
      actions: [
        if (employee != null)
          MlIconChip(
            icon: Icons.edit_outlined,
            tooltip: 'Sửa thông tin',
            tinted: true,
            onPressed: _savingProfile ? null : () => _editProfile(employee),
          ),
        MlIconChip(
          icon: Icons.refresh_rounded,
          tooltip: 'Làm mới',
          onPressed: _loading ? null : _load,
        ),
      ],
      children: [
        if (_loading && data == null)
          const MlLoadingState(label: 'Đang tải hồ sơ nhân sự…')
        else if (_error != null && data == null)
          MlErrorState(message: _error!, onRetry: _load)
        else if (data != null && employee != null) ...[
          MlHeroCard(
            eyebrow: employee.role == 'SALE'
                ? 'Nhân viên Sale'
                : 'Kỹ thuật viên',
            title: employee.displayName,
            subtitle: employee.phone ?? 'Chưa cập nhật số điện thoại',
            trailing: MlStatusBadge(
              label: employee.isActive ? 'Hoạt động' : 'Đã khóa',
              kind: employee.isActive
                  ? MlStatusKind.success
                  : MlStatusKind.neutral,
            ),
            bottom: MlButton(
              label: 'Sửa thông tin & số điện thoại',
              icon: Icons.edit_outlined,
              size: MlButtonSize.compact,
              isBusy: _savingProfile,
              onPressed: () => _editProfile(employee),
            ),
          ),
          const SizedBox(height: MlSpacing.lg),
          _EmployeeSummaryGrid(data: data),
          const SizedBox(height: MlSpacing.lg),
          AdminEmployeeResponsibilityPanel(
            controller: widget.siteWorkflow,
            employeeId: employee.employeeId,
            canManage: widget.canManageResponsibilities,
          ),
          if (employee.role == 'SALE') ...[
            const SizedBox(height: MlSpacing.xl),
            MlSectionHeader(
              'Đánh giá chăm sóc',
              trailingText: '${data.careEvaluations.length} mẫu gần đây',
            ),
            if (data.careEvaluations.isEmpty)
              const MlEmptyState(
                title: 'Chưa có đánh giá chăm sóc',
                message:
                    'Điểm chăm sóc khách hàng của Sale sẽ hiển thị tại đây.',
                icon: Icons.fact_check_outlined,
              )
            else
              for (final evaluation in data.careEvaluations) ...[
                _CareEvaluationCard(evaluation: evaluation),
                const SizedBox(height: MlSpacing.sm),
              ],
            const SizedBox(height: MlSpacing.xl),
            MlSectionHeader(
              'Lịch sử cuộc gọi',
              trailingText: '${data.communications.length} cuộc gọi',
            ),
            if (data.communications.isEmpty)
              const MlEmptyState(
                title: 'Chưa có lịch sử cuộc gọi',
                message: 'Các bản ghi âm cuộc gọi tư vấn sẽ hiển thị tại đây.',
                icon: Icons.call_outlined,
              )
            else
              MlInsetGroup(
                children: [
                  for (final communication in data.communications)
                    _CommunicationRow(
                      communication: communication,
                      isPlaying:
                          _playingCommunicationId ==
                              communication.communicationId &&
                          _isPlaying,
                      isLoading:
                          _loadingCommunicationId ==
                          communication.communicationId,
                      onPlay: communication.recordingAvailable
                          ? () => _toggleRecording(communication)
                          : null,
                    ),
                ],
              ),
            if (_audioError != null) ...[
              const SizedBox(height: MlSpacing.md),
              MlBanner(message: _audioError!, kind: MlStatusKind.error),
            ],
          ] else ...[
            const SizedBox(height: MlSpacing.xl),
            MlSectionHeader(
              'Phản hồi khách hàng',
              trailingText: '${data.visitFeedback.length} lượt',
            ),
            if (data.visitFeedback.isEmpty)
              const MlEmptyState(
                title: 'Chưa có phản hồi khách hàng',
                message: 'Đánh giá từ khách hàng sau khảo sát và bảo trì sẽ hiển thị tại đây.',
                icon: Icons.star_outline_rounded,
              )
            else
              for (final feedback in data.visitFeedback) ...[
                _VisitFeedbackCard(feedback: feedback),
                const SizedBox(height: MlSpacing.sm),
              ],
          ],
          if (_error != null) ...[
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
}

class _EmployeeSummaryGrid extends StatelessWidget {
  const _EmployeeSummaryGrid({required this.data});

  final AdminEmployeePageData data;

  @override
  Widget build(BuildContext context) {
    final colors = context.ml.colors;
    final performance = data.employee.performance;
    final workload = data.employee.workload;
    final isSale = data.employee.role == 'SALE';
    final average = adminOptionalDouble(
      performance[isSale ? 'careEvaluationAverage' : 'feedbackAverage'],
    );
    final scoreCount = adminInt(
      performance[isSale ? 'careEvaluationCount' : 'feedbackCount'],
    );
    final overdueCount = adminInt(workload['overdueVisitCount']);

    return MlMetricGrid(
      items: [
        MlMetricData(
          label: isSale ? 'Điểm chăm sóc' : 'Điểm khách hàng',
          value: average == null
              ? '—'
              : isSale
              ? average.toStringAsFixed(1)
              : '${average.toStringAsFixed(1)} / 5',
          caption: '$scoreCount lượt đánh giá',
          icon: Icons.star_outline_rounded,
          accentColor: colors.gold,
        ),
        MlMetricData(
          label: isSale ? 'Lead phụ trách' : 'Lịch sắp tới',
          value:
              '${adminInt(workload[isSale ? 'leadCount' : 'upcomingVisitCount'])}',
          icon: isSale ? Icons.people_outline_rounded : Icons.event_outlined,
          accentColor: colors.accent,
        ),
        MlMetricData(
          label: 'Dự án hoạt động',
          value: '${adminInt(workload['activeProjectCount'])}',
          icon: Icons.apartment_outlined,
          accentColor: colors.systemGreen,
        ),
        if (!isSale)
          MlMetricData(
            label: 'Lịch quá hạn',
            value: '$overdueCount',
            icon: Icons.schedule_rounded,
            accentColor: overdueCount > 0
                ? colors.error
                : colors.secondaryLabel,
          ),
      ],
    );
  }
}

class _CareEvaluationCard extends StatelessWidget {
  const _CareEvaluationCard({required this.evaluation});

  final AdminCareEvaluationModel evaluation;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    return MlCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: colors.goldSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.fact_check_outlined,
              color: colors.gold,
              size: 19,
            ),
          ),
          const SizedBox(width: MlSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Đánh giá chăm sóc',
                  style: theme.typography.subheadEmphasized.copyWith(
                    color: colors.label,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  adminFormatDate(evaluation.evaluatedAt),
                  style: theme.typography.caption1.tabular.copyWith(
                    color: colors.secondaryLabel,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${evaluation.score.toStringAsFixed(1)} / ${evaluation.maxScore.toStringAsFixed(0)}',
                style: theme.typography.subheadEmphasized.tabular.copyWith(
                  color: colors.label,
                ),
              ),
              const SizedBox(height: 4),
              MlStatusBadge(
                label: evaluation.passed ? 'Đạt' : 'Cần xem lại',
                kind: evaluation.passed
                    ? MlStatusKind.success
                    : MlStatusKind.warning,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CommunicationRow extends StatelessWidget {
  const _CommunicationRow({
    required this.communication,
    required this.isPlaying,
    required this.isLoading,
    required this.onPlay,
  });

  final AdminCommunicationModel communication;
  final bool isPlaying;
  final bool isLoading;
  final VoidCallback? onPlay;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: colors.accentSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.call_outlined, size: 18, color: colors.accent),
          ),
          const SizedBox(width: MlSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  adminFormatDate(communication.occurredAt),
                  style: theme.typography.footnoteEmphasized.tabular.copyWith(
                    color: colors.label,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  communication.durationSeconds == null
                      ? communication.channel
                      : '${communication.channel} • ${communication.durationSeconds}s',
                  style: theme.typography.caption1.copyWith(
                    color: colors.secondaryLabel,
                  ),
                ),
              ],
            ),
          ),
          MlIconChip(
            icon: isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
            tooltip: onPlay == null
                ? 'Không có bản ghi âm'
                : isPlaying
                ? 'Tạm dừng ghi âm'
                : 'Nghe ghi âm',
            useGlass: false,
            tinted: isPlaying,
            onPressed: isLoading ? null : onPlay,
          ),
        ],
      ),
    );
  }
}

class _VisitFeedbackCard extends StatelessWidget {
  const _VisitFeedbackCard({required this.feedback});

  final AdminVisitFeedbackModel feedback;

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
              for (var i = 1; i <= 5; i++)
                Icon(
                  i <= feedback.rating
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  color: colors.gold,
                  size: 18,
                ),
              const SizedBox(width: 6),
              Text(
                '${feedback.rating} / 5',
                style: theme.typography.footnoteEmphasized.tabular.copyWith(
                  color: colors.label,
                ),
              ),
              const Spacer(),
              Text(
                adminFormatDate(feedback.submittedAt),
                style: theme.typography.caption2.tabular.copyWith(
                  color: colors.tertiaryLabel,
                ),
              ),
            ],
          ),
          if (feedback.comment?.isNotEmpty == true) ...[
            const SizedBox(height: 8),
            Text(
              feedback.comment!,
              style: theme.typography.footnote.copyWith(color: colors.label),
            ),
          ],
        ],
      ),
    );
  }
}

class _EmployeeEditSheet extends StatefulWidget {
  const _EmployeeEditSheet({
    required this.initialName,
    required this.initialPhone,
  });

  final String initialName;
  final String initialPhone;

  @override
  State<_EmployeeEditSheet> createState() => _EmployeeEditSheetState();
}

class _EmployeeEditSheetState extends State<_EmployeeEditSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController = TextEditingController(
    text: widget.initialName,
  );
  late final TextEditingController _phoneController = TextEditingController(
    text: widget.initialPhone,
  );

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _formKey,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MlTextField(
          controller: _nameController,
          label: 'Họ và tên *',
          validator: (value) =>
              value == null || value.trim().isEmpty ? 'Nhập họ và tên.' : null,
        ),
        const SizedBox(height: MlSpacing.md),
        MlTextField(
          controller: _phoneController,
          label: 'Số điện thoại',
          hint: 'VD: 0900000302 hoặc +84900000302',
          keyboardType: TextInputType.phone,
        ),
        const SizedBox(height: MlSpacing.lg),
        Row(
          children: [
            Expanded(
              child: MlButton(
                label: 'Hủy',
                variant: MlButtonVariant.secondary,
                onPressed: () => Navigator.pop(context),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: MlButton(
                label: 'Lưu thay đổi',
                icon: Icons.check_rounded,
                onPressed: () {
                  if (!_formKey.currentState!.validate()) return;
                  Navigator.pop(context, (
                    displayName: _nameController.text.trim(),
                    phone: _phoneController.text.trim(),
                  ));
                },
              ),
            ),
          ],
        ),
      ],
    ),
  );
}
