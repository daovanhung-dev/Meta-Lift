import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/engineer/installation/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// Kế hoạch, thỏa thuận thời gian, checklist và milestone lắp đặt chuẩn Apple Liquid Glass.
class EngineerInstallationScreen extends StatefulWidget {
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
  final _picker = ImagePicker();
  Object? _plan;
  String? _primarySiteId;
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
      try {
        final projectDetail = WorkspaceData.asMap(
          await widget.controller.read(
            'engineer.project.detail',
            pathParameters: {'projectId': widget.projectId},
          ),
        );
        final sites = projectDetail['sites'];
        if (sites is List && sites.isNotEmpty) {
          final firstSite = WorkspaceData.asMap(sites.first);
          final id = WorkspaceData.firstValue(firstSite, const [
            'siteId',
            'id',
          ]);
          if (id.isNotEmpty) _primarySiteId = id;
        }
      } catch (_) {}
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
    }, success: 'Thời gian lắp đặt đã được lưu.');
  }

  Future<void> _recordProgress() async {
    final planId = WorkspaceData.firstValue(WorkspaceData.asMap(_plan), const [
      'installationPlanId',
    ]);
    if (planId.isEmpty) {
      setState(() => _error = 'Hãy lưu thời gian thống nhất lắp đặt trước.');
      return;
    }
    final detailsController = TextEditingController();
    final details = await showMlGlassSheet<String>(
      context: context,
      title: 'Ghi nhật ký tiến độ',
      subtitle: 'Cập nhật công việc đã hoàn thành trong ngày tại công trình.',
      builder: (sheetContext) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MlTextField(
            controller: detailsController,
            label: 'Nội dung cập nhật *',
            hint: 'VD: Đã lắp xong ray dẫn hướng tầng 1-4…',
            minLines: 3,
            maxLines: 5,
          ),
          const SizedBox(height: MlSpacing.lg),
          Row(
            children: [
              Expanded(
                child: MlButton(
                  label: 'Hủy',
                  variant: MlButtonVariant.secondary,
                  onPressed: () => Navigator.pop(sheetContext),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: MlButton(
                  label: 'Lưu nhật ký',
                  icon: Icons.check_rounded,
                  onPressed: () {
                    final text = detailsController.text.trim();
                    if (text.isEmpty) return;
                    Navigator.pop(sheetContext, text);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
    detailsController.dispose();
    if (details == null || !mounted) return;
    await _submit('progress', () async {
      await widget.controller.submit(
        'engineer.installation.progress.create',
        pathParameters: {'installationPlanId': planId},
        data: {'details': details},
      );
    }, success: 'Nhật ký tiến độ đã được lưu.');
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
    final label = WorkspaceData.firstValue(item, const ['description', 'code']);
    final choice = await showDialog<String>(
      context: context,
      builder: (dialogContext) => MlAlertDialog(
        title: 'Hoàn thành hạng mục',
        message: 'Xác nhận hoàn thành: $label',
        actions: [
          MlButton(
            label: 'Quay lại',
            variant: MlButtonVariant.ghost,
            onPressed: () => Navigator.pop(dialogContext),
          ),
          if (_primarySiteId != null && _primarySiteId!.isNotEmpty)
            MlButton(
              label: 'Chụp ảnh & hoàn thành',
              icon: Icons.photo_camera_outlined,
              variant: MlButtonVariant.secondary,
              onPressed: () => Navigator.pop(dialogContext, 'photo'),
            ),
          MlButton(
            label: 'Xác nhận',
            onPressed: () => Navigator.pop(dialogContext, 'confirm'),
          ),
        ],
      ),
    );
    if (choice == null || !mounted) return;
    var evidenceRefs = const <String>[];
    if (choice == 'photo' && _primarySiteId != null) {
      final image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 78,
        maxWidth: 1600,
      );
      if (image == null || !mounted) return;
      setState(() {
        _busyKey = 'item:$itemId';
        _error = null;
        _notice = null;
      });
      try {
        final uploadResp = WorkspaceData.asMap(
          await widget.controller.submit(
            'workflow.evidence.upload',
            pathParameters: {'siteId': _primarySiteId!},
            idempotent: false,
            data: FormData.fromMap({
              'evidenceType': 'PHOTO',
              'file': MultipartFile.fromBytes(
                await image.readAsBytes(),
                filename: 'install-item-$itemId.jpg',
              ),
            }),
          ),
        );
        final mediaRef = WorkspaceData.firstValue(uploadResp, const [
          'mediaRef',
        ]);
        if (mediaRef.isNotEmpty) evidenceRefs = [mediaRef];
      } catch (error) {
        if (mounted) {
          setState(() {
            _busyKey = null;
            _error = 'Tải ảnh minh chứng thất bại: $error';
          });
        }
        return;
      }
    }
    await _submit('item:$itemId', () async {
      await widget.controller.submit(
        'engineer.installation.checklist.complete',
        pathParameters: {'milestoneId': milestoneId, 'itemId': itemId},
        data: evidenceRefs.isEmpty ? null : {'evidenceRefs': evidenceRefs},
      );
    }, success: 'Đã đánh dấu hoàn thành hạng mục.');
  }

  Future<void> _completeMilestone(Map<String, Object?> milestone) async {
    final id = WorkspaceData.firstValue(milestone, const ['milestoneId']);
    if (id.isEmpty) return;
    final items = milestone['checklistItems'];
    if (items is List &&
        items
            .map(WorkspaceData.asMap)
            .any(
              (item) => item['required'] == true && item['completedAt'] == null,
            )) {
      setState(
        () => _error = 'Hoàn tất mọi checklist bắt buộc trước khi chốt mốc.',
      );
      return;
    }
    final approved = await showMlConfirmDialog(
      context: context,
      title: 'Chốt mốc lắp đặt?',
      message:
          'Xác nhận hoàn thành mốc ${WorkspaceData.firstValue(milestone, const ['name'])}?',
      confirmLabel: 'Xác nhận',
    );
    if (!approved) return;
    await _submit('milestone:$id', () async {
      await widget.controller.submit(
        'engineer.installation.milestone.complete',
        pathParameters: {'milestoneId': id},
      );
    }, success: 'Đã chốt mốc lắp đặt.');
  }

  Future<void> _completePlan() async {
    final plan = WorkspaceData.asMap(_plan);
    final planId = WorkspaceData.firstValue(plan, const ['installationPlanId']);
    final requiredMilestones = _milestones().where(
      (milestone) => milestone['required'] == true,
    );
    if (planId.isEmpty || requiredMilestones.any((item) => !_complete(item))) {
      setState(
        () => _error = 'Hoàn thành toàn bộ mốc bắt buộc trước khi chốt.',
      );
      return;
    }
    final approved = await showMlConfirmDialog(
      context: context,
      title: 'Chốt hoàn thành lắp đặt?',
      message: 'Xác nhận toàn bộ hạng mục lắp đặt đã hoàn tất để nghiệm thu và bàn giao.',
      confirmLabel: 'Chốt hoàn thành',
    );
    if (!approved) return;
    await _submit('plan', () async {
      await widget.controller.submit(
        'engineer.installation.plan.complete',
        pathParameters: {'installationPlanId': planId},
      );
    }, success: 'Kế hoạch lắp đặt đã hoàn tất.');
  }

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
      if (mounted) setState(() => _notice = success);
      await _load();
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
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
    final theme = context.ml;
    final colors = theme.colors;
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
    final completedItems = checklistItems.where(_complete).length;
    final rawProgress = plan['progressPercent'];
    final progress = rawProgress is num
        ? rawProgress.toDouble()
        : checklistItems.isEmpty
        ? null
        : completedItems * 100 / checklistItems.length;
    final projectName = WorkspaceData.firstValue(plan, const [
      'projectName',
      'name',
    ]);

    return MlPageScaffold(
      title: 'Lắp đặt',
      subtitle: 'Kế hoạch thi công, mốc nghiệm thu và nhật ký lắp đặt.',
      onRefresh: _load,
      actions: [
        if (plan.isNotEmpty)
          MlIconChip(
            icon: Icons.post_add_rounded,
            tooltip: 'Ghi nhật ký tiến độ',
            onPressed: _busyKey == null ? _recordProgress : null,
          ),
      ],
      stickyBottom: _loading
          ? null
          : MlGlassSurface(
              variant: MlGlassVariant.text,
              borderRadius: MlShapes.pillRadius,
              padding: const EdgeInsets.all(6),
              child: MlButton(
                label: plan.isEmpty
                    ? 'Lưu thời gian lắp đặt'
                    : isComplete
                    ? 'Đã hoàn thành lắp đặt'
                    : 'Chốt hoàn thành',
                icon: plan.isEmpty
                    ? Icons.event_available_outlined
                    : Icons.verified_outlined,
                isBusy: _busyKey == 'agreement' || _busyKey == 'plan',
                expand: true,
                onPressed: plan.isEmpty
                    ? _saveAgreement
                    : canCompletePlan
                    ? _completePlan
                    : null,
              ),
            ),
      children: [
        WorkspaceHeroCard(
          eyebrow: 'Tiến độ lắp đặt',
          title: projectName.isEmpty
              ? 'Kế hoạch lắp đặt công trình'
              : projectName,
          message: checklistItems.isEmpty
              ? 'Checklist từng mốc sẽ hiển thị ngay khi kế hoạch được khởi tạo.'
              : '$completedItems / ${checklistItems.length} hạng mục hoàn thành',
          progress: progress,
          status: isComplete ? 'COMPLETED' : null,
        ),
        const SizedBox(height: MlSpacing.md),
        if (_loading)
          const MlLoadingState(label: 'Đang tải kế hoạch lắp đặt…')
        else if (_error != null && _plan == null) ...[
          MlBanner(
            title: 'Chưa có kế hoạch lắp đặt',
            message: _error!,
            kind: MlStatusKind.warning,
          ),
          const SizedBox(height: MlSpacing.md),
          _buildAgreementCard(colors),
        ] else if (plan.isNotEmpty) ...[
          if (WorkspaceData.visibleScalarFields(plan).isNotEmpty) ...[
            WorkspaceSummaryCard(
              fields: WorkspaceData.visibleScalarFields(plan),
            ),
            const SizedBox(height: MlSpacing.md),
          ],
          _buildAgreementCard(colors),
          const SizedBox(height: MlSpacing.xl),
          MlSectionHeader(
            'Checklist & mốc lắp đặt',
            trailingText: '${milestones.length} mốc',
          ),
          for (final milestone in milestones) ...[
            MlCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          WorkspaceData.firstValue(milestone, const ['name']),
                          style: theme.typography.headline.copyWith(
                            color: colors.label,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      MlStatusBadge(
                        label: milestone['required'] == true
                            ? 'Bắt buộc'
                            : 'Tùy chọn',
                        kind: milestone['required'] == true
                            ? MlStatusKind.warning
                            : MlStatusKind.neutral,
                      ),
                    ],
                  ),
                  if (WorkspaceData.firstValue(milestone, const [
                    'scopeLabel',
                  ]).isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      WorkspaceData.firstValue(milestone, const ['scopeLabel']),
                      style: theme.typography.caption1.copyWith(
                        color: colors.secondaryLabel,
                      ),
                    ),
                  ],
                  const SizedBox(height: MlSpacing.sm),
                  if (milestone['checklistItems'] is List)
                    for (final item
                        in (milestone['checklistItems'] as List)
                            .whereType<Map<String, Object?>>())
                      MlChecklistTile(
                        title: WorkspaceData.firstValue(item, const [
                          'description',
                          'code',
                        ]),
                        subtitle:
                            '${WorkspaceData.firstValue(item, const ['code'])}'
                            '${item['required'] == true ? ' • Bắt buộc' : ''}'
                            '${item['evidenceRefs'] is List && (item['evidenceRefs'] as List).isNotEmpty ? ' • ${(item['evidenceRefs'] as List).length} ảnh' : ''}',
                        checked: _complete(item),
                        enabled:
                            item['completedAt'] == null && _busyKey == null,
                        onChanged: (_) => _completeItem(milestone, item),
                      ),
                  const SizedBox(height: MlSpacing.sm),
                  MlButton(
                    label: _complete(milestone)
                        ? 'Đã chốt mốc'
                        : 'Chốt mốc lắp đặt',
                    icon: Icons.task_alt_rounded,
                    variant: _complete(milestone)
                        ? MlButtonVariant.secondary
                        : MlButtonVariant.tonal,
                    size: MlButtonSize.compact,
                    expand: true,
                    onPressed: _complete(milestone) || _busyKey != null
                        ? null
                        : () => _completeMilestone(milestone),
                  ),
                ],
              ),
            ),
            const SizedBox(height: MlSpacing.md),
          ],
          MlButton(
            label: 'Ghi nhật ký tiến độ',
            icon: Icons.post_add_rounded,
            variant: MlButtonVariant.secondary,
            expand: true,
            onPressed: _busyKey == null ? _recordProgress : null,
          ),
          if (plan['progressUpdates'] is List &&
              (plan['progressUpdates'] as List).isNotEmpty) ...[
            const SizedBox(height: MlSpacing.xl),
            const MlSectionHeader('Nhật ký tiến độ'),
            for (final update
                in (plan['progressUpdates'] as List)
                    .whereType<Map<String, Object?>>()) ...[
              WorkspaceRecordCard(data: update),
              const SizedBox(height: MlSpacing.sm),
            ],
          ],
        ],
        if (_notice != null) ...[
          const SizedBox(height: MlSpacing.md),
          MlBanner(message: _notice!, kind: MlStatusKind.success),
        ],
        if (_error != null && _plan != null) ...[
          const SizedBox(height: MlSpacing.md),
          MlBanner(message: _error!, kind: MlStatusKind.error),
        ],
      ],
    );
  }

  Widget _buildAgreementCard(MlColorTokens colors) => MlCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const MlSectionHeader('Thời gian thống nhất'),
        MlTextField(
          controller: _agreedStart,
          label: 'Ngày bắt đầu',
          readOnly: true,
          onTap: _chooseStartDate,
          suffixIcon: Icon(
            Icons.calendar_month_outlined,
            color: colors.secondaryLabel,
          ),
        ),
        const SizedBox(height: MlSpacing.sm),
        MlTextField(
          controller: _agreedDays,
          label: 'Số ngày dự kiến',
          keyboardType: TextInputType.number,
        ),
        if (_plan != null) ...[
          const SizedBox(height: MlSpacing.md),
          MlButton(
            label: 'Cập nhật thời gian thống nhất',
            icon: Icons.event_available_outlined,
            variant: MlButtonVariant.secondary,
            size: MlButtonSize.compact,
            isBusy: _busyKey == 'agreement',
            onPressed: _saveAgreement,
          ),
        ],
      ],
    ),
  );
}
