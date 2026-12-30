import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:metalift_mobile/modules/admin/installation_templates/controller.dart';
import 'package:metalift_mobile/modules/admin/shared/model.dart';
import 'package:metalift_mobile/modules/admin/shared/widgets.dart';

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
    _load();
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
    final payload = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (_) => const _CreateTemplateDialog(),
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
    return AdminPageContainer(
      children: [
        AdminDetailHeader(onBack: () => context.pop()),
        const SizedBox(height: 12),
        const Text(
          'Mẫu checklist lắp đặt',
          style: TextStyle(
            color: AdminDesignColors.text,
            fontSize: 25,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Quản lý các mốc và chỉ mục kiểm tra bắt buộc khi kỹ thuật triển khai lắp đặt.',
          style: TextStyle(
            color: AdminDesignColors.secondaryText,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: _busy ? null : _seedDefaults,
              icon: const Icon(Icons.auto_fix_high_outlined),
              label: const Text('Khởi tạo mẫu chuẩn QT-KT-01'),
            ),
            OutlinedButton.icon(
              onPressed: _busy ? null : _createCustom,
              icon: const Icon(Icons.add),
              label: const Text('Tạo mẫu mới'),
            ),
          ],
        ),
        if (_notice != null) ...[
          const SizedBox(height: 10),
          AdminCard(child: Text(_notice!)),
        ],
        if (_error != null) ...[
          const SizedBox(height: 10),
          AdminCard(
            child: Text(
              _error!,
              style: const TextStyle(color: AdminDesignColors.danger),
            ),
          ),
        ],
        const SizedBox(height: 14),
        if (_loading && _templates.isEmpty)
          const AdminStateMessage(
            message: 'Đang tải danh sách mẫu lắp đặt…',
            isLoading: true,
          )
        else if (_templates.isEmpty)
          const AdminStateMessage(
            message:
                'Chưa có mẫu checklist lắp đặt nào. Bấm "Khởi tạo mẫu chuẩn QT-KT-01" để tạo ngay.',
          )
        else
          for (final item in _templates) ...[
            AdminCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${item['shaftType'] == 'GLASS' ? 'Thang kính' : 'Thang hố gạch'} · ${item['version'] ?? ''}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      AdminStatusBadge(
                        label: '${item['status'] ?? ''}',
                        kind: item['status'] == 'ACTIVE'
                            ? AdminStatusKind.success
                            : AdminStatusKind.neutral,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${item['milestoneCount'] ?? 0} mốc • ${item['itemCount'] ?? 0} chỉ mục kiểm tra',
                    style: const TextStyle(
                      color: AdminDesignColors.secondaryText,
                      fontSize: 12,
                    ),
                  ),
                  if (item['status'] != 'ACTIVE') ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: OutlinedButton(
                        onPressed: _busy
                            ? null
                            : () => _activate('${item['templateId'] ?? ''}'),
                        child: const Text('Kích hoạt mẫu này'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}

class _CreateTemplateDialog extends StatefulWidget {
  const _CreateTemplateDialog();

  @override
  State<_CreateTemplateDialog> createState() => _CreateTemplateDialogState();
}

class _CreateTemplateDialogState extends State<_CreateTemplateDialog> {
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
    return AlertDialog(
      title: const Text('Tạo mẫu checklist lắp đặt'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _shaftType,
                decoration: const InputDecoration(labelText: 'Loại thang'),
                items: const [
                  DropdownMenuItem(value: 'GLASS', child: Text('Thang kính')),
                  DropdownMenuItem(
                    value: 'MASONRY',
                    child: Text('Thang hố gạch'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _shaftType = value);
                },
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _version,
                decoration: const InputDecoration(labelText: 'Phiên bản *'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _milestoneName,
                decoration: const InputDecoration(labelText: 'Tên mốc chính *'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _itemsText,
                minLines: 3,
                maxLines: 6,
                decoration: const InputDecoration(
                  labelText: 'Các chỉ mục kiểm tra (mỗi dòng 1 mục) *',
                ),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _activateNow,
                onChanged: (value) =>
                    setState(() => _activateNow = value ?? true),
                title: const Text('Kích hoạt ngay'),
              ),
              if (_error != null)
                Text(
                  _error!,
                  style: const TextStyle(color: AdminDesignColors.danger),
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
        FilledButton(onPressed: _submit, child: const Text('Tạo mẫu')),
      ],
    );
  }
}
