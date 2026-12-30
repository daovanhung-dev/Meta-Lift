import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/admin/installation_templates/controller.dart';
import 'package:metalift_mobile/modules/admin/shared/model.dart';

/// Màn Admin quản trị mẫu checklist lắp đặt (thang kính / thang hố gạch).
class AdminInstallationTemplatesScreen extends StatefulWidget {
  /// Tạo màn quản trị mẫu lắp đặt.
  const AdminInstallationTemplatesScreen({
    required this.controller,
    super.key,
  });

  final AdminInstallationTemplatesController controller;

  @override
  State<AdminInstallationTemplatesScreen> createState() =>
      _AdminInstallationTemplatesScreenState();
}

class _AdminInstallationTemplatesScreenState
    extends State<AdminInstallationTemplatesScreen> {
  List<AdminJson> _templates = const [];
  bool _loading = true;
  bool _busy = false;
  String? _error;
  String? _notice;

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
      final rows = await widget.controller.loadTemplates();
      if (mounted) setState(() => _templates = rows);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _seedDefaults() async {
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      final rows = await widget.controller.seedDefaultTemplates();
      if (mounted) {
        setState(
          () => _notice =
              'Đã sẵn sàng ${rows.length} mẫu chuẩn QT-KT-01 (Thang kính & Hố gạch).',
        );
      }
      await _load();
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _activate(String templateId) async {
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      await widget.controller.activateTemplate(templateId);
      if (mounted) setState(() => _notice = 'Đã kích hoạt mẫu checklist.');
      await _load();
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _createCustom() async {
    final payload = await showMlGlassSheet<Map<String, Object?>>(
      context: context,
      title: 'Tạo mẫu checklist lắp đặt',
      subtitle: 'Khai báo phiên bản, mốc kiểm tra và các hạng mục bắt buộc.',
      builder: (_) => const _CreateTemplateSheet(),
    );
    if (payload == null || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      await widget.controller.createTemplate(payload);
      if (mounted) setState(() => _notice = 'Đã tạo mẫu checklist mới.');
      await _load();
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;

    return MlPageScaffold(
      title: 'Mẫu checklist lắp đặt',
      subtitle:
          'Quản lý các mốc và chỉ mục kiểm tra bắt buộc khi kỹ thuật triển khai lắp đặt.',
      onBack: () => context.pop(),
      onRefresh: _load,
      actions: [
        MlIconChip(
          icon: Icons.add_rounded,
          tooltip: 'Tạo mẫu mới',
          tinted: true,
          onPressed: _busy ? null : _createCustom,
        ),
      ],
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            MlButton(
              label: 'Khởi tạo mẫu chuẩn QT-KT-01',
              icon: Icons.auto_fix_high_outlined,
              size: MlButtonSize.compact,
              isBusy: _busy,
              onPressed: _seedDefaults,
            ),
            MlButton(
              label: 'Tạo mẫu mới',
              icon: Icons.add_rounded,
              variant: MlButtonVariant.secondary,
              size: MlButtonSize.compact,
              onPressed: _busy ? null : _createCustom,
            ),
          ],
        ),
        if (_notice != null) ...[
          const SizedBox(height: MlSpacing.md),
          MlBanner(message: _notice!, kind: MlStatusKind.success),
        ],
        if (_error != null) ...[
          const SizedBox(height: MlSpacing.md),
          MlBanner(message: _error!, kind: MlStatusKind.error),
        ],
        const SizedBox(height: MlSpacing.lg),
        if (_loading && _templates.isEmpty)
          const MlLoadingState(label: 'Đang tải danh sách mẫu lắp đặt…')
        else if (_templates.isEmpty)
          MlEmptyState(
            title: 'Chưa có mẫu checklist lắp đặt',
            message:
                'Bấm "Khởi tạo mẫu chuẩn QT-KT-01" để tạo nhanh mẫu Thang kính và Hố gạch.',
            icon: Icons.checklist_rtl_rounded,
            actionLabel: 'Khởi tạo mẫu chuẩn',
            onAction: _busy ? null : _seedDefaults,
          )
        else
          for (final item in _templates) ...[
            MlCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${item['shaftType'] == 'GLASS' ? 'Thang kính' : 'Thang hố gạch'} · ${item['version'] ?? ''}',
                          style: theme.typography.headline.copyWith(
                            color: colors.label,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      MlStatusBadge(
                        label: item['status'] == 'ACTIVE'
                            ? 'Đang áp dụng'
                            : '${item['status'] ?? 'Nháp'}',
                        kind: item['status'] == 'ACTIVE'
                            ? MlStatusKind.success
                            : MlStatusKind.neutral,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${item['milestoneCount'] ?? 0} mốc • ${item['itemCount'] ?? 0} chỉ mục kiểm tra',
                    style: theme.typography.footnote.tabular.copyWith(
                      color: colors.secondaryLabel,
                    ),
                  ),
                  if (item['status'] != 'ACTIVE') ...[
                    const SizedBox(height: MlSpacing.md),
                    Align(
                      alignment: Alignment.centerRight,
                      child: MlButton(
                        label: 'Kích hoạt mẫu này',
                        variant: MlButtonVariant.tonal,
                        size: MlButtonSize.compact,
                        onPressed: _busy
                            ? null
                            : () => _activate('${item['templateId'] ?? ''}'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: MlSpacing.sm),
          ],
      ],
    );
  }
}

class _CreateTemplateSheet extends StatefulWidget {
  const _CreateTemplateSheet();

  @override
  State<_CreateTemplateSheet> createState() => _CreateTemplateSheetState();
}

class _CreateTemplateSheetState extends State<_CreateTemplateSheet> {
  final _version = TextEditingController(text: 'V2');
  final _milestoneName = TextEditingController(text: 'Mốc kiểm tra lắp đặt');
  final _itemsText = TextEditingController(
    text: 'Kiểm tra khung / giếng\nNghiệm thu cơ khí & điện\nBàn giao vận hành',
  );
  String _shaftType = 'GLASS';
  bool _activateNow = true;
  String? _error;

  @override
  void dispose() {
    _version.dispose();
    _milestoneName.dispose();
    _itemsText.dispose();
    super.dispose();
  }

  void _submit() {
    final version = _version.text.trim();
    final milestoneName = _milestoneName.text.trim();
    final lines = _itemsText.text
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
    if (version.isEmpty || milestoneName.isEmpty || lines.isEmpty) {
      setState(
        () => _error = 'Nhập đủ phiên bản, tên mốc và ít nhất 1 chỉ mục.',
      );
      return;
    }
    Navigator.pop(context, <String, Object?>{
      'shaftType': _shaftType,
      'version': version,
      'activateNow': _activateNow,
      'milestones': [
        {
          'code': 'M01',
          'name': milestoneName,
          'sequence': 1,
          'required': true,
          'scopeLabel': _shaftType == 'GLASS' ? 'Thang kính' : 'Thang hố gạch',
          'items': [
            for (var index = 0; index < lines.length; index++)
              {
                'code': 'ITEM_${index + 1}',
                'description': lines[index],
                'sequence': index + 1,
                'required': true,
              },
          ],
        },
      ],
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MlSegmentedControl<String>(
          options: const [
            MlSegmentOption(value: 'GLASS', label: 'Thang kính'),
            MlSegmentOption(value: 'MASONRY', label: 'Thang hố gạch'),
          ],
          selected: _shaftType,
          onChanged: (value) => setState(() => _shaftType = value),
        ),
        const SizedBox(height: MlSpacing.md),
        MlTextField(controller: _version, label: 'Phiên bản *'),
        const SizedBox(height: MlSpacing.sm),
        MlTextField(controller: _milestoneName, label: 'Tên mốc chính *'),
        const SizedBox(height: MlSpacing.sm),
        MlTextField(
          controller: _itemsText,
          label: 'Các chỉ mục kiểm tra (mỗi dòng 1 mục) *',
          minLines: 3,
          maxLines: 6,
        ),
        const SizedBox(height: MlSpacing.sm),
        MlChecklistTile(
          title: 'Kích hoạt mẫu ngay sau khi tạo',
          checked: _activateNow,
          onChanged: (value) => setState(() => _activateNow = value),
        ),
        if (_error != null) ...[
          const SizedBox(height: MlSpacing.sm),
          MlBanner(message: _error!, kind: MlStatusKind.error),
        ],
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
                label: 'Tạo mẫu',
                icon: Icons.check_rounded,
                onPressed: _submit,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
