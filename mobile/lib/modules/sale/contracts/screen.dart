import 'dart:async';

import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/sale/contracts/controller.dart';
import 'package:metalift_mobile/modules/shared/meta_lift_components.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// Quản lý yêu cầu hợp đồng và trạng thái ký do API Sale trả về.
class SaleContractScreen extends StatefulWidget {
  const SaleContractScreen({
    required this.controller,
    required this.onOpenRecord,
    required this.onOpenRequest,
    required this.onOpenSigningRecords,
    super.key,
  });
  final SaleContractsController controller;
  final ValueChanged<String> onOpenRecord;
  final ValueChanged<String> onOpenRequest;
  final VoidCallback onOpenSigningRecords;

  @override
  State<SaleContractScreen> createState() => _SaleContractScreenState();
}

class _SaleContractScreenState extends State<SaleContractScreen> {
  static const _statuses = [
    ('PENDING', 'Chờ duyệt'),
    ('APPROVED', 'Đã duyệt'),
    ('NEEDS_INFO', 'Cần bổ sung'),
    ('REJECTED', 'Từ chối'),
  ];

  String _status = 'PENDING';

  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: widget.controller,
    title: 'Hợp đồng',
    subtitle: 'Theo dõi yêu cầu hợp đồng, lịch ký và trạng thái xử lý.',
    screenId: 'S03',
    endpointKey: 'sale.contract.requests',
    queryParameters: {'page': 1, 'pageSize': 100, 'status': _status},
    headerWidgets: [
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (status, label) in _statuses)
            ChoiceChip(
              label: Text(label),
              selected: _status == status,
              onSelected: (_) => setState(() => _status = status),
            ),
        ],
      ),
      const SizedBox(height: 12),
    ],
    searchEnabled: true,
    unavailableMessage: 'Backend chưa có API đổi hoặc hủy lịch ký. Yêu cầu sai lịch cần xử lý qua quy trình Admin hiện hành.',
    emptyMessage: 'Chưa có yêu cầu hợp đồng trong phạm vi tài khoản này.',
    onOpenRecord: (row) {
      final recordId = WorkspaceData.idFrom(row, 'recordId');
      final requestId = WorkspaceData.idFrom(row, 'requestId');
      if (recordId.isNotEmpty) {
        widget.onOpenRecord(recordId);
      } else if (requestId.isNotEmpty) {
        widget.onOpenRequest(requestId);
      }
    },
    action: const WorkspaceFormAction(
      label: 'Lập lịch ký',
      endpointKey: 'sale.signing.record.create',
      fields: [
        WorkspaceFormField(
          keyName: 'requestId',
          label: 'Mã yêu cầu đã được duyệt',
          required: true,
        ),
        WorkspaceFormField(
          keyName: 'plannedDate',
          label: 'Ngày ký dự kiến (YYYY-MM-DD)',
          required: true,
          hint: '2027-01-15',
        ),
      ],
      pathParameterFields: {'requestId': 'requestId'},
      notice: 'Chỉ yêu cầu APPROVED mới được lập lịch; backend kiểm tra ngày và trạng thái.',
    ),
    footerWidgets: [
      const SizedBox(height: 10),
      OutlinedButton.icon(
        onPressed: widget.onOpenSigningRecords,
        icon: const Icon(Icons.event_note_outlined),
        label: const Text('Xem lịch ký'),
      ),
    ],
  );
}

/// Danh sách SigningRecord và điều hướng đến xác nhận ký thực tế.

/// Danh sách SigningRecord và điều hướng đến xác nhận ký thực tế.
class SaleSigningRecordsScreen extends StatelessWidget {
  /// Tạo màn hình với callback mở record đã chọn.
  const SaleSigningRecordsScreen({
    required this.controller,
    required this.onOpenRecord,
    super.key,
  });

  final SaleContractsController controller;
  final ValueChanged<String> onOpenRecord;

  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: controller,
    title: 'Lịch ký hợp đồng',
    subtitle: 'Danh sách lịch đã được backend tạo.',
    screenId: 'S03',
    endpointKey: 'sale.signing.records',
    queryParameters: const {'page': 1, 'pageSize': 100},
    onOpenRecord: (row) {
      final id = WorkspaceData.idFrom(row, 'recordId');
      if (id.isNotEmpty) onOpenRecord(id);
    },
  );
}

/// Chi tiết yêu cầu hợp đồng; chỉ trạng thái NEEDS_INFO cho phép gửi bổ sung.

/// Chi tiết yêu cầu hợp đồng; chỉ trạng thái NEEDS_INFO cho phép gửi bổ sung.
class SaleContractRequestDetailScreen extends StatefulWidget {
  /// Tạo màn hình chi tiết cùng callback lập lịch ký đã duyệt.
  const SaleContractRequestDetailScreen({
    required this.controller,
    required this.requestId,
    required this.onScheduleSigning,
    super.key,
  });

  final SaleContractsController controller;
  final String requestId;
  final VoidCallback onScheduleSigning;

  @override
  State<SaleContractRequestDetailScreen> createState() =>
      _SaleContractRequestDetailScreenState();
}

class _SaleContractRequestDetailScreenState
    extends State<SaleContractRequestDetailScreen> {
  final _fullName = TextEditingController();
  final _age = TextEditingController();
  final _nationalId = TextEditingController();
  final _address = TextEditingController();
  final _serviceName = TextEditingController();
  Object? _data;
  bool _loading = true;
  bool _submitting = false;
  String? _error;
  String? _notice;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _fullName.dispose();
    _age.dispose();
    _nationalId.dispose();
    _address.dispose();
    _serviceName.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.controller.read(
        'sale.contract.request.detail',
        pathParameters: {'requestId': widget.requestId},
      );
      final map = WorkspaceData.asMap(data);
      final customer = WorkspaceData.asMap(map['customer']);
      if (mounted) {
        setState(() {
          _data = data;
          _fullName.text = WorkspaceData.firstValue(customer, const [
            'fullName',
          ]);
          _age.text = WorkspaceData.firstValue(customer, const ['age']);
          _nationalId.text = WorkspaceData.firstValue(customer, const [
            'nationalId',
          ]);
          _address.text = WorkspaceData.firstValue(customer, const ['address']);
          _serviceName.text = WorkspaceData.firstValue(customer, const [
            'serviceName',
          ]);
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resubmit() async {
    final name = _fullName.text.trim();
    final ageText = _age.text.trim();
    final nationalId = _nationalId.text.trim();
    final address = _address.text.trim();
    final serviceName = _serviceName.text.trim();
    if (name.isEmpty || address.isEmpty || serviceName.isEmpty) {
      setState(() => _error = 'Họ tên, địa chỉ và dịch vụ là bắt buộc.');
      return;
    }
    if (ageText.isNotEmpty && int.tryParse(ageText) == null) {
      setState(() => _error = 'Tuổi phải là số nguyên.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
      _notice = null;
    });
    try {
      await widget.controller.submit(
        'sale.contract.request.resubmit',
        pathParameters: {'requestId': widget.requestId},
        data: {
          'customer': {
            'fullName': name,
            if (ageText.isNotEmpty) 'age': int.parse(ageText),
            'nationalId': nationalId,
            'address': address,
            'serviceName': serviceName,
          },
        },
      );
      if (mounted) {
        setState(() => _notice = 'Yêu cầu bổ sung đã được máy chủ tiếp nhận.');
      }
      await _load();
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final request = WorkspaceData.asMap(_data);
    final status = WorkspaceData.firstValue(request, const [
      'status',
    ]).toUpperCase();
    return MetaLiftPage(
      title: 'Chi tiết yêu cầu hợp đồng',
      subtitle: widget.requestId,
      children: [
        const WorkspaceScreenIdBadge(screenId: 'S03'),
        const SizedBox(height: 12),
        if (_loading)
          const MetaLiftLoadingState()
        else if (_data != null)
          WorkspaceRecordCard(data: request)
        else
          MetaLiftNotice(
            title: 'Không tải được yêu cầu',
            message: _error ?? 'Thử tải lại dữ liệu.',
            kind: MetaLiftStatusKind.error,
          ),
        if (status == 'NEEDS_INFO') ...[
          const SizedBox(height: 14),
          const MetaLiftSectionTitle('Bổ sung hồ sơ theo phản hồi Admin'),
          const SizedBox(height: 8),
          MetaLiftTextField(controller: _fullName, label: 'Họ và tên'),
          const SizedBox(height: 8),
          MetaLiftTextField(
            controller: _age,
            label: 'Tuổi',
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 8),
          MetaLiftTextField(
            controller: _nationalId,
            label: 'CCCD',
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 8),
          MetaLiftTextField(controller: _address, label: 'Địa chỉ'),
          const SizedBox(height: 8),
          MetaLiftTextField(controller: _serviceName, label: 'Loại dịch vụ'),
          const SizedBox(height: 10),
          MetaLiftPrimaryButton(
            label: 'Gửi lại yêu cầu',
            icon: Icons.send_outlined,
            isBusy: _submitting,
            onPressed: _resubmit,
          ),
        ] else if (status == 'APPROVED') ...[
          const SizedBox(height: 12),
          MetaLiftPrimaryButton(
            label: 'Lập lịch ký',
            icon: Icons.event_available_outlined,
            onPressed: widget.onScheduleSigning,
          ),
        ],
        if (_notice != null) ...[
          const SizedBox(height: 10),
          MetaLiftNotice(title: 'Trạng thái', message: _notice!),
        ],
        if (_error != null && _data != null) ...[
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

/// Tạo SigningRecord khi yêu cầu hợp đồng đã được Admin duyệt.

/// Tạo SigningRecord khi yêu cầu hợp đồng đã được Admin duyệt.
class SaleSigningScheduleScreen extends StatelessWidget {
  /// Tạo form lập lịch theo requestId.
  const SaleSigningScheduleScreen({
    required this.controller,
    required this.requestId,
    super.key,
  });

  final SaleContractsController controller;
  final String requestId;

  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: controller,
    title: 'Lên lịch ký hợp đồng',
    subtitle: 'Yêu cầu $requestId',
    screenId: 'S03',
    endpointKey: 'sale.contract.request.detail',
    pathParameters: {'requestId': requestId},
    action: WorkspaceFormAction(
      label: 'Tạo lịch ký',
      endpointKey: 'sale.signing.record.create',
      pathParameters: {'requestId': requestId},
      fields: const [
        WorkspaceFormField(
          keyName: 'plannedDate',
          label: 'Ngày ký dự kiến (YYYY-MM-DD)',
          hint: '2027-01-15',
          required: true,
        ),
      ],
      notice: 'Máy chủ kiểm tra trạng thái APPROVED và ngày không ở quá khứ.',
    ),
  );
}

/// Hiệu suất Sale hiển thị báo cáo tổng hợp thực tế và đánh giá chăm sóc.
