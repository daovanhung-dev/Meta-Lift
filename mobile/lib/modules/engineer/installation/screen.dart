import 'dart:async';

import 'package:flutter/material.dart';
import 'package:metalift_mobile/core/constants/meta_lift_design_tokens.dart';
import 'package:metalift_mobile/modules/engineer/installation/controller.dart';
import 'package:metalift_mobile/modules/shared/meta_lift_components.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// Kế hoạch, thỏa thuận, checklist và milestone lắp đặt theo API Engineer.
class EngineerInstallationScreen extends StatefulWidget {
  /// Tạo màn lắp đặt theo Project đang được phân công.
  const EngineerInstallationScreen({
    required this.controller,
    required this.projectId,
    super.key,
  });

  final EngineerInstallationController controller;
  final String projectId;

  @override
  State<EngineerInstallationScreen> createState() =>
      _EngineerInstallationScreenState();
}

class _EngineerInstallationScreenState
    extends State<EngineerInstallationScreen> {
  final _agreedStart = TextEditingController();
  final _agreedDays = TextEditingController();
  Object? _plan;
  bool _loading = true;
  String? _busyKey;
  String? _error;
  String? _notice;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _agreedStart.dispose();
    _agreedDays.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.controller.read(
        'engineer.installation.plan',
        pathParameters: {'projectId': widget.projectId},
      );
      final plan = WorkspaceData.asMap(data);
      if (mounted) {
        setState(() {
          _plan = data;
          _agreedStart.text = WorkspaceData.firstValue(plan, const [
            'agreedStart',
          ]);
          _agreedDays.text = WorkspaceData.firstValue(plan, const [
            'agreedDays',
          ]);
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Map<String, Object?>> _milestones() {
    final value = WorkspaceData.asMap(_plan)['milestones'];
    if (value is! List) return const [];
    return value.map(WorkspaceData.asMap).toList(growable: false);
  }

  bool _complete(Map<String, Object?> value) =>
      WorkspaceData.firstValue(value, const ['completedAt']).isNotEmpty;

  bool _isApplicable(Map<String, Object?> value) =>
      value['applicable'] != false;

  bool _hasIncompleteRequiredItems(Map<String, Object?> milestone) {
    final items = milestone['checklistItems'];
    if (items is! List) return true;
    return items
        .map(WorkspaceData.asMap)
        .any(
          (item) =>
              item['required'] == true &&
              _isApplicable(item) &&
              !_complete(item),
        );
  }

  bool _canCompleteMilestone(Map<String, Object?> milestone) =>
      !_complete(milestone) &&
      _busyKey == null &&
      !_hasIncompleteRequiredItems(milestone);

  Future<void> _saveAgreement() async {
    final start = _agreedStart.text.trim();
    final days = int.tryParse(_agreedDays.text.trim());
    if (DateTime.tryParse(start) == null || days == null || days <= 0) {
      setState(() => _error = 'Nhập ngày bắt đầu hợp lệ và số ngày lớn hơn 0.');
      return;
    }
    await _submit('agreement', () async {
      await widget.controller.submit(
        'engineer.installation.agreement.update',
        pathParameters: {'projectId': widget.projectId},
        data: {'agreedStart': start, 'agreedDays': days},
      );
    }, success: 'Thời gian lắp đặt đã được máy chủ lưu.');
  }

  Future<void> _recordProgress() async {
    final planId = WorkspaceData.firstValue(WorkspaceData.asMap(_plan), const [
      'installationPlanId',
    ]);
    if (planId.isEmpty) {
      setState(
        () => _error = 'Lưu thỏa thuận để máy chủ tạo InstallationPlan trước.',
      );
      return;
    }
    const action = WorkspaceFormAction(
      label: 'Ghi nhật ký tiến độ',
      endpointKey: 'engineer.installation.progress.create',
      pathParameterFields: {'installationPlanId': 'installationPlanId'},
      fields: [
        WorkspaceFormField(
          keyName: 'details',
          label: 'Nội dung cập nhật',
          required: true,
          multiline: true,
        ),
      ],
    );
    final values = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (context) => const WorkspaceActionDialog(action: action),
    );
    if (values == null || !mounted) return;
    await _submit('progress', () async {
      await widget.controller.submit(
        action.endpointKey,
        pathParameters: {'installationPlanId': planId},
        data: values,
      );
    }, success: 'Nhật ký tiến độ đã được máy chủ lưu.');
  }

  Future<void> _completeItem(
    Map<String, Object?> milestone,
    Map<String, Object?> item,
  ) async {
    final milestoneId = WorkspaceData.firstValue(milestone, const [
      'milestoneId',
    ]);
    final itemId = WorkspaceData.firstValue(item, const ['itemId']);
    if (milestoneId.isEmpty || itemId.isEmpty) return;
    final approved = await _confirm(
      'Hoàn thành ${WorkspaceData.firstValue(item, const ['description', 'code'])}?',
    );
    if (!approved) return;
    await _submit('item:$itemId', () async {
      await widget.controller.submit(
        'engineer.installation.checklist.complete',
        pathParameters: {'milestoneId': milestoneId, 'itemId': itemId},
      );
    }, success: 'Checklist item đã được máy chủ hoàn thành.');
  }

  Future<void> _completeMilestone(Map<String, Object?> milestone) async {
    final id = WorkspaceData.firstValue(milestone, const ['milestoneId']);
    if (id.isEmpty) return;
    if (_hasIncompleteRequiredItems(milestone)) {
      setState(
        () => _error = 'Hoàn tất mọi checklist bắt buộc trước khi chốt mốc.',
      );
      return;
    }
    final approved = await _confirm(
      'Xác nhận hoàn thành mốc ${WorkspaceData.firstValue(milestone, const ['name'])}?',
    );
    if (!approved) return;
    await _submit('milestone:$id', () async {
      await widget.controller.submit(
        'engineer.installation.milestone.complete',
        pathParameters: {'milestoneId': id},
      );
    }, success: 'Milestone đã được máy chủ chốt.');
  }

  Future<void> _completePlan() async {
    final plan = WorkspaceData.asMap(_plan);
    final planId = WorkspaceData.firstValue(plan, const ['installationPlanId']);
    final requiredMilestones = _milestones().where(
      (milestone) => milestone['required'] == true,
    );
    if (planId.isEmpty || requiredMilestones.any((item) => !_complete(item))) {
      setState(
        () => _error = 'Hoàn thành toàn bộ milestone bắt buộc trước khi chốt.',
      );
      return;
    }
    final approved = await _confirm('Chốt hoàn thành kế hoạch lắp đặt?');
    if (!approved) return;
    await _submit('plan', () async {
      await widget.controller.submit(
        'engineer.installation.plan.complete',
        pathParameters: {'installationPlanId': planId},
      );
    }, success: 'Kế hoạch lắp đặt đã được máy chủ chốt.');
  }

  Future<bool> _confirm(String text) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Xác nhận thao tác'),
          content: Text(text),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Quay lại'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Xác nhận'),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _submit(
    String key,
    Future<void> Function() work, {
    required String success,
  }) async {
    setState(() {
      _busyKey = key;
      _error = null;
      _notice = null;
    });
    try {
      await work();
      if (mounted) {
        setState(() => _notice = success);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(success)));
      }
      await _load();
    } catch (error) {
      if (mounted) {
        final message = error.toString();
        setState(() => _error = message);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) setState(() => _busyKey = null);
    }
  }

  Future<void> _chooseStartDate() async {
    final parsed = DateTime.tryParse(_agreedStart.text.trim());
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: parsed != null && parsed.isAfter(now) ? parsed : now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 10),
    );
    if (date != null && mounted) {
      _agreedStart.text =
          '${date.year.toString().padLeft(4, '0')}-'
          '${date.month.toString().padLeft(2, '0')}-'
          '${date.day.toString().padLeft(2, '0')}';
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final plan = WorkspaceData.asMap(_plan);
    final milestones = _milestones();
    final isComplete = _complete(plan);
    final requiredMilestones = milestones.where(
      (milestone) => milestone['required'] == true,
    );
    final canCompletePlan =
        plan.isNotEmpty && requiredMilestones.every(_complete) && !isComplete;
    final checklistItems = milestones
        .expand(
          (milestone) =>
              (milestone['checklistItems'] is List
                      ? milestone['checklistItems'] as List
                      : const <Object?>[])
                  .whereType<Map<String, Object?>>(),
        )
        .toList(growable: false);
    final applicableItems = checklistItems.where(_isApplicable).toList();
    final completedItems = applicableItems.where(_complete).length;
    final rawProgress = plan['progressPercent'];
    final progress = rawProgress is num
        ? rawProgress.toDouble()
        : applicableItems.isEmpty
        ? null
        : completedItems * 100 / applicableItems.length;
    return MetaLiftPage(
      title: 'Lắp đặt',
      subtitle: 'Project ${widget.projectId}',
      bottomNavigationBar: !_loading
          ? SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                child: MetaLiftPrimaryButton(
                  label: plan.isEmpty
                      ? 'Lưu thời gian lắp đặt'
                      : isComplete
                      ? 'Đã hoàn thành lắp đặt'
                      : 'Chốt hoàn thành',
                  icon: plan.isEmpty
                      ? Icons.event_available_outlined
                      : Icons.verified_outlined,
                  isBusy: _busyKey == 'agreement' || _busyKey == 'plan',
                  onPressed: plan.isEmpty
                      ? _saveAgreement
                      : canCompletePlan
                      ? _completePlan
                      : null,
                ),
              ),
            )
          : null,
      children: [
        WorkspaceHeroCard(
          eyebrow: 'Tiến độ lắp đặt',
          title:
              WorkspaceData.firstValue(plan, const [
                'projectName',
                'name',
              ]).isEmpty
              ? 'Công trình ${widget.projectId}'
              : WorkspaceData.firstValue(plan, const ['projectName', 'name']),
          message: checklistItems.isEmpty
              ? 'Checklist do backend trả về sẽ hiển thị sau khi có kế hoạch.'
              : '$completedItems / ${checklistItems.length} hạng mục hoàn thành',
          progress: progress,
          status: isComplete ? 'COMPLETED' : null,
        ),
        const SizedBox(height: 14),
        if (plan.isNotEmpty) ...[
          _InstallationScheduleCard(plan: plan),
          const SizedBox(height: 12),
        ],
        if (_loading)
          const MetaLiftLoadingState(label: 'Đang tải kế hoạch lắp đặt…')
        else if (_error != null && _plan == null) ...[
          MetaLiftNotice(
            title: 'Chưa có kế hoạch lắp đặt',
            message:
                'Backend tạo InstallationPlan khi Project vào giai đoạn INSTALLATION. ${_error!}',
            kind: MetaLiftStatusKind.warning,
          ),
          const SizedBox(height: 12),
          const MetaLiftSectionTitle('Thời gian thống nhất'),
          const SizedBox(height: 8),
          MetaLiftTextField(
            controller: _agreedStart,
            label: 'Ngày bắt đầu',
            readOnly: true,
            onTap: _chooseStartDate,
          ),
          const SizedBox(height: 8),
          MetaLiftTextField(
            controller: _agreedDays,
            label: 'Số ngày dự kiến',
            keyboardType: TextInputType.number,
          ),
        ] else if (plan.isNotEmpty) ...[
          WorkspaceSummaryCard(fields: WorkspaceData.visibleScalarFields(plan)),
          const SizedBox(height: 12),
          const MetaLiftSectionTitle('Thời gian thống nhất'),
          const SizedBox(height: 8),
          MetaLiftTextField(
            controller: _agreedStart,
            label: 'Ngày bắt đầu',
            readOnly: true,
            onTap: _chooseStartDate,
          ),
          const SizedBox(height: 8),
          MetaLiftTextField(
            controller: _agreedDays,
            label: 'Số ngày dự kiến',
            keyboardType: TextInputType.number,
          ),
          if (!isComplete) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _busyKey == null ? _saveAgreement : null,
              icon: const Icon(Icons.save_outlined),
              label: const Text('Lưu thời gian thống nhất'),
            ),
          ],
          const SizedBox(height: 18),
          MetaLiftSectionTitle(
            'Checklist lắp đặt ($completedItems/${applicableItems.length} đạt)',
          ),
          const SizedBox(height: 10),
          for (final milestone in milestones) ...[
            MetaLiftCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          WorkspaceData.firstValue(milestone, const ['name']),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      MetaLiftStatusBadge(
                        label: milestone['required'] == true
                            ? 'Bắt buộc'
                            : 'Tùy chọn',
                        kind: milestone['required'] == true
                            ? MetaLiftStatusKind.warning
                            : MetaLiftStatusKind.neutral,
                      ),
                    ],
                  ),
                  if (WorkspaceData.firstValue(milestone, const [
                    'scopeLabel',
                  ]).isNotEmpty)
                    Text(
                      WorkspaceData.firstValue(milestone, const ['scopeLabel']),
                    ),
                  const SizedBox(height: 8),
                  if (milestone['checklistItems'] is List)
                    for (final item
                        in (milestone['checklistItems'] as List)
                            .whereType<Map<String, Object?>>())
                      _InstallationChecklistRow(
                        item: item,
                        busy: _busyKey != null,
                        onToggle: () => _completeItem(milestone, item),
                      ),
                  const SizedBox(height: 6),
                  OutlinedButton.icon(
                    onPressed: _canCompleteMilestone(milestone)
                        ? () => _completeMilestone(milestone)
                        : null,
                    icon: const Icon(Icons.task_alt_rounded),
                    label: Text(
                      _complete(milestone)
                          ? 'Đã chốt milestone'
                          : 'Chốt milestone',
                    ),
                  ),
                  if (!_complete(milestone) &&
                      _hasIncompleteRequiredItems(milestone))
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Text(
                        'Hoàn thành checklist bắt buộc trước khi chốt mốc.',
                        style: TextStyle(
                          color: MetaLiftDesignTokens.secondaryText,
                          fontSize: 11,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          OutlinedButton.icon(
            onPressed: _busyKey == null ? _recordProgress : null,
            icon: const Icon(Icons.post_add_rounded),
            label: const Text('Ghi nhật ký tiến độ'),
          ),
          const SizedBox(height: 8),
          if (plan['progressUpdates'] is List) ...[
            const SizedBox(height: 18),
            const MetaLiftSectionTitle('Nhật ký tiến độ'),
            for (final update
                in (plan['progressUpdates'] as List)
                    .whereType<Map<String, Object?>>()) ...[
              const SizedBox(height: 8),
              WorkspaceRecordCard(data: update),
            ],
          ],
        ],
        const SizedBox(height: 12),
        const SizedBox(height: 10),
        const WorkspaceUnavailableCard(
          title: 'Ảnh và tài liệu',
          message:
              'Engineer API chưa có endpoint upload bằng chứng cho checklist.',
        ),
        if (_notice != null) ...[
          const SizedBox(height: 10),
          MetaLiftNotice(title: 'Trạng thái', message: _notice!),
        ],
        if (_error != null && _plan != null) ...[
          const SizedBox(height: 10),
          MetaLiftNotice(
            title: 'Chưa hoàn tất',
            message: _error!,
            kind: MetaLiftStatusKind.error,
          ),
        ],
      ],
    );
  }
}

class _InstallationScheduleCard extends StatelessWidget {
  const _InstallationScheduleCard({required this.plan});

  final Map<String, Object?> plan;

  @override
  Widget build(BuildContext context) {
    final owner = WorkspaceData.asMap(plan['owner']);
    final customerValue = WorkspaceData.firstValue(plan, const [
      'customerName',
      'ownerName',
    ]);
    final customer = customerValue.isEmpty
        ? WorkspaceData.firstValue(owner, const ['displayName', 'fullName'])
        : customerValue;
    final address = WorkspaceData.firstValue(plan, const [
      'siteAddress',
      'address',
    ]);
    final start = WorkspaceData.firstValue(plan, const [
      'agreedStartDate',
      'startDate',
    ]);
    final end = WorkspaceData.firstValue(plan, const [
      'expectedCompletionDate',
      'targetEndDate',
    ]);
    final days = WorkspaceData.firstValue(plan, const ['agreedDurationDays']);
    final confirmed = WorkspaceData.firstValue(plan, const [
      'customerConfirmedAt',
      'scheduleConfirmedAt',
    ]).isNotEmpty;
    return MetaLiftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const MetaLiftSectionTitle('Thông tin lắp đặt'),
          if (customer.isNotEmpty) Text(customer),
          if (address.isNotEmpty) Text(address),
          if (start.isNotEmpty || end.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              'Thời gian: ${start.isEmpty ? 'Chưa chốt' : start}${end.isEmpty ? '' : ' → $end'}',
            ),
          ],
          if (days.isNotEmpty) Text('Thời lượng dự kiến: $days ngày'),
          const SizedBox(height: 7),
          MetaLiftStatusBadge(
            label: confirmed ? 'Khách đã xác nhận lịch' : 'Chờ xác nhận lịch',
            kind: confirmed
                ? MetaLiftStatusKind.success
                : MetaLiftStatusKind.warning,
          ),
        ],
      ),
    );
  }
}

class _InstallationChecklistRow extends StatelessWidget {
  const _InstallationChecklistRow({
    required this.item,
    required this.busy,
    required this.onToggle,
  });

  final Map<String, Object?> item;
  final bool busy;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final complete = WorkspaceData.firstValue(item, const [
      'completedAt',
    ]).isNotEmpty;
    final applicable = item['applicable'] != false;
    final evidence = item['evidenceRefs'];
    final hasEvidence = evidence is List && evidence.isNotEmpty;
    return Container(
      margin: const EdgeInsets.only(top: 7),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F7F8),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Checkbox(
            value: complete,
            onChanged: complete || !applicable || busy
                ? null
                : (_) => onToggle(),
            visualDensity: VisualDensity.compact,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  WorkspaceData.firstValue(item, const ['description', 'code']),
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  [
                    WorkspaceData.firstValue(item, const ['code']),
                    item['required'] == true ? 'Bắt buộc' : 'Tùy chọn',
                    !applicable
                        ? 'Không áp dụng'
                        : complete
                        ? 'Đã hoàn thành'
                        : 'Chờ thực hiện',
                    if (hasEvidence) 'Có chứng cứ',
                  ].where((value) => value.isNotEmpty).join(' • '),
                  style: TextStyle(
                    color: !applicable
                        ? MetaLiftDesignTokens.secondaryText
                        : complete
                        ? const Color(0xFF15803D)
                        : const Color(0xFF68686D),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            !applicable
                ? Icons.do_not_disturb_on_outlined
                : complete
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            color: !applicable
                ? MetaLiftDesignTokens.secondaryText
                : complete
                ? const Color(0xFF15803D)
                : const Color(0xFF9A9AA0),
            size: 19,
          ),
        ],
      ),
    );
  }
}

/// Danh sách dịch vụ bảo trì do API Engineer trả về.
