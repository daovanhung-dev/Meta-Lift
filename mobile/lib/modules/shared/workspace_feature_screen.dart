import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:metalift_mobile/core/constants/meta_lift_design_tokens.dart';
import 'package:metalift_mobile/modules/shared/meta_lift_components.dart';
import 'package:metalift_mobile/modules/shared/role_feature_controller.dart';

/// Định nghĩa field cho một form tạo/cập nhật được backend hỗ trợ.
class WorkspaceFormField {
  const WorkspaceFormField({
    required this.keyName,
    required this.label,
    this.hint,
    this.required = false,
    this.multiline = false,
    this.keyboardType,
    this.initialValue,
    this.obscure = false,
    this.autocorrect = true,
    this.enableSuggestions = true,
  });

  final String keyName;
  final String label;
  final String? hint;
  final bool required;
  final bool multiline;
  final TextInputType? keyboardType;
  final String? initialValue;
  final bool obscure;
  final bool autocorrect;
  final bool enableSuggestions;
}

/// Định nghĩa hành động form cho endpoint đã đăng ký.
class WorkspaceFormAction {
  const WorkspaceFormAction({
    required this.label,
    required this.endpointKey,
    required this.fields,
    this.pathParameters = const {},
    this.dataOverrides = const {},
    this.pathParameterFields = const {},
    this.mapValues,
    this.icon = Icons.arrow_forward_rounded,
    this.notice,
  });

  final String label;
  final String endpointKey;
  final List<WorkspaceFormField> fields;
  final Map<String, String> pathParameters;
  final Map<String, Object?> dataOverrides;
  final Map<String, String> pathParameterFields;
  final Map<String, Object?> Function(Map<String, Object?> values)? mapValues;
  final IconData icon;
  final String? notice;
}

/// Trang API-backed dùng chung cho danh sách, dashboard và chi tiết.
class RoleFeatureScreen extends StatefulWidget {
  const RoleFeatureScreen({
    required this.controller,
    required this.title,
    required this.screenId,
    this.subtitle,
    this.endpointKey,
    this.pathParameters = const {},
    this.queryParameters,
    this.emptyTitle = 'Chưa có dữ liệu',
    this.emptyMessage = 'Dữ liệu sẽ xuất hiện tại đây khi có bản ghi phù hợp.',
    this.unavailableMessage,
    this.action,
    this.headerWidgets = const [],
    this.onOpenRecord,
    this.footerWidgets = const [],
    this.searchEnabled = false,
    this.onLogout,
    super.key,
  });

  final RoleFeatureController controller;
  final String title;
  final String screenId;
  final String? subtitle;
  final String? endpointKey;
  final Map<String, String> pathParameters;
  final Map<String, Object?>? queryParameters;
  final String emptyTitle;
  final String emptyMessage;
  final String? unavailableMessage;
  final WorkspaceFormAction? action;
  final List<Widget> headerWidgets;
  final ValueChanged<Map<String, Object?>>? onOpenRecord;
  final List<Widget> footerWidgets;
  final bool searchEnabled;
  final VoidCallback? onLogout;

  @override
  State<RoleFeatureScreen> createState() => _RoleFeatureScreenState();
}

class _RoleFeatureScreenState extends State<RoleFeatureScreen> {
  Object? _data;
  List<Map<String, Object?>> _records = const [];
  Object? _error;
  bool _loading = true;
  bool _submitting = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(covariant RoleFeatureScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.endpointKey != widget.endpointKey ||
        !mapEquals(oldWidget.pathParameters, widget.pathParameters) ||
        !mapEquals(
          oldWidget.queryParameters ?? const {},
          widget.queryParameters ?? const {},
        )) {
      unawaited(_load());
    }
  }

  Future<void> _load() async {
    if (widget.endpointKey == null) {
      if (mounted) {
        setState(() {
          _loading = false;
          _data = null;
          _records = const [];
          _error = null;
        });
      }
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final state = await widget.controller.loadFeature(
        widget.endpointKey!,
        pathParameters: widget.pathParameters,
        queryParameters: widget.queryParameters,
      );
      if (mounted) {
        setState(() {
          _data = state.data;
          _records = state.records;
          _error = state.error;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _runAction() async {
    final action = widget.action;
    if (action == null || _submitting) return;
    final result = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (context) => WorkspaceActionDialog(action: action),
    );
    if (result == null) return;
    setState(() => _submitting = true);
    try {
      final pathParameters = <String, String>{...action.pathParameters};
      final bodyValues = Map<String, Object?>.of(result);
      for (final entry in action.pathParameterFields.entries) {
        final value = bodyValues.remove(entry.value);
        if (value != null) pathParameters[entry.key] = value.toString();
      }
      final mappedData = action.mapValues?.call(bodyValues) ?? bodyValues;
      await widget.controller.submit(
        action.endpointKey,
        pathParameters: pathParameters,
        data: {...action.dataOverrides, ...mappedData},
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${action.label} đã được máy chủ tiếp nhận.')),
        );
      }
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = _records;
    final filteredRows = _query.trim().isEmpty
        ? rows
        : rows
              .where((row) {
                final value = row.values.join(' ').toLowerCase();
                return value.contains(_query.trim().toLowerCase());
              })
              .toList(growable: false);
    return MetaLiftPage(
      title: widget.title,
      subtitle: widget.subtitle,
      children: [
        WorkspaceScreenIdBadge(screenId: widget.screenId),
        const SizedBox(height: 12),
        ...widget.headerWidgets,
        if (widget.unavailableMessage != null) ...[
          MetaLiftNotice(
            title: 'Chưa có API cho thao tác này',
            message: widget.unavailableMessage!,
            kind: MetaLiftStatusKind.warning,
            icon: Icons.cloud_off_outlined,
          ),
          const SizedBox(height: 16),
        ],
        if (widget.searchEnabled) ...[
          TextField(
            onChanged: (value) => setState(() => _query = value),
            decoration: InputDecoration(
              hintText: 'Tìm kiếm',
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: MetaLiftDesignTokens.border,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: MetaLiftDesignTokens.border,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
        ],
        if (_loading)
          const MetaLiftLoadingState()
        else if (_error != null)
          MetaLiftNotice(
            title: 'Không tải được dữ liệu',
            message: _error.toString(),
            icon: Icons.error_outline_rounded,
            kind: MetaLiftStatusKind.error,
          )
        else if (widget.endpointKey == null)
          MetaLiftEmptyState(
            title: widget.emptyTitle,
            message: widget.emptyMessage,
            icon: Icons.info_outline_rounded,
          )
        else if (rows.isNotEmpty ||
            (_data is Map && _scalarFields(_data).isNotEmpty))
          ..._renderData(rows, filteredRows)
        else
          MetaLiftEmptyState(
            title: widget.emptyTitle,
            message: widget.emptyMessage,
          ),
        if (widget.action != null) ...[
          const SizedBox(height: 18),
          if (widget.action!.notice != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                widget.action!.notice!,
                style: const TextStyle(
                  color: MetaLiftDesignTokens.secondaryText,
                  height: 1.4,
                ),
              ),
            ),
          MetaLiftPrimaryButton(
            label: widget.action!.label,
            icon: widget.action!.icon,
            isBusy: _submitting,
            onPressed: _runAction,
          ),
        ],
        ...widget.footerWidgets,
        if (widget.onLogout != null) ...[
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Đăng xuất'),
          ),
        ],
      ],
    );
  }

  List<Widget> _renderData(
    List<Map<String, Object?>> rows,
    List<Map<String, Object?>> filteredRows,
  ) {
    final data = _data;
    final widgets = <Widget>[];
    if (data is Map) {
      final summary = _scalarFields(data);
      if (summary.isNotEmpty) {
        widgets.add(WorkspaceSummaryCard(fields: summary));
        widgets.add(const SizedBox(height: 16));
      }
    }
    if (rows.length > 1 || _isListResponse(data)) {
      widgets.add(MetaLiftSectionTitle('${filteredRows.length} kết quả'));
      if (filteredRows.isEmpty) {
        widgets.add(
          const MetaLiftEmptyState(
            title: 'Không có kết quả phù hợp',
            message: 'Hãy đổi từ khóa hoặc bộ lọc rồi thử lại.',
          ),
        );
      } else {
        for (final row in filteredRows) {
          widgets.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: WorkspaceRecordCard(
                data: row,
                onTap: widget.onOpenRecord == null
                    ? null
                    : () => widget.onOpenRecord!(row),
              ),
            ),
          );
        }
      }
    } else if (rows.isNotEmpty) {
      widgets.add(WorkspaceSummaryCard(fields: _scalarFields(rows.single)));
      final nested = _nestedFields(rows.single);
      if (nested.isNotEmpty) {
        widgets.add(const SizedBox(height: 14));
        widgets.addAll(nested.map((entry) => WorkspaceRecordCard(data: entry)));
      }
    } else if (data is Map && _scalarFields(data).isNotEmpty) {
      widgets.add(WorkspaceSummaryCard(fields: _scalarFields(data)));
      final nested = _nestedFields(Map<String, Object?>.from(data));
      if (nested.isNotEmpty) {
        widgets.add(const SizedBox(height: 14));
        widgets.addAll(nested.map((entry) => WorkspaceRecordCard(data: entry)));
      }
    }
    return widgets;
  }

  bool _isListResponse(Object? data) {
    if (data is List) return true;
    if (data is Map) {
      return data.values.any((value) => value is List);
    }
    return false;
  }

  Map<String, Object?> _scalarFields(Object? value) {
    if (value is! Map) return const {};
    final hidden = {
      'id',
      'userId',
      'projectId',
      'leadId',
      'siteId',
      'requestId',
      'recordId',
      'createdAt',
      'updatedAt',
      'asOf',
    };
    return {
      for (final entry in value.entries)
        if (!hidden.contains(entry.key) &&
            entry.value != null &&
            entry.value is! Map &&
            entry.value is! List)
          entry.key.toString(): entry.value,
    };
  }

  List<Map<String, Object?>> _nestedFields(Map<String, Object?> value) {
    final result = <Map<String, Object?>>[];
    for (final entry in value.entries) {
      if (entry.value is Map) {
        result.add(Map<String, Object?>.from(entry.value as Map));
      } else if (entry.value is List) {
        for (final item in entry.value as List) {
          if (item is Map) result.add(Map<String, Object?>.from(item));
        }
      }
    }
    return result;
  }
}

/// Dialog form dùng controller do chính dialog sở hữu và dispose.
class WorkspaceActionDialog extends StatefulWidget {
  const WorkspaceActionDialog({required this.action, super.key});

  final WorkspaceFormAction action;

  @override
  State<WorkspaceActionDialog> createState() => _WorkspaceActionDialogState();
}

class _WorkspaceActionDialogState extends State<WorkspaceActionDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _controllers = {};

  @override
  void initState() {
    super.initState();
    for (final field in widget.action.fields) {
      _controllers[field.keyName] = TextEditingController(
        text: field.initialValue,
      );
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.action.label),
    content: Form(
      key: _formKey,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final field in widget.action.fields) ...[
              TextFormField(
                controller: _controllers[field.keyName],
                keyboardType: field.keyboardType,
                maxLines: field.multiline ? 3 : 1,
                obscureText: field.obscure,
                autocorrect: field.autocorrect,
                enableSuggestions: field.enableSuggestions,
                decoration: InputDecoration(
                  labelText: field.label,
                  hintText: field.hint,
                ),
                validator: (value) {
                  final text = value?.trim() ?? '';
                  if (text.isEmpty) {
                    return field.required
                        ? 'Trường này không được để trống.'
                        : null;
                  }
                  if (field.keyName == 'nationalId' &&
                      !RegExp(r'^(\d{9}|\d{12})$').hasMatch(text)) {
                    return 'CCCD phải gồm 9 hoặc 12 chữ số.';
                  }
                  if (field.keyboardType == TextInputType.number &&
                      field.keyName != 'nationalId' &&
                      int.tryParse(text) == null) {
                    return 'Nhập một số nguyên hợp lệ.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Đóng'),
      ),
      FilledButton(
        onPressed: () {
          if (!_formKey.currentState!.validate()) return;
          Navigator.pop(context, {
            for (final field in widget.action.fields)
              if (_controllers[field.keyName]!.text.trim().isNotEmpty)
                field.keyName: _parseFieldValue(
                  field,
                  _controllers[field.keyName]!.text.trim(),
                ),
          });
        },
        child: const Text('Gửi'),
      ),
    ],
  );

  Object _parseFieldValue(WorkspaceFormField field, String value) =>
      field.keyboardType == TextInputType.number &&
          field.keyName != 'nationalId'
      ? int.parse(value)
      : value;
}

/// Thẻ tóm tắt trường scalar trả trực tiếp từ API.
class WorkspaceSummaryCard extends StatelessWidget {
  const WorkspaceSummaryCard({required this.fields, super.key});

  final Map<String, Object?> fields;

  @override
  Widget build(BuildContext context) => MetaLiftCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final entry in fields.entries) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  _humanize(entry.key),
                  style: const TextStyle(
                    color: MetaLiftDesignTokens.secondaryText,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  _humanizeValue(entry.value),
                  textAlign: TextAlign.right,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          if (entry.key != fields.keys.last) ...[
            const SizedBox(height: 10),
            const Divider(height: 1, color: MetaLiftDesignTokens.border),
            const SizedBox(height: 10),
          ],
        ],
      ],
    ),
  );
}

/// Thẻ danh sách ưu tiên tên, định danh và trạng thái từ payload thật.
class WorkspaceRecordCard extends StatelessWidget {
  const WorkspaceRecordCard({required this.data, this.onTap, super.key});

  final Map<String, Object?> data;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final title = _firstValue(data, const [
      'displayName',
      'fullName',
      'projectName',
      'leadName',
      'customerName',
      'name',
      'title',
      'code',
      'projectId',
      'leadId',
      'id',
    ]);
    final subtitle = _firstValue(data, const [
      'address',
      'objective',
      'serviceName',
      'stage',
      'status',
      'potential',
      'scheduledAt',
      'nextVisitAt',
      'createdAt',
    ]);
    final status = _firstValue(data, const ['status', 'stage', 'potential']);
    final scalarFields = data.entries
        .where(
          (entry) =>
              !const {
                'id',
                'projectId',
                'leadId',
                'createdAt',
                'updatedAt',
              }.contains(entry.key) &&
              entry.key != 'displayName' &&
              entry.value != null &&
              entry.value is! Map &&
              entry.value is! List,
        )
        .take(4)
        .toList(growable: false);
    return MetaLiftCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  title.isEmpty ? 'Bản ghi Meta Lift' : title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
              if (status.isNotEmpty)
                MetaLiftStatusBadge(
                  label: _humanizeValue(status),
                  kind: _statusKind(status),
                ),
            ],
          ),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              _humanizeValue(subtitle),
              style: const TextStyle(
                color: MetaLiftDesignTokens.secondaryText,
                height: 1.35,
              ),
            ),
          ],
          if (scalarFields.isNotEmpty) ...[
            const SizedBox(height: 12),
            for (final field in scalarFields)
              Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Text(
                  '${_humanize(field.key)}: ${_humanizeValue(field.value)}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: MetaLiftDesignTokens.secondaryText,
                    fontSize: 12,
                  ),
                ),
              ),
          ],
          if (onTap != null) ...[
            const SizedBox(height: 10),
            const Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  'Xem chi tiết',
                  style: TextStyle(
                    color: MetaLiftDesignTokens.link,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
                SizedBox(width: 4),
                Icon(Icons.chevron_right_rounded, size: 17),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Nhãn Screen ID hỗ trợ trace giữa Stitch và mã Flutter.
class WorkspaceScreenIdBadge extends StatelessWidget {
  const WorkspaceScreenIdBadge({required this.screenId, super.key});

  final String screenId;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: MetaLiftStatusBadge(label: screenId),
  );
}

/// Tìm field chuỗi đầu tiên có giá trị.
String _firstValue(Map<String, Object?> value, List<String> keys) {
  for (final key in keys) {
    final candidate = value[key];
    if (candidate != null && candidate.toString().trim().isNotEmpty) {
      return candidate.toString().trim();
    }
  }
  return '';
}

/// Rút gọn camelCase hoặc enum thành nhãn tiếng Việt dễ đọc.
String _humanize(String value) {
  final separated = value.replaceAllMapped(
    RegExp(r'([a-z0-9])([A-Z])'),
    (match) => '${match[1]} ${match[2]}',
  );
  return separated.replaceAll('_', ' ').trim();
}

/// Chuẩn hóa giá trị JSON đơn thành văn bản hiển thị.
String _humanizeValue(Object? value) {
  if (value == null) return '—';
  if (value is bool) return value ? 'Có' : 'Không';
  if (value is Map) return value.values.map(_humanizeValue).join(' • ');
  if (value is List) return value.map(_humanizeValue).join(', ');
  return value.toString().replaceAll('_', ' ');
}

/// Suy ra màu badge từ trạng thái API mà không tạo trạng thái mới.
MetaLiftStatusKind _statusKind(Object? value) {
  final status = value?.toString().toUpperCase() ?? '';
  if (status.contains('COMPLETE') ||
      status.contains('APPROVED') ||
      status.contains('SIGNED') ||
      status.contains('ACTIVE') ||
      status == 'SUCCESS') {
    return MetaLiftStatusKind.success;
  }
  if (status.contains('OVERDUE') ||
      status.contains('PENDING') ||
      status.contains('WAITING') ||
      status.contains('NEEDS')) {
    return MetaLiftStatusKind.warning;
  }
  if (status.contains('FAILED') || status.contains('REJECTED')) {
    return MetaLiftStatusKind.error;
  }
  return MetaLiftStatusKind.neutral;
}
