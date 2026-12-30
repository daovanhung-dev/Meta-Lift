import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/modules/admin/admin_models.dart';
import 'package:metalift_mobile/modules/admin/employees/controller.dart';
import 'package:metalift_mobile/modules/admin/employees/responsibility_panel.dart';
import 'package:metalift_mobile/modules/admin/shared/widgets.dart';
import 'package:metalift_mobile/modules/shared/site_workflow_controller.dart';

/// Hồ sơ nhân viên kèm đánh giá và ghi âm có quyền truy cập từ backend.
class AdminEmployeeDetailScreen extends StatefulWidget {
  /// Tạo màn chi tiết nhân viên.
  const AdminEmployeeDetailScreen({
    required this.controller,
    required this.siteWorkflow,
    required this.employeeId,
    required this.canManageResponsibilities,
    super.key,
  });

  /// Controller API Admin.
  final AdminEmployeesController controller;
  final SiteWorkflowController siteWorkflow;

  /// ID nhân viên.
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
      if (mounted) {
        setState(() => _isPlaying = state == PlayerState.playing);
      }
    });
    _playerCompleteSubscription = _player.onPlayerComplete.listen((_) {
      if (mounted) {
        setState(() {
          _isPlaying = false;
          _playingCommunicationId = null;
        });
      }
    });
    _load();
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
      if (mounted) {
        setState(() => _data = data);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = error.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _editProfile(AdminEmployeeDetailModel employee) async {
    final draft = await showDialog<({String displayName, String phone})>(
      context: context,
      builder: (_) => _EmployeeEditDialog(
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã cập nhật thông tin nhân sự.')),
        );
      }
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString())),
        );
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
      if (mounted) {
        setState(() => _playingCommunicationId = id);
      }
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
    return AdminPageContainer(
      children: [
        AdminDetailHeader(onBack: () => context.pop()),
        const SizedBox(height: 10),
        if (_loading && data == null)
          const AdminStateMessage(
            message: 'Đang tải hồ sơ nhân sự…',
            isLoading: true,
          )
        else if (_error != null && data == null)
          AdminStateMessage(message: _error!, onRetry: _load)
        else if (data != null && employee != null) ...[
          _EmployeeHero(employee: employee),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _savingProfile ? null : () => _editProfile(employee),
              icon: _savingProfile
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.edit_outlined),
              label: const Text('Sửa thông tin & số điện thoại'),
            ),
          ),
          const SizedBox(height: 12),
          AdminEmployeeResponsibilityPanel(
            controller: widget.siteWorkflow,
            employeeId: employee.employeeId,
            canManage: widget.canManageResponsibilities,
          ),
          const SizedBox(height: 16),
          _EmployeeSummary(data: data),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: null,
            icon: const Icon(Icons.lock_outline_rounded),
            label: const Text('Góp ý AI chưa được hỗ trợ'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AdminDesignColors.text,
              side: const BorderSide(color: AdminDesignColors.border),
              minimumSize: const Size.fromHeight(44),
              shape: const StadiumBorder(),
            ),
          ),
          const Padding(
            padding: EdgeInsets.only(top: 5),
            child: Text(
              'Backend chưa có API lưu góp ý trên hồ sơ nhân sự.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AdminDesignColors.secondaryText,
                fontSize: 10,
              ),
            ),
          ),
          if (employee.role == 'SALE') ...[
            const SizedBox(height: 22),
            AdminSectionHeader(
              title: 'Đánh giá chăm sóc',
              trailing: '${data.careEvaluations.length} mẫu gần đây',
            ),
            const SizedBox(height: 9),
            if (data.careEvaluations.isEmpty)
              const AdminStateMessage(
                message: 'Chưa có đánh giá chăm sóc từ backend.',
              )
            else
              for (final evaluation in data.careEvaluations) ...[
                _CareEvaluationCard(evaluation: evaluation),
                const SizedBox(height: 8),
              ],
            const SizedBox(height: 13),
            AdminSectionHeader(
              title: 'Lịch sử cuộc gọi',
              trailing: '${data.communications.length} cuộc gọi',
            ),
            const SizedBox(height: 9),
            if (data.communications.isEmpty)
              const AdminStateMessage(
                message:
                    'Chưa có cuộc gọi trong các lead được đánh giá gần đây.',
              )
            else
              AdminCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (
                      var index = 0;
                      index < data.communications.length;
                      index++
                    )
                      _CommunicationRow(
                        communication: data.communications[index],
                        isPlaying:
                            _playingCommunicationId ==
                                data.communications[index].communicationId &&
                            _isPlaying,
                        isLoading:
                            _loadingCommunicationId ==
                            data.communications[index].communicationId,
                        isLast: index == data.communications.length - 1,
                        onPlay: data.communications[index].recordingAvailable
                            ? () => _toggleRecording(data.communications[index])
                            : null,
                      ),
                  ],
                ),
              ),
            if (_audioError != null) ...[
              const SizedBox(height: 8),
              Text(
                _audioError!,
                style: const TextStyle(
                  color: AdminDesignColors.danger,
                  fontSize: 12,
                ),
              ),
            ],
          ] else ...[
            const SizedBox(height: 22),
            AdminSectionHeader(
              title: 'Phản hồi khách hàng',
              trailing: '${data.visitFeedback.length} lượt',
            ),
            const SizedBox(height: 9),
            if (data.visitFeedback.isEmpty)
              const AdminStateMessage(
                message: 'Chưa có phản hồi khách hàng cho kỹ thuật này.',
              )
            else
              for (final feedback in data.visitFeedback) ...[
                _VisitFeedbackCard(feedback: feedback),
                const SizedBox(height: 8),
              ],
          ],
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              'Làm mới thất bại: $_error',
              style: const TextStyle(
                color: AdminDesignColors.danger,
                fontSize: 12,
              ),
            ),
          ],
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Làm mới hồ sơ'),
            ),
          ),
        ],
      ],
    );
  }
}

class _EmployeeEditDialog extends StatefulWidget {
  const _EmployeeEditDialog({
    required this.initialName,
    required this.initialPhone,
  });

  final String initialName;
  final String initialPhone;

  @override
  State<_EmployeeEditDialog> createState() => _EmployeeEditDialogState();
}

class _EmployeeEditDialogState extends State<_EmployeeEditDialog> {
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
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Sửa thông tin nhân sự'),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Họ và tên *'),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Nhập họ và tên.'
                    : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Số điện thoại',
                  hintText: 'VD: 0900000302 hoặc +84900000302',
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.pop(context, (
              displayName: _nameController.text.trim(),
              phone: _phoneController.text.trim(),
            ));
          },
          child: const Text('Lưu thay đổi'),
        ),
      ],
    );
  }
}

class _EmployeeHero extends StatelessWidget {
  const _EmployeeHero({required this.employee});

  final AdminEmployeeDetailModel employee;

  @override
  Widget build(BuildContext context) {
    final isSale = employee.role == 'SALE';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AdminDesignColors.darkSurface,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: const Color(0xFF343438),
                child: Icon(
                  isSale ? Icons.support_agent : Icons.engineering_outlined,
                  color: AdminDesignColors.gold,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      employee.displayName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${isSale ? 'Sale' : 'Kỹ thuật'}${employee.phone == null ? '' : ' • ${employee.phone}'}',
                      style: const TextStyle(
                        color: Color(0xFFD1D1D4),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              AdminStatusBadge(
                label: employee.isActive ? 'Hoạt động' : 'Đã khóa',
                kind: employee.isActive
                    ? AdminStatusKind.success
                    : AdminStatusKind.neutral,
              ),
            ],
          ),
          const SizedBox(height: 13),
          const Text(
            'Hồ sơ và chỉ số do backend cung cấp',
            style: TextStyle(color: Color(0xFFD1D1D4), fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _EmployeeSummary extends StatelessWidget {
  const _EmployeeSummary({required this.data});

  final AdminEmployeePageData data;

  @override
  Widget build(BuildContext context) {
    final performance = data.employee.performance;
    final workload = data.employee.workload;
    final isSale = data.employee.role == 'SALE';
    final average = adminOptionalDouble(
      performance[isSale ? 'careEvaluationAverage' : 'feedbackAverage'],
    );
    final scoreCount = adminInt(
      performance[isSale ? 'careEvaluationCount' : 'feedbackCount'],
    );
    return AdminCard(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _SummaryMetric(
                  label: isSale ? 'Điểm chăm sóc' : 'Điểm khách hàng',
                  value: average == null
                      ? 'Chưa có'
                      : isSale
                      ? average.toStringAsFixed(1)
                      : '${average.toStringAsFixed(1)} / 5',
                ),
              ),
              Expanded(
                child: _SummaryMetric(
                  label: 'Số đánh giá',
                  value: '$scoreCount',
                ),
              ),
            ],
          ),
          const Divider(height: 23),
          Row(
            children: [
              Expanded(
                child: _SummaryMetric(
                  label: isSale ? 'Lead phụ trách' : 'Lịch sắp tới',
                  value:
                      '${adminInt(workload[isSale ? 'leadCount' : 'upcomingVisitCount'])}',
                ),
              ),
              Expanded(
                child: _SummaryMetric(
                  label: 'Dự án hoạt động',
                  value: '${adminInt(workload['activeProjectCount'])}',
                ),
              ),
            ],
          ),
          if (!isSale) ...[
            const Divider(height: 23),
            Align(
              alignment: Alignment.centerLeft,
              child: _SummaryMetric(
                label: 'Lịch khảo sát quá hạn',
                value: '${adminInt(workload['overdueVisitCount'])}',
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(
          color: AdminDesignColors.secondaryText,
          fontSize: 11,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        value,
        style: const TextStyle(
          color: AdminDesignColors.text,
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
      ),
    ],
  );
}

class _CareEvaluationCard extends StatelessWidget {
  const _CareEvaluationCard({required this.evaluation});

  final AdminCareEvaluationModel evaluation;

  @override
  Widget build(BuildContext context) => AdminCard(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    child: Row(
      children: [
        const Icon(Icons.fact_check_outlined, color: AdminDesignColors.gold),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Lead ${_shortId(evaluation.leadId)}',
                style: const TextStyle(
                  color: AdminDesignColors.text,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                adminFormatDate(evaluation.evaluatedAt),
                style: const TextStyle(
                  color: AdminDesignColors.secondaryText,
                  fontSize: 11,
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
              style: const TextStyle(
                color: AdminDesignColors.text,
                fontWeight: FontWeight.w700,
              ),
            ),
            AdminStatusBadge(
              label: evaluation.passed ? 'Đạt' : 'Cần xem lại',
              kind: evaluation.passed
                  ? AdminStatusKind.success
                  : AdminStatusKind.warning,
            ),
          ],
        ),
      ],
    ),
  );
}

class _CommunicationRow extends StatelessWidget {
  const _CommunicationRow({
    required this.communication,
    required this.isPlaying,
    required this.isLoading,
    required this.isLast,
    required this.onPlay,
  });

  final AdminCommunicationModel communication;
  final bool isPlaying;
  final bool isLoading;
  final bool isLast;
  final VoidCallback? onPlay;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            const CircleAvatar(
              radius: 17,
              backgroundColor: Color(0xFFE8F2FF),
              child: Icon(
                Icons.call_outlined,
                size: 17,
                color: AdminDesignColors.blue,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    adminFormatDate(communication.occurredAt),
                    style: const TextStyle(
                      color: AdminDesignColors.text,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    communication.durationSeconds == null
                        ? communication.channel
                        : '${communication.channel} • ${communication.durationSeconds}s',
                    style: const TextStyle(
                      color: AdminDesignColors.secondaryText,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: onPlay == null
                  ? 'Không có bản ghi âm'
                  : isPlaying
                  ? 'Tạm dừng ghi âm'
                  : 'Nghe ghi âm',
              onPressed: onPlay,
              icon: isLoading
                  ? const SizedBox.square(
                      dimension: 17,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      isPlaying
                          ? Icons.pause_circle_outline
                          : Icons.play_circle_outline,
                      color: onPlay == null
                          ? AdminDesignColors.secondaryText
                          : AdminDesignColors.text,
                    ),
            ),
          ],
        ),
      ),
      if (!isLast)
        const Divider(
          height: 1,
          indent: 14,
          endIndent: 14,
          color: AdminDesignColors.border,
        ),
    ],
  );
}

class _VisitFeedbackCard extends StatelessWidget {
  const _VisitFeedbackCard({required this.feedback});

  final AdminVisitFeedbackModel feedback;

  @override
  Widget build(BuildContext context) => AdminCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.star, color: AdminDesignColors.gold, size: 18),
            const SizedBox(width: 5),
            Text(
              '${feedback.rating} / 5',
              style: const TextStyle(
                color: AdminDesignColors.text,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            Text(
              adminFormatDate(feedback.submittedAt),
              style: const TextStyle(
                color: AdminDesignColors.secondaryText,
                fontSize: 10,
              ),
            ),
          ],
        ),
        if (feedback.comment?.isNotEmpty == true) ...[
          const SizedBox(height: 9),
          Text(
            feedback.comment!,
            style: const TextStyle(
              color: AdminDesignColors.text,
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ],
      ],
    ),
  );
}

String _shortId(String value) =>
    value.length <= 8 ? value : value.substring(0, 8);
