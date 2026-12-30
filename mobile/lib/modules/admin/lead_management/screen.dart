import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/admin/lead_management/controller.dart';
import 'package:metalift_mobile/modules/admin/lead_management/lead_excel_workbook.dart';
import 'package:metalift_mobile/modules/admin/lead_management/lead_potential_field.dart';
import 'package:metalift_mobile/modules/admin/lead_management/model.dart';
import 'package:metalift_mobile/modules/admin/shared/widgets.dart';

/// Quản lý Lead, nhận hồ sơ hàng loạt và giao Lead cho Sale.
class AdminLeadManagementScreen extends StatefulWidget {
  /// Tạo màn Lead từ controller Admin được inject ở composition root.
  const AdminLeadManagementScreen({required this.controller, super.key});

  /// Controller đọc danh sách, nhập Lead và phân công Sale.
  final AdminLeadManagementController controller;

  @override
  State<AdminLeadManagementScreen> createState() =>
      _AdminLeadManagementScreenState();
}

class _AdminLeadManagementScreenState extends State<AdminLeadManagementScreen> {
  final List<_LeadDraft> _drafts = [_LeadDraft()];
  List<Map<String, Object?>> _leads = const [];
  List<Map<String, Object?>> _sales = const [];
  final Set<String> _selectedLeadIds = {};
  String? _selectedSaleId;
  String? _message;
  List<Map<String, Object?>> _rowResults = const [];
  bool _loading = true;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final draft in _drafts) {
      draft.dispose();
    }
    super.dispose();
  }

  /// Tải Lead và Sale, giữ các Lead chưa phân công cho thao tác batch.
  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        widget.controller.loadFeature(
          'admin.leads',
          queryParameters: const {'page': 1, 'pageSize': 100},
        ),
        widget.controller.loadSales(),
      ]);
      final leadState = results[0] as AdminLeadManagementModel;
      final sales = results[1] as List<Map<String, Object?>>;
      if (mounted) {
        setState(() {
          _leads = leadState.records;
          _sales = sales;
          _selectedLeadIds.removeWhere(
            (id) => !_leads.any((row) => row['leadId'].toString() == id),
          );
          _loading = false;
          if (leadState.error != null) _message = leadState.error;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _loading = false;
          _message = error.toString();
        });
      }
    }
  }

  /// Chọn file XLSX và chuyển các hàng thành dữ liệu chờ preview.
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
      });
    } catch (error) {
      setState(() => _message = 'Không đọc được file Excel: $error');
    }
  }

  /// Tạo workbook mẫu có header đúng contract Lead.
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
      setState(
        () => _message = saved == null
            ? 'Đã hủy tải form.'
            : 'Đã lưu form nhập khách hàng.',
      );
    }
  }

  /// Kiểm tra dòng nhập tay rồi gửi các dòng hợp lệ đến API batch.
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
      setState(() => _message = 'Nhập ít nhất một khách hàng.');
      return;
    }
    if (rows.length > 500) {
      setState(() => _message = 'Tối đa 500 khách hàng mỗi lần nhập.');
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
        });
      }
    }
  }

  /// Kiểm tra các trường bắt buộc của một dòng trước khi gọi API.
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

  /// Giao tất cả Lead đã chọn cho một Sale đang hoạt động.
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
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final unassigned = _leads.where((row) => row['saleId'] == null).toList();
    final assigned = _leads.where((row) => row['saleId'] != null).toList();
    return AdminPageContainer(
      children: [
        const Text(
          'Quản lý data khách hàng',
          style: TextStyle(
            color: AdminDesignColors.text,
            fontSize: 25,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'Nhập hồ sơ trước, sau đó phân công cho Sale.',
          style: TextStyle(color: AdminDesignColors.secondaryText),
        ),
        const SizedBox(height: 16),
        AdminCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Thêm hàng loạt',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
              ),
              const SizedBox(height: 8),
              const Text(
                'Nhập từng dòng hoặc tải form Excel. Lead mới sẽ vào hàng chờ chưa phân công.',
              ),
              const SizedBox(height: 4),
              Text(
                'Cột: phone, fullName, age, address, objective, initialPotential. Giá trị tiềm năng: ${LeadPotentialField.supportedValues.join(', ')}.',
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _downloadTemplate,
                    icon: const Icon(Icons.download_outlined),
                    label: const Text('Tải form Excel'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _pickWorkbook,
                    icon: const Icon(Icons.upload_file_outlined),
                    label: const Text('Chọn file Excel'),
                  ),
                  TextButton.icon(
                    onPressed: () => setState(() => _drafts.add(_LeadDraft())),
                    icon: const Icon(Icons.add),
                    label: const Text('Thêm dòng'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              for (final (index, draft) in _drafts.indexed)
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
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _submitting ? null : _submitRows,
                  icon: _submitting
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.person_add_alt_1),
                  label: const Text('Thêm Lead'),
                ),
              ),
            ],
          ),
        ),
        if (_message != null) ...[
          const SizedBox(height: 10),
          AdminCard(child: Text(_message!)),
        ],
        if (_rowResults.isNotEmpty) ...[
          const SizedBox(height: 8),
          AdminCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Kết quả từng dòng',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                for (final row in _rowResults)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(_statusIcon(row['status']?.toString())),
                    title: Text(
                      'Dòng ${row['rowNumber']}: ${_statusLabel(row['status']?.toString())}',
                    ),
                    subtitle: row['message'] == null
                        ? null
                        : Text(row['message'].toString()),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 20),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Chưa phân công',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ),
            Text(
              '${unassigned.length} Lead',
              style: const TextStyle(color: AdminDesignColors.secondaryText),
            ),
            IconButton(
              onPressed: _load,
              tooltip: 'Làm mới',
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        if (_selectedLeadIds.isNotEmpty) ...[
          AdminCard(
            child: Column(
              children: [
                Text('${_selectedLeadIds.length} Lead đã chọn'),
                DropdownButtonFormField<String>(
                  initialValue: _selectedSaleId,
                  decoration: const InputDecoration(labelText: 'Phân cho Sale'),
                  items: [
                    for (final sale in _sales)
                      DropdownMenuItem(
                        value: sale['saleId'].toString(),
                        child: Text((sale['displayName'] ?? '').toString()),
                      ),
                  ],
                  onChanged: (value) => setState(() => _selectedSaleId = value),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _submitting || _selectedSaleId == null
                        ? null
                        : _assignSelected,
                    child: const Text('Phân công Lead đã chọn'),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (_loading)
          const AdminStateMessage(message: 'Đang tải Lead…', isLoading: true)
        else if (unassigned.isEmpty)
          const AdminStateMessage(
            message: 'Chưa có Lead trong hàng chờ phân công.',
          )
        else
          for (final lead in unassigned)
            CheckboxListTile(
              value: _selectedLeadIds.contains(lead['leadId'].toString()),
              onChanged: (selected) => setState(() {
                final id = lead['leadId'].toString();
                if (selected == true) {
                  _selectedLeadIds.add(id);
                } else {
                  _selectedLeadIds.remove(id);
                }
              }),
              title: Text((lead['customerName'] ?? 'Lead').toString()),
              subtitle: Text(
                '${lead['phoneMasked'] ?? 'Chưa có số điện thoại'} • Chưa phân công',
              ),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
            ),
        const SizedBox(height: 20),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Đã phân công & Theo dõi chăm sóc',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ),
            Text(
              '${assigned.length} Lead',
              style: const TextStyle(color: AdminDesignColors.secondaryText),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (!_loading && assigned.isEmpty)
          const AdminStateMessage(message: 'Chưa có Lead nào được phân công.')
        else
          for (final lead in assigned) ...[
            AdminCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          (lead['customerName'] ?? 'Lead').toString(),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      AdminStatusBadge(
                        label: _careStatusLabel(
                          lead['careStatus']?.toString(),
                        ),
                        kind: _careStatusKind(lead['careStatus']?.toString()),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Sale: ${lead['saleDisplayName'] ?? '—'} • Tiềm năng: ${lead['potential'] ?? 'UNKNOWN'}',
                    style: const TextStyle(
                      color: AdminDesignColors.secondaryText,
                      fontSize: 12,
                    ),
                  ),
                  if (lead['nextFollowUpAt'] != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      'Hẹn chăm sóc: ${adminFormatDate(lead['nextFollowUpAt']?.toString())}',
                      style: const TextStyle(
                        color: AdminDesignColors.secondaryText,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
      ],
    );
  }
}

String _careStatusLabel(String? status) => switch (status?.toUpperCase()) {
  'NEW' => 'Mới tiếp nhận',
  'CARING' => 'Đang chăm sóc',
  'AGREED_TO_SIGN' => 'Đồng ý ký',
  'SIGNED' => 'Đã ký HĐ',
  'NOT_INTERESTED' => 'Không có nhu cầu',
  _ => status ?? 'Mới tiếp nhận',
};

AdminStatusKind _careStatusKind(String? status) =>
    switch (status?.toUpperCase()) {
      'AGREED_TO_SIGN' || 'SIGNED' => AdminStatusKind.success,
      'CARING' => AdminStatusKind.warning,
      _ => AdminStatusKind.neutral,
    };

String _statusLabel(String? status) => switch (status) {
  'CREATED' => 'Đã thêm',
  'DUPLICATE' => 'Trùng số điện thoại',
  'INVALID' => 'Dữ liệu chưa hợp lệ',
  _ => 'Chưa rõ kết quả',
};

IconData _statusIcon(String? status) => switch (status) {
  'CREATED' => Icons.check_circle_outline,
  'DUPLICATE' => Icons.phone_missed_outlined,
  'INVALID' => Icons.error_outline,
  _ => Icons.info_outline,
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
    super.key,
    required this.index,
    required this.draft,
    required this.canRemove,
    required this.onPotentialChanged,
    required this.onRemove,
  });
  final int index;
  final _LeadDraft draft;
  final bool canRemove;
  final ValueChanged<String> onPotentialChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => Card(
    color: AdminDesignColors.background,
    child: Padding(
      padding: const EdgeInsets.all(10),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Khách hàng $index',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              if (canRemove)
                IconButton(
                  onPressed: onRemove,
                  icon: const Icon(Icons.delete_outline),
                ),
            ],
          ),
          TextField(
            controller: draft.phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Số điện thoại'),
          ),
          TextField(
            controller: draft.fullName,
            decoration: const InputDecoration(labelText: 'Họ tên'),
          ),
          TextField(
            controller: draft.age,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Tuổi'),
          ),
          TextField(
            controller: draft.address,
            decoration: const InputDecoration(labelText: 'Địa chỉ'),
          ),
          TextField(
            controller: draft.objective,
            decoration: const InputDecoration(labelText: 'Nhu cầu'),
          ),
          LeadPotentialField(
            value: draft.potential,
            onChanged: onPotentialChanged,
          ),
        ],
      ),
    ),
  );
}
