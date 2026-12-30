import 'dart:async';

import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/sale/contracts/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// Quản lý yêu cầu hợp đồng và trạng thái ký cho nhân viên Sale.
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
  static const _statusOptions = [
    MlSegmentOption(value: 'PENDING', label: 'Chờ duyệt'),
    MlSegmentOption(value: 'APPROVED', label: 'Đã duyệt'),
    MlSegmentOption(value: 'NEEDS_INFO', label: 'Bổ sung'),
    MlSegmentOption(value: 'REJECTED', label: 'Từ chối'),
  ];

  String _status = 'PENDING';

  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: widget.controller,
    title: 'Hợp đồng',
    subtitle: 'Theo dõi yêu cầu phê duyệt hợp đồng và lịch ký với khách hàng.',
    screenId: 'S03',
    endpointKey: 'sale.contract.requests',
    queryParameters: {'page': 1, 'pageSize': 100, 'status': _status},
    headerWidgets: [
      MlSegmentedControl<String>(
        options: _statusOptions,
        selected: _status,
        onChanged: (value) => setState(() => _status = value),
      ),
      const SizedBox(height: MlSpacing.md),
    ],
    searchEnabled: true,
    emptyMessage: 'Chưa có yêu cầu hợp đồng ở trạng thái này.',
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
          label: 'Ngày ký dự kiến',
          required: true,
          dateOnly: true,
        ),
      ],
      pathParameterFields: {'requestId': 'requestId'},
      notice: 'Chỉ yêu cầu đã duyệt mới được lập lịch ký.',
    ),
    footerWidgets: [
      const SizedBox(height: MlSpacing.md),
      MlButton(
        label: 'Xem lịch ký hợp đồng',
        icon: Icons.event_note_outlined,
        variant: MlButtonVariant.secondary,
        expand: true,
        onPressed: widget.onOpenSigningRecords,
      ),
    ],
  );
}

/// Danh sách lịch ký hợp đồng và điều hướng đến xác nhận ký thực tế.
class SaleSigningRecordsScreen extends StatelessWidget {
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
    subtitle: 'Chọn hồ sơ để cập nhật ảnh chụp và xác nhận ký thực tế.',
    screenId: 'S03',
    endpointKey: 'sale.signing.records',
    queryParameters: const {'page': 1, 'pageSize': 100},
    onOpenRecord: (row) {
      final id = WorkspaceData.idFrom(row, 'recordId');
      if (id.isNotEmpty) onOpenRecord(id);
    },
  );
}

/// Chi tiết yêu cầu hợp đồng; hỗ trợ bổ sung hồ sơ khi NEEDS_INFO và lập lịch ký khi APPROVED.
class SaleContractRequestDetailScreen extends StatefulWidget {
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
        setState(() => _notice = 'Yêu cầu bổ sung đã được gửi lại duyệt.');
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

    return MlPageScaffold(
      title: 'Chi tiết yêu cầu hợp đồng',
      subtitle: 'Thông tin hồ sơ pháp lý và quyết định phê duyệt.',
      onRefresh: _load,
      children: [
        if (_loading)
          const MlLoadingState(label: 'Đang tải chi tiết yêu cầu…')
        else if (_data != null)
          WorkspaceRecordCard(data: request)
        else
          MlErrorState(
            message: _error ?? 'Không tải được yêu cầu hợp đồng.',
            onRetry: _load,
          ),
        if (status == 'NEEDS_INFO') ...[
          const SizedBox(height: MlSpacing.xl),
          const MlSectionHeader('Bổ sung hồ sơ theo phản hồi Admin'),
          MlCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MlTextField(controller: _fullName, label: 'Họ và tên *'),
                const SizedBox(height: MlSpacing.sm),
                MlTextField(
                  controller: _age,
                  label: 'Tuổi',
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: MlSpacing.sm),
                MlTextField(
                  controller: _nationalId,
                  label: 'CCCD',
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: MlSpacing.sm),
                MlTextField(controller: _address, label: 'Địa chỉ *'),
                const SizedBox(height: MlSpacing.sm),
                MlTextField(controller: _serviceName, label: 'Loại dịch vụ *'),
                const SizedBox(height: MlSpacing.lg),
                MlButton(
                  label: 'Gửi lại yêu cầu',
                  icon: Icons.send_outlined,
                  isBusy: _submitting,
                  expand: true,
                  onPressed: _resubmit,
                ),
              ],
            ),
          ),
        ] else if (status == 'APPROVED') ...[
          const SizedBox(height: MlSpacing.lg),
          MlButton(
            label: 'Lập lịch ký',
            icon: Icons.event_available_outlined,
            expand: true,
            onPressed: widget.onScheduleSigning,
          ),
        ],
        if (_notice != null) ...[
          const SizedBox(height: MlSpacing.md),
          MlBanner(message: _notice!, kind: MlStatusKind.success),
        ],
        if (_error != null && _data != null) ...[
          const SizedBox(height: MlSpacing.md),
          MlBanner(message: _error!, kind: MlStatusKind.error),
        ],
      ],
    );
  }
}

/// Tạo lịch ký hợp đồng cho yêu cầu đã được Admin duyệt.
class SaleSigningScheduleScreen extends StatelessWidget {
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
    subtitle: 'Chọn ngày dự kiến ký hợp đồng cùng khách hàng.',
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
          label: 'Ngày ký dự kiến',
          dateOnly: true,
          required: true,
        ),
      ],
      notice: 'Chỉ lập lịch ký cho hồ sơ đã duyệt với ngày từ hôm nay trở đi.',
    ),
  );
}
