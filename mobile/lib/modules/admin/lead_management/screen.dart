import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/admin/lead_management/controller.dart';
import 'package:metalift_mobile/modules/admin/lead_management/lead_excel_workbook.dart';
import 'package:metalift_mobile/modules/admin/lead_management/lead_potential_field.dart';
import 'package:metalift_mobile/modules/admin/lead_management/model.dart';
import 'package:metalift_mobile/modules/admin/shared/widgets.dart';

/// Quản lý Lead, nhập hàng loạt qua Excel hoặc thủ công và phân công nhanh cho Sale.
class AdminLeadManagementScreen extends StatefulWidget {
  /// Tạo màn Lead từ controller Admin được inject ở composition root.
  const AdminLeadManagementScreen({required this.controller, super.key});

  final AdminLeadManagementController controller;

  @override
  State<AdminLeadManagementScreen> createState() =>
      _AdminLeadManagementScreenState();
}

enum _LeadTab { assign, registrations, batchImport }

class _AdminLeadManagementScreenState extends State<AdminLeadManagementScreen> {
  final List<_LeadDraft> _drafts = [_LeadDraft()];
  List<Map<String, Object?>> _leads = const [];
  List<Map<String, Object?>> _sales = const [];
  List<Map<String, Object?>> _registrations = const [];
  final Map<String, String> _selectedRegistrationSale = {};
  final Set<String> _selectedLeadIds = {};
  _LeadTab _tab = _LeadTab.assign;
  String? _selectedSaleId;
  String? _message;
  MlStatusKind _messageKind = MlStatusKind.info;
  List<Map<String, Object?>> _rowResults = const [];
  bool _loading = true;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    for (final draft in _drafts) {
      draft.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        widget.controller.loadFeature(
          'admin.leads',
          queryParameters: const {'page': 1, 'pageSize': 100},
        ),
        widget.controller.loadSales(),
        widget.controller.loadCustomerRegistrations(),
      ]);
      final leadState = results[0] as AdminLeadManagementModel;
      final sales = results[1] as List<Map<String, Object?>>;
      final registrations = results[2] as List<Map<String, Object?>>;
      if (mounted) {
        setState(() {
          _leads = leadState.records;
          _sales = sales;
          _registrations = registrations;
          _selectedLeadIds.removeWhere(
            (id) => !_leads.any((row) => row['leadId'].toString() == id),
          );
          _loading = false;
          if (leadState.error != null) {
            _message = leadState.error;
            _messageKind = MlStatusKind.error;
          }
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _loading = false;
          _message = error.toString();
          _messageKind = MlStatusKind.error;
        });
      }
    }
  }

  Future<void> _pickWorkbook() async {
    try {
      final picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['xlsx'],
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final rows = LeadExcelWorkbook.decode(bytes);
      setState(() {
        for (final draft in _drafts) {
          draft.dispose();
        }
        _drafts
          ..clear()
          ..addAll(rows.map(_LeadDraft.fromRow));
        if (_drafts.isEmpty) _drafts.add(_LeadDraft());
        _message =
            'Đã đọc ${rows.length} dòng. Kiểm tra dữ liệu rồi chọn “Thêm Lead”.';
        _messageKind = MlStatusKind.info;
      });
    } catch (error) {
      setState(() {
        _message = 'Không đọc được file Excel: $error';
        _messageKind = MlStatusKind.error;
      });
    }
  }

  Future<void> _downloadTemplate() async {
    final bytes = LeadExcelWorkbook.createTemplate();
    final saved = await FilePicker.saveFile(
      fileName: 'metalift_lead_template.xlsx',
      bytes: bytes,
      mimeType:
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      dialogTitle: 'Tải form nhập khách hàng',
    );
    if (mounted) {
      setState(() {
        _message = saved == null
            ? 'Đã hủy tải form.'
            : 'Đã lưu form nhập khách hàng.';
        _messageKind = saved == null
            ? MlStatusKind.neutral
            : MlStatusKind.success;
      });
    }
  }

  Future<void> _submitRows() async {
    final rows = <Map<String, Object?>>[];
    for (final draft in _drafts) {
      final row = draft.toRow();
      if (const [
        'phone',
        'fullName',
        'age',
        'address',
        'objective',
      ].every((key) => row[key].toString().trim().isEmpty)) {
        continue;
      }
      rows.add(row);
    }
    if (rows.isEmpty) {
      setState(() {
        _message = 'Nhập ít nhất một khách hàng.';
        _messageKind = MlStatusKind.warning;
      });
      return;
    }
    if (rows.length > 500) {
      setState(() {
        _message = 'Tối đa 500 khách hàng mỗi lần nhập.';
        _messageKind = MlStatusKind.warning;
      });
      return;
    }
    final invalidRows = <Map<String, Object?>>[];
    for (var index = 0; index < rows.length; index++) {
      final message = _validateRow(rows[index]);
      if (message != null) {
        invalidRows.add({
          'rowNumber': index + 1,
          'status': 'INVALID',
          'message': message,
        });
      }
    }
    if (invalidRows.isNotEmpty) {
      setState(() {
        _message = 'Vui lòng sửa dữ liệu chưa hợp lệ trước khi thêm Lead.';
        _messageKind = MlStatusKind.error;
        _rowResults = invalidRows;
      });
      return;
    }
    setState(() {
      _submitting = true;
      _message = null;
      _rowResults = const [];
    });
    try {
      final result = await widget.controller.importRows(rows);
      final created = result['createdCount'] ?? 0;
      final duplicates = result['duplicateCount'] ?? 0;
      final rejected = result['invalidCount'] ?? 0;
      final rowResults = (result['results'] as List? ?? const [])
          .whereType<Map<Object?, Object?>>()
          .map(
            (row) => {
              for (final entry in row.entries)
                entry.key.toString(): entry.value,
            },
          )
          .toList();
      setState(() {
        _message =
            'Đã thêm $created Lead chưa phân công; trùng $duplicates; lỗi $rejected.';
        _messageKind = MlStatusKind.success;
        _rowResults = rowResults;
        _drafts
          ..forEach((draft) => draft.dispose())
          ..clear()
          ..add(_LeadDraft());
        _submitting = false;
      });
      await _load();
    } catch (error) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _message = error.toString();
          _messageKind = MlStatusKind.error;
        });
      }
    }
  }

  String? _validateRow(Map<String, Object?> row) {
    final phone = row['phone'].toString().trim();
    if (phone.length < 8 || phone.length > 16) {
      return 'Số điện thoại cần có từ 8 đến 16 ký tự.';
    }
    if (row['fullName'].toString().trim().isEmpty) {
      return 'Nhập họ tên khách hàng.';
    }
    final age = int.tryParse(row['age'].toString());
    if (age == null || age < 1 || age > 120) {
      return 'Tuổi phải là số nguyên từ 1 đến 120.';
    }
    if (row['address'].toString().trim().isEmpty) {
      return 'Nhập địa chỉ khách hàng.';
    }
    if (row['objective'].toString().trim().isEmpty) {
      return 'Nhập nhu cầu khách hàng.';
    }
    if (!LeadPotentialField.isSupported(row['initialPotential'])) {
      return 'Chọn mức tiềm năng hợp lệ.';
    }
    return null;
  }

  Future<void> _assignSelected() async {
    if (_selectedSaleId == null || _selectedLeadIds.isEmpty) return;
    setState(() => _submitting = true);
    try {
      final result = await widget.controller.assignLeads(
        leadIds: _selectedLeadIds.toList(),
        saleId: _selectedSaleId!,
      );
      setState(() {
        _message =
            'Đã phân công ${result['assignedCount'] ?? _selectedLeadIds.length} Lead cho ${result['saleName'] ?? 'Sale'}.';
        _messageKind = MlStatusKind.success;
        _selectedLeadIds.clear();
        _selectedSaleId = null;
        _submitting = false;
      });
      await _load();
    } catch (error) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _message = error.toString();
          _messageKind = MlStatusKind.error;
        });
      }
    }
  }

  Future<void> _approveRegistration(Map<String, Object?> reg) async {
    final id = (reg['registrationId'] ?? '').toString();
    final saleId = _selectedRegistrationSale[id];
    if (id.isEmpty || saleId == null || saleId.isEmpty) {
      setState(() {
        _message = 'Vui lòng chọn Sale phụ trách trước khi duyệt.';
        _messageKind = MlStatusKind.warning;
      });
      return;
    }
    setState(() => _submitting = true);
    try {
      final result = await widget.controller.decideCustomerRegistration(
        registrationId: id,
        decision: 'APPROVE',
        saleId: saleId,
      );
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _message =
            'Đã duyệt tài khoản ${reg['username'] ?? ''} và giao cho ${result['assignedSaleName'] ?? 'Sale'}.';
        _messageKind = MlStatusKind.success;
      });
      await _load();
    } catch (error) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _message = error.toString();
          _messageKind = MlStatusKind.error;
        });
      }
    }
  }

  Future<void> _rejectRegistration(Map<String, Object?> reg) async {
    final id = (reg['registrationId'] ?? '').toString();
    if (id.isEmpty) return;
    final reasonController = TextEditingController();
    final reason = await showMlGlassSheet<String>(
      context: context,
      title: 'Từ chối đăng ký',
      subtitle: 'Nhập lý do từ chối tối thiểu 5 ký tự để lưu hồ sơ.',
      builder: (sheetContext) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MlTextField(
            controller: reasonController,
            label: 'Lý do từ chối *',
            hint: 'Ví dụ: Không liên hệ được qua số điện thoại',
            minLines: 2,
            maxLines: 4,
          ),
          const SizedBox(height: MlSpacing.lg),
          Row(
            children: [
              Expanded(
                child: MlButton(
                  label: 'Hủy',
                  variant: MlButtonVariant.secondary,
                  onPressed: () => Navigator.of(sheetContext).pop(),
                ),
              ),
              const SizedBox(width: MlSpacing.sm),
              Expanded(
                flex: 2,
                child: MlButton(
                  label: 'Xác nhận từ chối',
                  variant: MlButtonVariant.destructive,
                  onPressed: () {
                    final text = reasonController.text.trim();
                    if (text.length < 5) return;
                    Navigator.of(sheetContext).pop(text);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
    reasonController.dispose();
    if (reason == null || !mounted) return;
    setState(() => _submitting = true);
    try {
      await widget.controller.decideCustomerRegistration(
        registrationId: id,
        decision: 'REJECT',
        reason: reason,
      );
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _message = 'Đã từ chối yêu cầu đăng ký ${reg['username'] ?? ''}.';
        _messageKind = MlStatusKind.success;
      });
      await _load();
    } catch (error) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _message = error.toString();
          _messageKind = MlStatusKind.error;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final unassigned = _leads.where((row) => row['saleId'] == null).toList();
    final assigned = _leads.where((row) => row['saleId'] != null).toList();
    final pendingRegistrations = _registrations
        .where((row) => row['status'] == 'PENDING')
        .toList();

    return MlPageScaffold(
      title: 'Quản lý data khách hàng',
      subtitle: 'Nhập hồ sơ hàng loạt và phân phối data cho nhân viên Sale.',
      onRefresh: _load,
      actions: [
        MlIconChip(
          icon: Icons.refresh_rounded,
          tooltip: 'Làm mới',
          onPressed: _loading ? null : _load,
        ),
      ],
      children: [
        MlSegmentedControl<_LeadTab>(
          options: [
            MlSegmentOption(
              value: _LeadTab.assign,
              label: 'Phân công (${unassigned.length})',
            ),
            MlSegmentOption(
              value: _LeadTab.registrations,
              label: 'Đăng ký (${pendingRegistrations.length})',
            ),
            const MlSegmentOption(
              value: _LeadTab.batchImport,
              label: 'Nhập Excel',
            ),
          ],
          selected: _tab,
          onChanged: (value) => setState(() => _tab = value),
        ),
        if (_message != null) ...[
          const SizedBox(height: MlSpacing.md),
          MlBanner(message: _message!, kind: _messageKind),
        ],
        const SizedBox(height: MlSpacing.lg),
        if (_tab == _LeadTab.registrations) ...[
          if (_loading)
            const MlLoadingState(label: 'Đang tải yêu cầu đăng ký…')
          else if (_registrations.isEmpty)
            const MlEmptyState(
              title: 'Chưa có yêu cầu tự đăng ký',
              message: 'Khi khách hàng đăng ký tài khoản từ màn đăng nhập, yêu cầu sẽ xuất hiện tại đây.',
              icon: Icons.person_add_disabled_outlined,
            )
          else
            for (final reg in _registrations) ...[
              _buildRegistrationCard(context, reg),
              const SizedBox(height: MlSpacing.md),
            ],
        ] else if (_tab == _LeadTab.batchImport) ...[
          MlCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Thêm Lead hàng loạt',
                  style: theme.typography.headline.copyWith(
                    color: colors.label,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Nhập từng dòng hoặc tải file Excel mẫu. Lead mới sẽ vào hàng chờ chưa phân công.',
                  style: theme.typography.footnote.copyWith(
                    color: colors.secondaryLabel,
                  ),
                ),
                const SizedBox(height: MlSpacing.md),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    MlButton(
                      label: 'Tải form Excel',
                      icon: Icons.download_outlined,
                      variant: MlButtonVariant.secondary,
                      size: MlButtonSize.compact,
                      onPressed: _downloadTemplate,
                    ),
                    MlButton(
                      label: 'Chọn file Excel',
                      icon: Icons.upload_file_outlined,
                      variant: MlButtonVariant.tonal,
                      size: MlButtonSize.compact,
                      onPressed: _pickWorkbook,
                    ),
                    MlButton(
                      label: 'Thêm dòng',
                      icon: Icons.add_rounded,
                      variant: MlButtonVariant.ghost,
                      size: MlButtonSize.compact,
                      onPressed: () =>
                          setState(() => _drafts.add(_LeadDraft())),
                    ),
                  ],
                ),
                const SizedBox(height: MlSpacing.md),
                for (final (index, draft) in _drafts.indexed) ...[
                  _LeadDraftCard(
                    key: ObjectKey(draft),
                    index: index + 1,
                    draft: draft,
                    canRemove: _drafts.length > 1,
                    onPotentialChanged: (value) =>
                        setState(() => draft.potential = value),
                    onRemove: () => setState(() {
                      _drafts.removeAt(index).dispose();
                    }),
                  ),
                  const SizedBox(height: MlSpacing.sm),
                ],
                const SizedBox(height: MlSpacing.sm),
                MlButton(
                  label: 'Thêm Lead',
                  icon: Icons.person_add_alt_1_rounded,
                  isBusy: _submitting,
                  expand: true,
                  onPressed: _submitRows,
                ),
              ],
            ),
          ),
          if (_rowResults.isNotEmpty) ...[
            const SizedBox(height: MlSpacing.lg),
            const MlSectionHeader('Kết quả từng dòng'),
            MlInsetGroup(
              children: [
                for (final row in _rowResults)
                  MlListRow(
                    title:
                        'Dòng ${row['rowNumber']}: ${_statusLabel(row['status']?.toString())}',
                    subtitle: row['message']?.toString(),
                    leading: Icon(
                      _statusIcon(row['status']?.toString()),
                      color: row['status'] == 'CREATED'
                          ? colors.success
                          : colors.error,
                      size: 20,
                    ),
                    showChevron: false,
                  ),
              ],
            ),
          ],
        ] else ...[
          if (_selectedLeadIds.isNotEmpty) ...[
            MlCard(
              backgroundColor: Color.alphaBlend(
                colors.accentSoft,
                colors.surface,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Đã chọn ${_selectedLeadIds.length} Lead để phân công',
                    style: theme.typography.subheadEmphasized.copyWith(
                      color: colors.label,
                    ),
                  ),
                  const SizedBox(height: MlSpacing.sm),
                  MlPickerField<String>(
                    label: 'Phân công cho Sale',
                    value: _selectedSaleId,
                    prefixIcon: Icons.support_agent_outlined,
                    options: [
                      for (final sale in _sales)
                        MlPickerOption(
                          value: sale['saleId'].toString(),
                          label: (sale['displayName'] ?? '').toString(),
                          icon: Icons.person_outline_rounded,
                        ),
                    ],
                    onChanged: (value) =>
                        setState(() => _selectedSaleId = value),
                  ),
                  const SizedBox(height: MlSpacing.md),
                  MlButton(
                    label: 'Phân công Lead đã chọn',
                    icon: Icons.assignment_ind_outlined,
                    isBusy: _submitting,
                    expand: true,
                    onPressed: _selectedSaleId == null ? null : _assignSelected,
                  ),
                ],
              ),
            ),
            const SizedBox(height: MlSpacing.lg),
          ],
          MlSectionHeader(
            'Chưa phân công',
            trailingText: '${unassigned.length} Lead',
          ),
          if (_loading)
            const MlLoadingState(label: 'Đang tải danh sách Lead…')
          else if (unassigned.isEmpty)
            const MlEmptyState(
              title: 'Không có Lead chờ phân công',
              message:
                  'Chuyển sang mục "Nhập Excel" để thêm data khách hàng mới.',
              icon: Icons.how_to_reg_outlined,
            )
          else
            MlInsetGroup(
              children: [
                for (final lead in unassigned)
                  MlChecklistTile(
                    title: (lead['customerName'] ?? 'Khách hàng').toString(),
                    subtitle:
                        '${lead['phoneMasked'] ?? 'Chưa có SĐT'} • Chưa phân công',
                    checked: _selectedLeadIds.contains(
                      lead['leadId'].toString(),
                    ),
                    onChanged: (selected) => setState(() {
                      final id = lead['leadId'].toString();
                      if (selected) {
                        _selectedLeadIds.add(id);
                      } else {
                        _selectedLeadIds.remove(id);
                      }
                    }),
                  ),
              ],
            ),
          const SizedBox(height: MlSpacing.xl),
          MlSectionHeader(
            'Đã phân công & Theo dõi chăm sóc',
            trailingText: '${assigned.length} Lead',
          ),
          if (!_loading && assigned.isEmpty)
            const MlEmptyState(
              title: 'Chưa có Lead nào được phân công',
              message: 'Chọn Lead chưa phân công ở trên để giao cho Sale.',
              icon: Icons.support_agent_outlined,
            )
          else
            for (final lead in assigned) ...[
              MlCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            (lead['customerName'] ?? 'Khách hàng').toString(),
                            style: theme.typography.headline.copyWith(
                              color: colors.label,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        MlStatusBadge(
                          label: _careStatusLabel(
                            lead['careStatus']?.toString(),
                          ),
                          kind: _careStatusKind(lead['careStatus']?.toString()),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Sale: ${lead['saleDisplayName'] ?? '—'} • Tiềm năng: ${_potentialLabel(lead['potential']?.toString())}',
                      style: theme.typography.footnote.copyWith(
                        color: colors.secondaryLabel,
                      ),
                    ),
                    if (lead['nextFollowUpAt'] != null) ...[
                      const SizedBox(height: 5),
                      Text(
                        'Hẹn chăm sóc: ${adminFormatDate(lead['nextFollowUpAt']?.toString())}',
                        style: theme.typography.caption1.tabular.copyWith(
                          color: colors.tertiaryLabel,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: MlSpacing.sm),
            ],
        ],
      ],
    );
  }

  Widget _buildRegistrationCard(
    BuildContext context,
    Map<String, Object?> reg,
  ) {
    final theme = context.ml;
    final colors = theme.colors;
    final id = (reg['registrationId'] ?? '').toString();
    final status = (reg['status'] ?? 'PENDING').toString().toUpperCase();
    final isPending = status == 'PENDING';
    final statusLabel = switch (status) {
      'APPROVED' => 'Đã duyệt',
      'REJECTED' => 'Đã từ chối',
      _ => 'Chờ duyệt',
    };
    final statusKind = switch (status) {
      'APPROVED' => MlStatusKind.success,
      'REJECTED' => MlStatusKind.error,
      _ => MlStatusKind.warning,
    };

    return MlCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  (reg['fullName'] ?? 'Khách hàng').toString(),
                  style: theme.typography.headline.copyWith(
                    color: colors.label,
                  ),
                ),
              ),
              const SizedBox(width: MlSpacing.sm),
              MlStatusBadge(label: statusLabel, kind: statusKind),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Tài khoản: ${reg['username'] ?? '—'} • Năm sinh: ${reg['birthYear'] ?? '—'}',
            style: theme.typography.footnote.copyWith(
              color: colors.secondaryLabel,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Số điện thoại: ${reg['phone'] ?? '—'}',
            style: theme.typography.footnote.tabular.copyWith(
              color: colors.secondaryLabel,
            ),
          ),
          if (!isPending && reg['assignedSaleName'] != null) ...[
            const SizedBox(height: 4),
            Text(
              'Sale phụ trách: ${reg['assignedSaleName']}',
              style: theme.typography.caption1.copyWith(
                color: colors.tertiaryLabel,
              ),
            ),
          ],
          if (!isPending && reg['decisionReason'] != null) ...[
            const SizedBox(height: 4),
            Text(
              'Lý do: ${reg['decisionReason']}',
              style: theme.typography.caption1.copyWith(
                color: colors.tertiaryLabel,
              ),
            ),
          ],
          if (isPending) ...[
            const SizedBox(height: MlSpacing.md),
            MlPickerField<String>(
              label: 'Chọn Sale chăm sóc',
              value: _selectedRegistrationSale[id],
              prefixIcon: Icons.support_agent_outlined,
              options: [
                for (final sale in _sales)
                  MlPickerOption(
                    value: sale['saleId'].toString(),
                    label: (sale['displayName'] ?? '').toString(),
                    icon: Icons.person_outline_rounded,
                  ),
              ],
              onChanged: (value) {
                if (value == null) return;
                setState(() => _selectedRegistrationSale[id] = value);
              },
            ),
            const SizedBox(height: MlSpacing.md),
            Row(
              children: [
                Expanded(
                  child: MlButton(
                    label: 'Từ chối',
                    variant: MlButtonVariant.destructive,
                    size: MlButtonSize.compact,
                    onPressed: _submitting
                        ? null
                        : () => _rejectRegistration(reg),
                  ),
                ),
                const SizedBox(width: MlSpacing.sm),
                Expanded(
                  flex: 2,
                  child: MlButton(
                    label: 'Duyệt & phân Sale',
                    icon: Icons.check_rounded,
                    size: MlButtonSize.compact,
                    isBusy: _submitting,
                    onPressed:
                        _submitting || _selectedRegistrationSale[id] == null
                        ? null
                        : () => _approveRegistration(reg),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

String _potentialLabel(String? value) => switch (value?.toUpperCase()) {
  'HOT' => 'Rất tiềm năng',
  'WARM' => 'Tiềm năng cao',
  'COOL' => 'Đang cân nhắc',
  'COLD' => 'Tiềm năng thấp',
  'NOT_INTERESTED' => 'Chưa quan tâm',
  _ => 'Chưa đánh giá',
};

String _careStatusLabel(String? status) => switch (status?.toUpperCase()) {
  'NEW' => 'Mới tiếp nhận',
  'CARING' => 'Đang chăm sóc',
  'AGREED_TO_SIGN' => 'Đồng ý ký',
  'SIGNED' => 'Đã ký HĐ',
  'NOT_INTERESTED' => 'Không có nhu cầu',
  _ => status ?? 'Mới tiếp nhận',
};

MlStatusKind _careStatusKind(String? status) => switch (status?.toUpperCase()) {
  'AGREED_TO_SIGN' || 'SIGNED' => MlStatusKind.success,
  'CARING' => MlStatusKind.warning,
  _ => MlStatusKind.neutral,
};

String _statusLabel(String? status) => switch (status) {
  'CREATED' => 'Đã thêm',
  'DUPLICATE' => 'Trùng số điện thoại',
  'INVALID' => 'Dữ liệu chưa hợp lệ',
  _ => 'Chưa rõ kết quả',
};

IconData _statusIcon(String? status) => switch (status) {
  'CREATED' => Icons.check_circle_outline_rounded,
  'DUPLICATE' => Icons.phone_missed_outlined,
  'INVALID' => Icons.error_outline_rounded,
  _ => Icons.info_outline_rounded,
};

class _LeadDraft {
  _LeadDraft({
    String? phone,
    String? fullName,
    String? age,
    String? address,
    String? objective,
    String? potential,
  }) : phone = TextEditingController(text: phone),
       fullName = TextEditingController(text: fullName),
       age = TextEditingController(text: age),
       address = TextEditingController(text: address),
       objective = TextEditingController(text: objective),
       potential = potential ?? 'UNKNOWN';

  factory _LeadDraft.fromRow(Map<String, Object?> row) => _LeadDraft(
    phone: row['phone']?.toString(),
    fullName: row['fullName']?.toString(),
    age: row['age']?.toString(),
    address: row['address']?.toString(),
    objective: row['objective']?.toString(),
    potential: row['initialPotential']?.toString(),
  );

  final TextEditingController phone;
  final TextEditingController fullName;
  final TextEditingController age;
  final TextEditingController address;
  final TextEditingController objective;
  String potential;

  Map<String, Object?> toRow() => {
    'phone': phone.text.trim(),
    'fullName': fullName.text.trim(),
    'age': int.tryParse(age.text.trim()) ?? age.text.trim(),
    'address': address.text.trim(),
    'objective': objective.text.trim(),
    'initialPotential': potential,
  };

  void dispose() {
    phone.dispose();
    fullName.dispose();
    age.dispose();
    address.dispose();
    objective.dispose();
  }
}

class _LeadDraftCard extends StatelessWidget {
  const _LeadDraftCard({
    required this.index,
    required this.draft,
    required this.canRemove,
    required this.onPotentialChanged,
    required this.onRemove,
    super.key,
  });

  final int index;
  final _LeadDraft draft;
  final bool canRemove;
  final ValueChanged<String> onPotentialChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    return MlCard(
      backgroundColor: colors.surfaceSecondary,
      elevated: false,
      padding: const EdgeInsets.all(MlSpacing.md),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Khách hàng $index',
                  style: theme.typography.subheadEmphasized.copyWith(
                    color: colors.label,
                  ),
                ),
              ),
              if (canRemove)
                IconButton(
                  tooltip: 'Xóa dòng',
                  onPressed: onRemove,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: colors.error,
                    size: 20,
                  ),
                ),
            ],
          ),
          const SizedBox(height: MlSpacing.xs),
          MlTextField(
            controller: draft.phone,
            label: 'Số điện thoại',
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: MlSpacing.sm),
          MlTextField(controller: draft.fullName, label: 'Họ tên'),
          const SizedBox(height: MlSpacing.sm),
          MlTextField(
            controller: draft.age,
            label: 'Tuổi',
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: MlSpacing.sm),
          MlTextField(controller: draft.address, label: 'Địa chỉ'),
          const SizedBox(height: MlSpacing.sm),
          MlTextField(controller: draft.objective, label: 'Nhu cầu'),
          const SizedBox(height: MlSpacing.sm),
          LeadPotentialField(
            value: draft.potential,
            onChanged: onPotentialChanged,
          ),
        ],
      ),
    );
  }
}
