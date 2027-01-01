import 'dart:async';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/shared/site_workflow_controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';

/// Điều hành tiến độ từng công trình theo QT-KT-01.
class SiteWorkflowScreen extends StatefulWidget {
  /// Tạo màn quy trình cho một công trình cụ thể.
  const SiteWorkflowScreen({
    required this.controller,
    required this.siteId,
    required this.viewerRole,
    this.siteAddress,
    this.readOnly = false,
    super.key,
  });

  final SiteWorkflowController controller;
  final String siteId;
  final String viewerRole;
  final String? siteAddress;
  final bool readOnly;

  @override
  State<SiteWorkflowScreen> createState() => _SiteWorkflowScreenState();
}

/// Tải trạng thái site và điều phối các thao tác có quyền ở backend.
class _SiteWorkflowScreenState extends State<SiteWorkflowScreen> {
  static const _stepNames = [
    'Tiếp nhận và phân công',
    'Hướng dẫn làm pit',
    'L1 kiểm tra pit',
    'L2 và lượt giữa',
    'L3 kiểm tra OH',
    'L4 chốt sản xuất',
    'Rà soát trước khi về hàng',
    'Lắp khung',
    'Lắp cơ khí',
    'Điện lần 1 và chạy UD',
    'Cơ khí hoàn thiện',
    'Ốp đá, gạch và lắp kính',
    'Điện hoàn thiện',
    'Kiểm định và bàn giao',
    'Chuyển bảo trì',
    'Thực hiện bảo trì',
  ];

  Map<String, Object?> _data = const {};
  String? _error;
  bool _loading = true;
  bool _saving = false;
  Set<String> _responsibilities = const {};
  Map<String, Object?> _paymentSummary = const {};
  List<Map<String, Object?>> _maintenanceTemplates = const [];
  bool _showAllSteps = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  /// Tải workflow, biểu mẫu, phát sinh và dấu vết đã lưu.
  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await widget.controller.read(
        'workflow.site',
        pathParameters: {'siteId': widget.siteId},
      );
      final data = WorkspaceData.asMap(response);
      var responsibilities = <String>{};
      if (!widget.readOnly && widget.viewerRole != 'CUSTOMER') {
        try {
          final own = await widget.controller.read(
            'workflow.my.responsibilities',
          );
          responsibilities = _list(WorkspaceData.asMap(own)['responsibilities'])
              .map(
                (row) =>
                    WorkspaceData.firstValue(row, const ['responsibility']),
              )
              .where((value) => value.isNotEmpty)
              .toSet();
        } catch (_) {
          responsibilities = <String>{};
        }
      }
      var paymentSummary = <String, Object?>{};
      final contractId = WorkspaceData.firstValue(
        WorkspaceData.asMap(data['workflow']),
        const ['contractId'],
      );
      final canReadPayments =
          widget.viewerRole == 'SALE' ||
          widget.viewerRole == 'ADMIN' ||
          responsibilities.contains('ACCOUNTING');
      if (contractId.isNotEmpty && canReadPayments) {
        try {
          paymentSummary = WorkspaceData.asMap(
            await widget.controller.read(
              'workflow.contract.payments',
              pathParameters: {'contractId': contractId},
            ),
          );
        } catch (_) {
          paymentSummary = <String, Object?>{};
        }
      }
      var maintenanceTemplates = <Map<String, Object?>>[];
      final canReadTemplates =
          responsibilities.contains('MAINTENANCE') ||
          responsibilities.contains('TECHNICAL_MANAGER');
      final elevatorType = WorkspaceData.firstValue(
        WorkspaceData.asMap(data['workflow']),
        const ['elevatorType'],
      );
      if (canReadTemplates && elevatorType.isNotEmpty) {
        try {
          maintenanceTemplates = _list(
            await widget.controller.read(
              'workflow.maintenance.templates.list',
              queryParameters: {'elevator_type': elevatorType},
            ),
          );
        } catch (_) {
          maintenanceTemplates = <Map<String, Object?>>[];
        }
      }
      if (mounted) {
        setState(() {
          _data = data;
          _responsibilities = responsibilities;
          _paymentSummary = paymentSummary;
          _maintenanceTemplates = maintenanceTemplates;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Gửi command qua allowlist của controller rồi cập nhật lại trạng thái.
  Future<String?> _command(
    String key, {
    Map<String, String> pathParameters = const {},
    Map<String, Object?>? queryParameters,
    Object? data,
    String? successMessage,
  }) async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final response = await widget.controller.submit(
        key,
        pathParameters: pathParameters,
        queryParameters: queryParameters,
        data: data,
      );
      await _load();
      if (successMessage != null && mounted) {
        final warnings = WorkspaceData.asMap(response)['warnings'];
        final warningText = warnings is List && warnings.isNotEmpty
            ? ' ${warnings.join(' ')}'
            : '';
        showMlToast(
          context,
          '$successMessage$warningText',
          kind: MlStatusKind.success,
        );
      }
      return null;
    } catch (error) {
      final message = error.toString();
      if (mounted) setState(() => _error = message);
      return message;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Tải bằng chứng và lưu biểu mẫu QT-KT-01; trả về lỗi nếu chưa thành công.
  Future<String?> _submitFormResult(
    String code,
    bool saleHandover,
    Map<String, Object?> priorPayload,
    _FormResult result,
  ) async {
    final forms = _list(_data['forms']);
    final versions = forms
        .where(
          (form) =>
              form['formCode'] == code &&
              _integer(form['sequenceNumber']) == result.sequenceNumber,
        )
        .map((form) => _integer(form['version']))
        .toList();
    final version =
        (versions.isEmpty ? 0 : versions.reduce((a, b) => a > b ? a : b)) + 1;
    final payload = Map<String, Object?>.from(result.payload);
    if (code == 'BM-01') {
      try {
        final existingRefs = priorPayload['technicalDrawingRefs'] is List
            ? (priorPayload['technicalDrawingRefs'] as List)
                  .whereType<String>()
                  .toList(growable: false)
            : const <String>[];
        final previousStructural =
            priorPayload['structuralDrawingRef'] ??
            (existingRefs.isNotEmpty ? existingRefs.first : null);
        final previousArchitectural =
            priorPayload['architecturalDrawingRef'] ??
            (existingRefs.length > 1 ? existingRefs[1] : null);
        if (result.structuralDrawing != null || previousStructural != null) {
          payload['structuralDrawingRef'] = result.structuralDrawing == null
              ? previousStructural
              : await _uploadWorkflowFile(result.structuralDrawing!, 'DRAWING');
        }
        if (result.architecturalDrawing != null ||
            previousArchitectural != null) {
          payload['architecturalDrawingRef'] =
              result.architecturalDrawing == null
              ? previousArchitectural
              : await _uploadWorkflowFile(
                  result.architecturalDrawing!,
                  'DRAWING',
                );
        }
        payload['technicalDrawingRefs'] = [
          if (payload['structuralDrawingRef'] is String &&
              (payload['structuralDrawingRef'] as String).isNotEmpty)
            payload['structuralDrawingRef'],
          if (payload['architecturalDrawingRef'] is String &&
              (payload['architecturalDrawingRef'] as String).isNotEmpty)
            payload['architecturalDrawingRef'],
        ];
        final oldSurveyRefs =
            priorPayload['renovationSurveyEvidenceRefs'] is List
            ? (priorPayload['renovationSurveyEvidenceRefs'] as List)
                  .whereType<String>()
                  .toList(growable: false)
            : const <String>[];
        final newSurveyRefs = <String>[
          ...oldSurveyRefs,
          for (final file in result.evidenceFiles)
            if (result.submit)
              await _uploadWorkflowFile(
                file,
                file.extension?.toLowerCase() == 'pdf' ? 'DOCUMENT' : 'PHOTO',
              ),
        ];
        if (payload['houseType'] == 'RENOVATION' && newSurveyRefs.isNotEmpty) {
          payload['renovationSurveyEvidenceRefs'] = newSurveyRefs
              .toSet()
              .toList();
        }
      } catch (error) {
        final message = error.toString();
        if (mounted) setState(() => _error = message);
        return message;
      }
    }
    if (saleHandover) {
      try {
        final handoverComplete = payload['customerHandoverComplete'] == true;
        final mergedChecks = <String, Object?>{
          ...WorkspaceData.asMap(priorPayload['checks']),
          'customerHandoverComplete': handoverComplete,
        };
        final handoverNotes = payload['handoverNotes'];
        payload
          ..clear()
          ..addAll(priorPayload)
          ..['checks'] = mergedChecks
          ..['customerHandoverComplete'] = handoverComplete;
        if (handoverNotes is String && handoverNotes.trim().isNotEmpty) {
          payload['handoverNotes'] = handoverNotes.trim();
        }
        payload['evidenceRefs'] = priorPayload['evidenceRefs'];
        final oldHandoverRefs = priorPayload['handoverEvidenceRefs'] is List
            ? (priorPayload['handoverEvidenceRefs'] as List).whereType<String>()
            : const <String>[];
        payload['handoverEvidenceRefs'] = <String>{
          ...oldHandoverRefs,
          for (final file in result.evidenceFiles)
            await _uploadWorkflowFile(
              file,
              file.extension?.toLowerCase() == 'pdf' ? 'DOCUMENT' : 'PHOTO',
            ),
        }.toList();
      } catch (error) {
        final message = error.toString();
        if (mounted) setState(() => _error = message);
        return message;
      }
    }
    if (!saleHandover &&
        code != 'BM-01' &&
        result.submit &&
        result.evidenceFiles.isNotEmpty) {
      try {
        final previousEvidence = priorPayload['evidenceRefs'] is List
            ? (priorPayload['evidenceRefs'] as List).whereType<String>()
            : const <String>[];
        payload['evidenceRefs'] = <String>{
          ...previousEvidence,
          for (final file in result.evidenceFiles)
            await _uploadWorkflowFile(
              file,
              file.extension?.toLowerCase() == 'pdf' ? 'DOCUMENT' : 'PHOTO',
            ),
        }.toList();
      } catch (error) {
        final message = error.toString();
        if (mounted) setState(() => _error = message);
        return message;
      }
    } else if (!saleHandover &&
        code != 'BM-01' &&
        priorPayload['evidenceRefs'] is List) {
      payload['evidenceRefs'] = priorPayload['evidenceRefs'];
    } else if (code == 'BM-01' && priorPayload['evidenceRefs'] is List) {
      payload['evidenceRefs'] = priorPayload['evidenceRefs'];
    }
    if (!saleHandover && code == 'BM-09') {
      // Giữ bằng chứng và ghi chú bàn giao của KD khi KT/TP cập nhật lại BM-09.
      if (payload['handoverEvidenceRefs'] == null &&
          priorPayload['handoverEvidenceRefs'] is List) {
        payload['handoverEvidenceRefs'] = priorPayload['handoverEvidenceRefs'];
      }
      if ((payload['handoverNotes'] == null ||
              (payload['handoverNotes'] is String &&
                  (payload['handoverNotes'] as String).trim().isEmpty)) &&
          priorPayload['handoverNotes'] is String) {
        payload['handoverNotes'] = priorPayload['handoverNotes'];
      }
    }
    return _command(
      'workflow.form.save',
      pathParameters: {'siteId': widget.siteId, 'formCode': code},
      data: {
        'sequenceNumber': result.sequenceNumber,
        'version': version,
        'payload': payload,
        'submit': result.submit,
      },
      successMessage: result.submit
          ? 'Đã gửi $code để TP Kỹ thuật duyệt.'
          : 'Đã lưu nháp $code.',
    );
  }

  /// Mở biểu mẫu của bước hiện hành và giữ nguyên dữ liệu khi gửi lỗi.
  Future<void> _editForm(String code, {int sequence = 1}) async {
    final saleHandover =
        code == 'BM-09' &&
        widget.viewerRole == 'SALE' &&
        _integer(_workflow['currentStep']) == 14;
    final priorForms =
        _list(_data['forms'])
            .where(
              (form) =>
                  form['formCode'] == code &&
                  _integer(form['sequenceNumber']) == sequence,
            )
            .toList()
          ..sort(
            (left, right) =>
                _integer(right['version']).compareTo(_integer(left['version'])),
          );
    final priorPayload = priorForms.isEmpty
        ? <String, Object?>{}
        : WorkspaceData.asMap(priorForms.first['payload']);
    if (code == 'BM-05' &&
        priorPayload['measurementSummary'] == null &&
        priorPayload['measurementsSummary'] != null) {
      priorPayload['measurementSummary'] = priorPayload['measurementsSummary'];
    }
    if (!saleHandover) {
      priorPayload['houseType'] ??= _workflow['houseType'];
      priorPayload['elevatorType'] ??= _workflow['elevatorType'];
    }
    await showDialog<_FormResult>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _WorkflowFormDialog(
        formCode: code,
        sequenceNumber: sequence,
        floorCount: _integer(_workflow['floorCount']),
        initialPayload: priorPayload,
        saleHandover: saleHandover,
        onSubmit: (result) =>
            _submitFormResult(code, saleHandover, priorPayload, result),
      ),
    );
  }

  /// Tải bản vẽ hoặc hồ sơ vào kho riêng rồi trả tham chiếu do server cấp.
  Future<String> _uploadWorkflowFile(PlatformFile file, String type) async {
    final uploaded = await widget.controller.submit(
      'workflow.evidence.upload',
      pathParameters: {'siteId': widget.siteId},
      idempotent: false,
      data: FormData.fromMap({
        'evidenceType': type,
        'file': MultipartFile.fromBytes(
          await file.readAsBytes(),
          filename: file.name,
        ),
      }),
    );
    final ref = WorkspaceData.firstValue(WorkspaceData.asMap(uploaded), const [
      'mediaRef',
    ]);
    if (ref.isEmpty) throw StateError('Máy chủ không lưu được ${file.name}.');
    return ref;
  }

  /// Tải ảnh chụp do ImagePicker trả về vào kho bằng chứng của site.
  Future<String> _uploadImageEvidence(XFile file, String type) async {
    final uploaded = await widget.controller.submit(
      'workflow.evidence.upload',
      pathParameters: {'siteId': widget.siteId},
      idempotent: false,
      data: FormData.fromMap({
        'evidenceType': type,
        'file': MultipartFile.fromBytes(
          await file.readAsBytes(),
          filename: 'site-evidence${_extension(file.name)}',
        ),
      }),
    );
    final ref = WorkspaceData.firstValue(WorkspaceData.asMap(uploaded), const [
      'mediaRef',
    ]);
    if (ref.isEmpty) throw StateError('Máy chủ không trả tham chiếu ảnh.');
    return ref;
  }

  /// Duyệt hoặc trả một biểu mẫu để sửa theo lý do.
  Future<void> _decideForm(String code, int sequence, bool approve) async {
    final reasonController = TextEditingController();
    final reason = approve
        ? ''
        : await showDialog<String>(
            context: context,
            builder: (dialogContext) => MlAlertDialog(
              title: 'Lý do yêu cầu cập nhật',
              content: TextField(
                controller: reasonController,
                minLines: 2,
                maxLines: 4,
              ),
              actions: [
                MlButton(
                  label: 'Hủy',
                  variant: MlButtonVariant.ghost,
                  size: MlButtonSize.compact,
                  onPressed: () => Navigator.pop(dialogContext),
                ),
                MlButton(
                  label: 'Gửi yêu cầu',
                  variant: MlButtonVariant.primary,
                  size: MlButtonSize.compact,
                  onPressed: () => Navigator.pop(
                    dialogContext,
                    reasonController.text.trim(),
                  ),
                ),
              ],
            ),
          );
    reasonController.dispose();
    if (!approve && (reason == null || reason.trim().isEmpty)) return;
    await _command(
      'workflow.form.decision',
      pathParameters: {'siteId': widget.siteId, 'formCode': code},
      queryParameters: {'sequence_number': sequence},
      data: {
        'decision': approve ? 'APPROVE' : 'REQUEST_CHANGES',
        'reason': reason,
      },
      successMessage: approve
          ? 'Đã duyệt $code.'
          : 'Đã yêu cầu cập nhật $code.',
    );
  }

  /// Ghi sự kiện hoàn thành bước, để backend tự kiểm tra toàn bộ điều kiện.
  Future<void> _completeStep() async {
    final step = _integer(_workflow['currentStep']);
    await _command(
      'workflow.step.complete',
      pathParameters: {'siteId': widget.siteId, 'stepNumber': '$step'},
      data: {'sequenceNumber': 1, 'fields': <String, Object?>{}},
      successMessage: 'Đã hoàn tất bước $step.',
    );
  }

  /// Gán hoặc thay Kỹ thuật viên và thu thập lý do bàn giao khi đổi người.
  Future<void> _assignTechnician() async {
    final response = await widget.controller.loadFeature(
      'workflow.technical.technicians',
    );
    if (response.error != null) {
      if (!mounted) return;
      setState(() => _error = response.error);
      return;
    }
    final technicians = _list(response.data);
    if (technicians.isEmpty) {
      setState(() => _error = 'Chưa có Kỹ thuật viên đang hoạt động.');
      return;
    }
    if (!mounted) return;
    final selected = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (_) => _AssignmentDialog(
        technicians: technicians,
        replacing: WorkspaceData.firstValue(_workflow, const [
          'technicianId',
        ]).isNotEmpty,
      ),
    );
    if (!mounted || selected == null) return;
    await _command(
      'workflow.assignment',
      pathParameters: {'siteId': widget.siteId},
      data: selected,
      successMessage: 'Đã cập nhật Kỹ thuật viên phụ trách.',
    );
  }

  /// Đối chiếu dự án cũ và mở luồng sau khi TP Kỹ thuật xác nhận dữ liệu.
  Future<void> _reconcile() async {
    final response = await widget.controller.loadFeature(
      'workflow.technical.technicians',
    );
    if (response.error != null) {
      if (!mounted) return;
      setState(() => _error = response.error);
      return;
    }
    if (!mounted) return;
    final result = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (_) => _ReconcileDialog(technicians: _list(response.data)),
    );
    if (!mounted || result == null) return;
    await _command(
      'workflow.reconcile',
      pathParameters: {'siteId': widget.siteId},
      data: result,
      successMessage: 'Đã đối chiếu hồ sơ cũ. Lịch sử gốc vẫn được lưu.',
    );
  }

  /// Lưu tin nhắn Zalo bằng chữ và ảnh chụp làm bằng chứng.
  Future<void> _recordNotice() async {
    final draft = await showDialog<_NoticeDraft>(
      context: context,
      builder: (_) => _NoticeDialog(
        stepNumber: _integer(_workflow['currentStep']),
        sequenceNumber:
            _integer(_workflow['currentStep']) == 4 &&
                _measurementSequences().isNotEmpty
            ? _measurementSequences().first
            : 1,
      ),
    );
    if (draft == null) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final bytes = await draft.image.readAsBytes();
      final uploaded = await widget.controller.submit(
        'workflow.evidence.upload',
        pathParameters: {'siteId': widget.siteId},
        idempotent: false,
        data: FormData.fromMap({
          'evidenceType': 'ZALO',
          'file': MultipartFile.fromBytes(
            bytes,
            filename: 'zalo${_extension(draft.image.path)}',
          ),
        }),
      );
      final evidenceRef = WorkspaceData.firstValue(
        WorkspaceData.asMap(uploaded),
        const ['mediaRef'],
      );
      if (evidenceRef.isEmpty) {
        throw StateError('Không nhận được mã bằng chứng Zalo.');
      }
      await widget.controller.submit(
        'workflow.notice',
        pathParameters: {'siteId': widget.siteId},
        data: {
          'stepNumber': draft.stepNumber,
          'sequenceNumber': draft.sequenceNumber,
          'recipientGroup': draft.recipientGroup,
          'message': draft.message,
          'sentAt': DateTime.now().toUtc().toIso8601String(),
          'evidenceRefs': [evidenceRef],
        },
      );
      await _load();
      if (mounted) {
        showMlToast(
          context,
          'Đã lưu tin Zalo và bằng chứng.',
          kind: MlStatusKind.success,
        );
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Lưu ngày hàng về theo đúng đợt khung, thang hoặc kính.
  Future<void> _recordDelivery() async {
    final draft = await showDialog<_DeliveryDraft>(
      context: context,
      builder: (_) => const _DeliveryDialog(),
    );
    if (draft == null) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final evidenceRef = await _uploadImageEvidence(draft.image, 'PHOTO');
      await widget.controller.submit(
        'workflow.delivery',
        pathParameters: {'siteId': widget.siteId},
        data: {
          'deliveryType': draft.type,
          'sequenceNumber': draft.sequence,
          'arrivedAt': draft.arrivedAt.toUtc().toIso8601String(),
          'evidenceRefs': [evidenceRef],
        },
      );
      await _load();
      if (mounted) {
        showMlToast(
          context,
          'Đã ghi đợt hàng và ảnh đến công trình.',
          kind: MlStatusKind.success,
        );
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Giao yêu cầu thanh toán hoặc đơn sản xuất cho người nội bộ phụ trách.
  Future<void> _createInternalTask(String taskType, int step) async {
    final installment = switch (step) {
      6 => 'PRODUCTION',
      9 => 'DELIVERY',
      14 => 'HANDOVER',
      _ => null,
    };
    final title = taskType == 'PRODUCTION_ORDER'
        ? 'Đơn đặt sản xuất'
        : switch (installment) {
            'PRODUCTION' => 'Đề nghị khách thanh toán đợt 40%',
            'DELIVERY' => 'Đề nghị khách chuẩn bị thanh toán đợt 50%',
            _ => 'Đề nghị khách thanh toán 10% sau kiểm định',
          };
    final instructions = await showDialog<String>(
      context: context,
      builder: (_) => _TaskInstructionDialog(title: title),
    );
    if (instructions == null) return;
    await _command(
      'workflow.task.create',
      pathParameters: {'siteId': widget.siteId},
      data: {
        'taskType': taskType,
        'stepNumber': step,
        if (taskType == 'PAYMENT_REQUEST') 'installment': installment,
        'instructions': instructions,
      },
      successMessage: 'Đã giao việc nội bộ: $title.',
    );
  }

  /// Lưu người gửi, thời gian và bằng chứng của lần gửi bên ngoài.
  Future<void> _markTaskSent(Map<String, Object?> task) async {
    final draft = await showDialog<_TaskSentDraft>(
      context: context,
      builder: (_) => const _TaskSentDialog(),
    );
    if (draft == null) return;
    try {
      final evidenceRef = await _uploadWorkflowFile(
        draft.evidence,
        draft.evidence.extension?.toLowerCase() == 'pdf' ? 'DOCUMENT' : 'ZALO',
      );
      await _command(
        'workflow.task.sent',
        pathParameters: {
          'siteId': widget.siteId,
          'taskId': WorkspaceData.idFrom(task, 'id'),
        },
        data: {
          'sentAt': DateTime.now().toUtc().toIso8601String(),
          'externalReference': draft.externalReference,
          'evidenceRefs': [evidenceRef],
        },
        successMessage: 'Đã ghi người gửi và bằng chứng gửi bên ngoài.',
      );
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    }
  }

  /// Tạo một dòng BM-10 với người xử lý, hạn và mô tả rõ ràng.
  Future<void> _createIssue() async {
    final draft = await showDialog<_IssueDraft>(
      context: context,
      builder: (_) =>
          _IssueDialog(stepNumber: _integer(_workflow['currentStep'])),
    );
    if (draft == null) return;
    await _command(
      'workflow.issue.create',
      pathParameters: {'siteId': widget.siteId},
      data: {
        'summary': draft.summary,
        'stepNumber': draft.stepNumber,
        'sequenceNumber': 1,
        'resolutionOwner': draft.owner,
        'dueDate': _dateOnly(draft.dueDate),
        'estimatedCost': draft.estimatedCost,
        'gapMillimeters': draft.gapMillimeters,
        'evidenceRefs': const <String>[],
      },
      successMessage: 'Đã ghi nhận phát sinh công trình.',
    );
  }

  /// Ghi nhận kết quả rà soát tuần của TP Kỹ thuật.
  Future<void> _reviewIssues() async {
    final notes = await showDialog<String>(
      context: context,
      builder: (_) => const _TaskInstructionDialog(
        title: 'Rà soát phát sinh hàng tuần',
        review: true,
      ),
    );
    if (notes == null) return;
    await _command(
      'workflow.issue.review',
      pathParameters: {'siteId': widget.siteId},
      data: {'notes': notes},
      successMessage: 'Đã lưu kết quả rà soát phát sinh.',
    );
  }

  /// Cập nhật trạng thái, người xử lý và ngày hẹn của dòng BM-10.
  Future<void> _updateIssue(Map<String, Object?> issue) async {
    final draft = await showDialog<_IssueUpdateDraft>(
      context: context,
      builder: (_) => _IssueUpdateDialog(issue: issue),
    );
    if (draft == null) return;
    await _command(
      'workflow.issue.update',
      pathParameters: {
        'siteId': widget.siteId,
        'issueId': WorkspaceData.idFrom(issue, 'id'),
      },
      data: {
        'status': draft.status,
        'resolutionOwner': draft.owner,
        'dueDate': _dateOnly(draft.dueDate),
        'actualCost': draft.actualCost,
        'reason': draft.reason,
      },
      successMessage: 'Đã cập nhật phát sinh.',
    );
  }

  /// Yêu cầu TP Kỹ thuật kết luận trách nhiệm khi khe hở từ 50 mm.
  Future<void> _decideGap(Map<String, Object?> issue) async {
    final notices = _list(_data['notices'])
        .where(
          (notice) =>
              _integer(notice['stepNumber']) >= 3 &&
              _integer(notice['stepNumber']) <= 5,
        )
        .toList(growable: false);
    final floors = _measurementSequences();
    final expectedTurns = <Map<String, int>>[
      {'stepNumber': 3, 'sequenceNumber': 1},
      for (final floor in floors) {'stepNumber': 4, 'sequenceNumber': floor},
      {'stepNumber': 5, 'sequenceNumber': 1},
    ];
    final decision = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (_) =>
          _GapDecisionDialog(notices: notices, expectedTurns: expectedTurns),
    );
    if (decision == null) return;
    await _command(
      'workflow.issue.gap-decision',
      pathParameters: {
        'siteId': widget.siteId,
        'issueId': WorkspaceData.idFrom(issue, 'id'),
      },
      data: decision,
      successMessage: 'Đã lưu kết luận trách nhiệm khe hở.',
    );
  }

  /// Ghi lịch khảo sát riêng và chờ TP Kỹ thuật duyệt với nhà ngoài bảng.
  Future<void> _planMeasurements() async {
    final plan = await showDialog<_MeasurementPlanDraft>(
      context: context,
      builder: (_) =>
          _MeasurementPlanDialog(floorCount: _integer(_workflow['floorCount'])),
    );
    if (plan == null) return;
    await _command(
      'workflow.measurement-plan',
      pathParameters: {'siteId': widget.siteId},
      data: {'floors': plan.floors, 'reason': plan.reason},
      successMessage: 'Đã duyệt lượt khảo sát riêng cho công trình.',
    );
  }

  /// Phòng Bảo trì xác nhận tiếp nhận để mở bước chuyển giao.
  Future<void> _acceptMaintenance() async {
    await _command(
      'workflow.maintenance.acceptance',
      pathParameters: {'siteId': widget.siteId},
      data: {
        'acceptedAt': DateTime.now().toUtc().toIso8601String(),
        'notes': 'Phòng Bảo trì đã tiếp nhận công trình.',
      },
      successMessage: 'Đã xác nhận tiếp nhận bảo trì.',
    );
  }

  /// Nhập giá trị hợp đồng một lần trước khi ghi các đợt thanh toán.
  Future<void> _setContractAmount() async {
    final amountController = TextEditingController();
    final amount = await showDialog<int>(
      context: context,
      builder: (dialogContext) => MlAlertDialog(
        title: 'Giá trị hợp đồng',
        content: TextField(
          controller: amountController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Tổng giá trị (VND)',
            helperText: 'Nhập số nguyên, từ 30.000.000 VND.',
          ),
        ),
        actions: [
          MlButton(
            label: 'Hủy',
            variant: MlButtonVariant.ghost,
            size: MlButtonSize.compact,
            onPressed: () => Navigator.pop(dialogContext),
          ),
          MlButton(
            label: 'Lưu',
            variant: MlButtonVariant.primary,
            size: MlButtonSize.compact,
            onPressed: () => Navigator.pop(
              dialogContext,
              int.tryParse(amountController.text.replaceAll(',', '').trim()),
            ),
          ),
        ],
      ),
    );
    amountController.dispose();
    if (amount == null || amount <= 0) return;
    await _command(
      'workflow.contract.amount',
      pathParameters: {'contractId': _contractId},
      data: {'totalAmount': amount},
      successMessage: 'Đã lưu giá trị hợp đồng.',
    );
  }

  /// Ghi khoản Sale thu được cùng chứng từ để Kế toán đối soát.
  Future<void> _recordPayment() async {
    final draft = await showDialog<_PaymentDraft>(
      context: context,
      builder: (_) => const _PaymentDialog(),
    );
    if (draft == null) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final bytes = await draft.image.readAsBytes();
      final uploaded = await widget.controller.submit(
        'workflow.evidence.upload',
        pathParameters: {'siteId': widget.siteId},
        idempotent: false,
        data: FormData.fromMap({
          'evidenceType': 'DOCUMENT',
          'file': MultipartFile.fromBytes(
            bytes,
            filename: 'payment${_extension(draft.image.path)}',
          ),
        }),
      );
      final mediaRef = WorkspaceData.firstValue(
        WorkspaceData.asMap(uploaded),
        const ['mediaRef'],
      );
      if (mediaRef.isEmpty) {
        throw StateError('Máy chủ không trả tham chiếu chứng từ.');
      }
      await widget.controller.submit(
        'workflow.contract.payment.record',
        pathParameters: {'contractId': _contractId},
        data: {
          'installment': draft.installment,
          'amount': draft.amount,
          'receivedAt': draft.receivedAt.toUtc().toIso8601String(),
          'paymentReference': draft.reference,
          'evidenceRefs': [mediaRef],
        },
      );
      await _load();
      if (mounted) {
        showMlToast(
          context,
          'Đã ghi khoản thu, chờ Kế toán xác nhận.',
          kind: MlStatusKind.success,
        );
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Xác nhận một khoản đã đối soát với sao kê và tiền vào tài khoản.
  Future<void> _confirmPayment(String receiptId) async {
    await _command(
      'workflow.contract.payment.confirm',
      pathParameters: {'contractId': _contractId, 'receiptId': receiptId},
      data: const {},
      successMessage: 'Đã xác nhận khoản tiền thực nhận.',
    );
  }

  /// Tạo BM-11 ở trạng thái nháp để TP Kỹ thuật phê duyệt.
  Future<void> _createMaintenanceTemplate() async {
    final draft = await showDialog<_MaintenanceTemplateDraft>(
      context: context,
      builder: (_) => _MaintenanceTemplateDialog(
        elevatorType: WorkspaceData.firstValue(_workflow, const [
          'elevatorType',
        ]),
      ),
    );
    if (draft == null) return;
    await _command(
      'workflow.maintenance.template.create',
      data: {'elevatorType': draft.elevatorType, 'items': draft.items},
      successMessage: 'Đã gửi mẫu bảo trì để duyệt.',
    );
  }

  /// Phê duyệt hoặc loại bỏ bản nháp BM-11 theo quyết định của TP Kỹ thuật.
  Future<void> _decideMaintenanceTemplate(
    Map<String, Object?> template,
    String decision,
  ) async {
    final reasonController = TextEditingController();
    final reason = decision == 'RETIRE'
        ? await showDialog<String>(
            context: context,
            builder: (dialogContext) => MlAlertDialog(
              title: 'Lý do từ chối mẫu bảo trì',
              content: TextField(
                controller: reasonController,
                minLines: 2,
                maxLines: 4,
              ),
              actions: [
                MlButton(
                  label: 'Hủy',
                  variant: MlButtonVariant.ghost,
                  size: MlButtonSize.compact,
                  onPressed: () => Navigator.pop(dialogContext),
                ),
                MlButton(
                  label: 'Xác nhận',
                  variant: MlButtonVariant.primary,
                  size: MlButtonSize.compact,
                  onPressed: () => Navigator.pop(
                    dialogContext,
                    reasonController.text.trim(),
                  ),
                ),
              ],
            ),
          )
        : null;
    reasonController.dispose();
    if (decision == 'RETIRE' && (reason == null || reason.isEmpty)) return;
    await _command(
      'workflow.maintenance.template.decision',
      pathParameters: {'templateId': WorkspaceData.idFrom(template, 'id')},
      data: {'decision': decision, 'reason': reason},
      successMessage: decision == 'APPROVE'
          ? 'Đã duyệt mẫu bảo trì.'
          : 'Đã từ chối mẫu bảo trì.',
    );
  }

  /// Hiển thị trạng thái BM-11 và quyết định phù hợp với chức trách.
  Widget _maintenanceTemplateCard() {
    final theme = context.ml;
    final colors = theme.colors;
    return MlCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Mẫu kiểm tra bảo trì',
                  style: theme.typography.headline.copyWith(
                    color: colors.label,
                  ),
                ),
              ),
              MlStatusBadge(
                label: '${_maintenanceTemplates.length} phiên bản',
                kind: _maintenanceTemplates.isEmpty
                    ? MlStatusKind.neutral
                    : MlStatusKind.info,
              ),
            ],
          ),
          const SizedBox(height: MlSpacing.sm),
          if (_maintenanceTemplates.isEmpty)
            Text(
              'Chưa có mẫu kiểm tra cho loại thang này.',
              style: theme.typography.footnote.copyWith(
                color: colors.secondaryLabel,
              ),
            )
          else
            MlInsetGroup(
              children: [
                for (final template in _maintenanceTemplates)
                  MlListRow(
                    title:
                        'Phiên bản ${WorkspaceData.firstValue(template, const ['version'])}',
                    subtitle: _templateItems(template['items']).join(' · '),
                    leading: Icon(
                      Icons.checklist_rtl_rounded,
                      color: colors.accent,
                      size: 20,
                    ),
                    showChevron: false,
                    trailing:
                        template['status'] == 'DRAFT' && _canManageTechnical
                        ? MlButton(
                            label: 'Duyệt mẫu',
                            variant: MlButtonVariant.tonal,
                            size: MlButtonSize.compact,
                            onPressed: _saving
                                ? null
                                : () => _decideMaintenanceTemplate(
                                    template,
                                    'APPROVE',
                                  ),
                          )
                        : MlStatusBadge(
                            label: WorkspaceData.humanizeValue(
                              template['status'],
                            ),
                            kind: mlStatusKindFrom(template['status']),
                          ),
                  ),
              ],
            ),
          if (_responsibilities.contains('MAINTENANCE')) ...[
            const SizedBox(height: MlSpacing.md),
            MlButton(
              label: 'Tạo mẫu bảo trì',
              icon: Icons.playlist_add_outlined,
              variant: MlButtonVariant.tonal,
              size: MlButtonSize.compact,
              expand: true,
              onPressed: _saving ? null : _createMaintenanceTemplate,
            ),
          ],
        ],
      ),
    );
  }

  List<String> _templateItems(Object? value) => value is List
      ? value.map((item) => item.toString()).toList(growable: false)
      : const [];

  /// Hiển thị số tiền hợp đồng, tiến độ xác nhận thanh toán và các đợt thu.
  Widget _paymentCard() {
    final theme = context.ml;
    final colors = theme.colors;
    final receipts = _list(_paymentSummary['receipts']);
    final totalAmount = _integer(_paymentSummary['totalAmount']);
    final recordedTotal = _integer(_paymentSummary['recordedTotal']);
    final confirmedTotal = _integer(_paymentSummary['confirmedTotal']);
    final canSetAmount = widget.viewerRole == 'SALE' && totalAmount == 0;
    final canRecord = widget.viewerRole == 'SALE';
    final canConfirm = _responsibilities.contains('ACCOUNTING');

    return MlCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Ghi nhận số liệu & chứng từ thanh toán',
                  style: theme.typography.headline.copyWith(
                    color: colors.label,
                  ),
                ),
              ),
              if (totalAmount > 0)
                MlStatusBadge(
                  label:
                      '${((confirmedTotal / totalAmount) * 100).clamp(0, 100).round()}% xác nhận',
                  kind: confirmedTotal >= totalAmount
                      ? MlStatusKind.success
                      : MlStatusKind.info,
                ),
            ],
          ),
          const SizedBox(height: MlSpacing.sm),
          if (totalAmount == 0)
            Text(
              'Chưa khai báo giá trị hợp đồng.',
              style: theme.typography.footnote.copyWith(
                color: colors.secondaryLabel,
              ),
            )
          else ...[
            MlStepProgressBar(
              progress: (confirmedTotal / totalAmount).clamp(0.0, 1.0),
              label: 'Kế toán xác nhận: ${_money(confirmedTotal)}',
              trailingLabel: _money(totalAmount),
            ),
            const SizedBox(height: 6),
            Text(
              'Sale đã ghi: ${_money(recordedTotal)} • Giá trị HĐ: ${_money(totalAmount)}',
              style: theme.typography.caption1.tabular.copyWith(
                color: colors.secondaryLabel,
              ),
            ),
          ],
          if (canSetAmount || canRecord) ...[
            const SizedBox(height: MlSpacing.md),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (canSetAmount)
                  MlButton(
                    label: 'Nhập giá trị hợp đồng',
                    icon: Icons.edit_outlined,
                    variant: MlButtonVariant.tonal,
                    size: MlButtonSize.compact,
                    onPressed: _saving ? null : _setContractAmount,
                  ),
                if (canRecord)
                  MlButton(
                    label: 'Ghi khoản khách đã thanh toán',
                    icon: Icons.add_card_outlined,
                    variant: MlButtonVariant.secondary,
                    size: MlButtonSize.compact,
                    onPressed: _saving ? null : _recordPayment,
                  ),
              ],
            ),
          ],
          const SizedBox(height: MlSpacing.md),
          if (receipts.isEmpty)
            Text(
              'Chưa có khoản thu được ghi nhận.',
              style: theme.typography.caption1.copyWith(
                color: colors.secondaryLabel,
              ),
            )
          else
            MlInsetGroup(
              children: [
                for (final receipt in receipts)
                  MlListRow(
                    title:
                        '${WorkspaceData.humanizeValue(receipt['installment'])} · ${_money(_integer(receipt['amount']))}',
                    subtitle: receipt['confirmedAt'] == null
                        ? 'Chờ Kế toán xác nhận • ${WorkspaceData.humanizeValue(receipt['receivedAt'])}'
                        : 'Đã xác nhận • ${WorkspaceData.humanizeValue(receipt['confirmedAt'])}',
                    leading: Icon(
                      receipt['confirmedAt'] == null
                          ? Icons.schedule_rounded
                          : Icons.verified_rounded,
                      color: receipt['confirmedAt'] == null
                          ? colors.warning
                          : colors.success,
                      size: 20,
                    ),
                    showChevron: false,
                    trailing: canConfirm && receipt['confirmedAt'] == null
                        ? MlButton(
                            label: 'Xác nhận',
                            variant: MlButtonVariant.tonal,
                            size: MlButtonSize.compact,
                            onPressed: _saving
                                ? null
                                : () => _confirmPayment(
                                    WorkspaceData.idFrom(receipt, 'receiptId'),
                                  ),
                          )
                        : null,
                  ),
              ],
            ),
        ],
      ),
    );
  }

  String get _contractId =>
      WorkspaceData.firstValue(_workflow, const ['contractId']);

  String _money(int amount) =>
      '${amount.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')} VND';

  /// Tên biểu mẫu tối thiểu cần ghi để qua điều kiện bước hiện hành.
  List<String> _formsForStep(int step) {
    final type = WorkspaceData.firstValue(_workflow, const ['elevatorType']);
    return switch (step) {
      1 || 2 => const ['BM-01'],
      3 => const ['BM-02'],
      4 => const ['BM-03'],
      5 => const ['BM-04'],
      6 => const ['BM-05'],
      7 => type == 'GLASS' ? const ['BM-06'] : const ['BM-07'],
      8 => const ['BM-06'],
      9 || 11 => const ['BM-07'],
      10 || 13 || 14 => const ['BM-09'],
      12 =>
        type == 'GLASS' ? const ['BM-06', 'BM-07', 'BM-08'] : const ['BM-07'],
      _ => const [],
    };
  }

  /// Trả các lượt khảo sát chuẩn hoặc kế hoạch riêng đã được duyệt.
  List<int> _measurementSequences() {
    final floors = _integer(_workflow['floorCount']);
    final standard = switch (floors) {
      3 || 4 => [2],
      5 => [3],
      6 || 7 => [3, 5],
      _ => const <int>[],
    };
    if (standard.isNotEmpty) return standard;
    final planned = _workflow['plannedMeasurementFloors'];
    return planned is List
        ? planned.whereType<num>().map((value) => value.toInt()).toList()
        : const [];
  }

  /// Tạo thẻ một bước và trạng thái kiểm tra do backend lưu.
  Widget _stepRow(Map<String, Object?> step) {
    final theme = context.ml;
    final colors = theme.colors;
    final number = _integer(step['stepNumber']);
    final status = WorkspaceData.firstValue(step, const ['status']);
    final current = number == _integer(_workflow['currentStep']);
    final complete = status == 'COMPLETED' || status == 'SKIPPED';
    final badgeBg = complete
        ? colors.success
        : current
        ? colors.accent
        : colors.fill;
    final badgeFg = complete
        ? colors.onAccent
        : current
        ? colors.onAccent
        : colors.secondaryLabel;
    return MlListRow(
      title: _stepNames[number - 1],
      subtitle: complete
          ? status == 'SKIPPED'
                ? 'Không áp dụng'
                : 'Đã hoàn tất'
          : current
          ? 'Đang thực hiện'
          : 'Chưa bắt đầu',
      leading: Container(
        width: 30,
        height: 30,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: badgeBg, shape: BoxShape.circle),
        child: complete
            ? Icon(Icons.check_rounded, size: 16, color: badgeFg)
            : Text(
                '$number',
                style: theme.typography.caption1Emphasized.tabular.copyWith(
                  color: badgeFg,
                ),
              ),
      ),
      showChevron: false,
      trailing: current
          ? const MlStatusBadge(label: 'Hiện tại', kind: MlStatusKind.info)
          : null,
    );
  }

  Widget _buildStepRibbon(List<Map<String, Object?>> steps, int currentStep) {
    final theme = context.ml;
    final colors = theme.colors;
    final statusByNumber = <int, String>{
      for (final step in steps)
        _integer(step['stepNumber']): WorkspaceData.firstValue(step, const [
          'status',
        ]),
    };
    return SizedBox(
      height: 54,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: 16,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final number = index + 1;
          final status = statusByNumber[number] ?? '';
          final complete = status == 'COMPLETED' || status == 'SKIPPED';
          final current = number == currentStep;
          final bg = current
              ? colors.accent
              : complete
              ? colors.successSoft
              : colors.surface;
          final fg = current
              ? colors.onAccent
              : complete
              ? colors.success
              : colors.secondaryLabel;
          return MlCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            backgroundColor: bg,
            elevated: current,
            radius: 14,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (complete && !current)
                  Icon(Icons.check_circle_rounded, size: 15, color: fg)
                else
                  Text(
                    'B$number',
                    style: theme.typography.caption1Emphasized.tabular.copyWith(
                      color: fg,
                    ),
                  ),
                const SizedBox(width: 6),
                Text(
                  _stepNames[index],
                  style: theme.typography.caption1Emphasized.copyWith(
                    color: fg,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final workflow = _workflow;
    final currentStep = _integer(workflow['currentStep']).clamp(1, 16).toInt();
    final steps = _list(_data['steps']);
    final completedSteps = steps
        .where(
          (row) => row['status'] == 'COMPLETED' || row['status'] == 'SKIPPED',
        )
        .length;
    final forms = _list(_data['forms']);
    final issues = _list(_data['issues']);
    final legacy = workflow['legacyReviewRequired'] == true;
    final formCodes = _formsForStep(currentStep);
    final siteTitle =
        widget.siteAddress ??
        WorkspaceData.firstValue(workflow, const ['siteAddress']);
    final elevatorType = WorkspaceData.firstValue(workflow, const [
      'elevatorType',
    ]);

    return MlPageScaffold(
      title: 'Quy trình thi công',
      subtitle: siteTitle.isEmpty
          ? 'Điều hành kỹ thuật 16 bước tiêu chuẩn Meta Lift.'
          : siteTitle,
      onRefresh: _load,
      actions: [
        MlIconChip(
          icon: Icons.refresh_rounded,
          tooltip: 'Làm mới',
          onPressed: _loading || _saving ? null : _load,
        ),
      ],
      children: [
        if (_loading && _data.isEmpty)
          const MlLoadingState(label: 'Đang tải quy trình 16 bước…')
        else if (_error != null && _data.isEmpty)
          MlErrorState(message: _error!, onRetry: _load)
        else ...[
          MlHeroCard(
            eyebrow: 'Bước $currentStep / 16',
            title: _stepNames[currentStep - 1],
            subtitle: [
              if (siteTitle.isNotEmpty) siteTitle,
              'Loại thang: ${elevatorType.isEmpty ? 'Chưa xác định' : WorkspaceData.humanizeValue(elevatorType)}',
              if (workflow['addressConfirmedAt'] != null)
                'Địa chỉ đã xác nhận L1: ${WorkspaceData.firstValue(workflow, const ['verifiedAddress'])}',
            ].join('\n'),
            trailing: MlStatusBadge(
              label: '$completedSteps / 16',
              kind: completedSteps == 16
                  ? MlStatusKind.success
                  : MlStatusKind.gold,
            ),
            bottom: MlStepProgressBar(
              progress: (completedSteps / 16).clamp(0.0, 1.0),
              color: colors.gold,
            ),
          ),
          const SizedBox(height: MlSpacing.md),
          _buildStepRibbon(steps, currentStep),
          if (legacy && !widget.readOnly && _canManageTechnical) ...[
            const SizedBox(height: MlSpacing.md),
            MlBanner(
              title: 'Công trình cũ đang chờ đối chiếu',
              message: 'Lịch sử cũ đã được chụp lưu. Cần TP Kỹ thuật xác nhận trước khi tiếp tục.',
              kind: MlStatusKind.error,
              actionLabel: 'Đối chiếu',
              onAction: _saving ? null : _reconcile,
            ),
          ],
          if (_error != null && !widget.readOnly) ...[
            const SizedBox(height: MlSpacing.md),
            MlBanner(message: _error!, kind: MlStatusKind.error),
          ],
          if (!legacy && !widget.readOnly) ...[
            const SizedBox(height: MlSpacing.lg),
            MlSectionHeader(
              'Thao tác bước $currentStep',
              trailingText: _stepNames[currentStep - 1],
            ),
            MlCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (currentStep == 1 && _canManageTechnical)
                        MlButton(
                          label: 'Phân công Kỹ thuật',
                          icon: Icons.person_add_alt_1_outlined,
                          variant: MlButtonVariant.tonal,
                          size: MlButtonSize.compact,
                          onPressed: _saving ? null : _assignTechnician,
                        ),
                      if (currentStep == 4 && _canEditForm('BM-03'))
                        for (final floor in _measurementSequences())
                          MlButton(
                            label: 'Đo tầng $floor',
                            icon: Icons.description_outlined,
                            variant: MlButtonVariant.secondary,
                            size: MlButtonSize.compact,
                            onPressed: _saving
                                ? null
                                : () => _editForm('BM-03', sequence: floor),
                          ),
                      for (final formCode in formCodes.where(_canEditForm))
                        if (currentStep != 4)
                          MlButton(
                            label: 'Ghi $formCode',
                            icon: Icons.description_outlined,
                            variant: MlButtonVariant.tonal,
                            size: MlButtonSize.compact,
                            onPressed: _saving
                                ? null
                                : () => _editForm(formCode),
                          ),
                      if (currentStep >= 2 &&
                          currentStep <= 5 &&
                          _canSendNotice)
                        MlButton(
                          label: 'Ghi tin Zalo',
                          icon: Icons.chat_outlined,
                          variant: MlButtonVariant.secondary,
                          size: MlButtonSize.compact,
                          onPressed: _saving ? null : _recordNotice,
                        ),
                      if (_canRecordDelivery &&
                          (currentStep == 7 ||
                              currentStep == 8 ||
                              currentStep == 9 ||
                              currentStep == 12))
                        MlButton(
                          label: 'Ghi hàng về',
                          icon: Icons.local_shipping_outlined,
                          variant: MlButtonVariant.secondary,
                          size: MlButtonSize.compact,
                          onPressed: _saving ? null : _recordDelivery,
                        ),
                      if (_canCreatePaymentTask && currentStep == 6)
                        MlButton(
                          label: 'Giao đề nghị thu 40%',
                          icon: Icons.request_quote_outlined,
                          variant: MlButtonVariant.secondary,
                          size: MlButtonSize.compact,
                          onPressed: _saving
                              ? null
                              : () => _createInternalTask('PAYMENT_REQUEST', 6),
                        ),
                      if (_canCreatePaymentTask &&
                          (currentStep == 7 ||
                              currentStep == 8 ||
                              currentStep == 9))
                        MlButton(
                          label: 'Giao đề nghị thu 50%',
                          icon: Icons.request_quote_outlined,
                          variant: MlButtonVariant.secondary,
                          size: MlButtonSize.compact,
                          onPressed: _saving
                              ? null
                              : () => _createInternalTask('PAYMENT_REQUEST', 9),
                        ),
                      if (_canCreatePaymentTask && currentStep == 14)
                        MlButton(
                          label: 'Giao đề nghị thu 10%',
                          icon: Icons.request_quote_outlined,
                          variant: MlButtonVariant.secondary,
                          size: MlButtonSize.compact,
                          onPressed: _saving
                              ? null
                              : () =>
                                    _createInternalTask('PAYMENT_REQUEST', 14),
                        ),
                      if (_canCreateProductionTask && currentStep == 6)
                        MlButton(
                          label: 'Giao gửi đơn sản xuất',
                          icon: Icons.precision_manufacturing_outlined,
                          variant: MlButtonVariant.secondary,
                          size: MlButtonSize.compact,
                          onPressed: _saving
                              ? null
                              : () =>
                                    _createInternalTask('PRODUCTION_ORDER', 6),
                        ),
                      if (_canWriteIssues)
                        MlButton(
                          label: 'Ghi phát sinh',
                          icon: Icons.report_gmailerrorred_outlined,
                          variant: MlButtonVariant.secondary,
                          size: MlButtonSize.compact,
                          onPressed: _saving ? null : _createIssue,
                        ),
                      if (_integer(workflow['floorCount']) > 0 &&
                          !const {
                            3,
                            4,
                            5,
                            6,
                            7,
                          }.contains(_integer(workflow['floorCount'])) &&
                          currentStep == 4 &&
                          _canManageTechnical)
                        MlButton(
                          label: 'Lập lượt khảo sát riêng',
                          icon: Icons.straighten_rounded,
                          variant: MlButtonVariant.secondary,
                          size: MlButtonSize.compact,
                          onPressed: _saving ? null : _planMeasurements,
                        ),
                      if (currentStep == 15 &&
                          _canMaintain &&
                          workflow['maintenanceAcceptedAt'] == null)
                        MlButton(
                          label: 'Bảo trì tiếp nhận',
                          icon: Icons.handshake_outlined,
                          variant: MlButtonVariant.tonal,
                          size: MlButtonSize.compact,
                          onPressed: _saving ? null : _acceptMaintenance,
                        ),
                    ],
                  ),
                  if (_canCompleteStep(currentStep)) ...[
                    const SizedBox(height: MlSpacing.md),
                    MlButton(
                      label: 'Hoàn tất bước $currentStep',
                      icon: Icons.arrow_forward_rounded,
                      isBusy: _saving,
                      expand: true,
                      onPressed: legacy ? null : _completeStep,
                    ),
                  ],
                ],
              ),
            ),
          ],
          if (!widget.readOnly && _paymentSummary.isNotEmpty) ...[
            const SizedBox(height: MlSpacing.lg),
            _paymentCard(),
          ],
          if (!widget.readOnly &&
              currentStep >= 15 &&
              (_canMaintain || _canManageTechnical)) ...[
            const SizedBox(height: MlSpacing.lg),
            _maintenanceTemplateCard(),
          ],
          const SizedBox(height: MlSpacing.xl),
          MlSectionHeader(
            'Lộ trình 16 bước',
            trailing: MlButton(
              label: _showAllSteps ? 'Thu gọn' : 'Xem đủ 16 bước',
              variant: MlButtonVariant.ghost,
              size: MlButtonSize.compact,
              onPressed: () => setState(() => _showAllSteps = !_showAllSteps),
            ),
          ),
          if (steps.isEmpty)
            const MlEmptyState(
              title: 'Chưa có danh sách bước chi tiết',
              message: 'Các bước kỹ thuật sẽ hiển thị theo tiến độ công trình.',
              icon: Icons.alt_route_rounded,
            )
          else
            MlInsetGroup(
              children: [
                for (final step
                    in _showAllSteps
                        ? steps
                        : steps.where((s) {
                            final n = _integer(s['stepNumber']);
                            return (n - currentStep).abs() <= 1;
                          }))
                  _stepRow(step),
              ],
            ),
          const SizedBox(height: MlSpacing.xl),
          MlSectionHeader('Biểu mẫu', trailingText: '${forms.length} biểu mẫu'),
          if (forms.isEmpty)
            const MlEmptyState(
              title: 'Chưa có biểu mẫu được lưu',
              message:
                  'Sử dụng các thao tác ở trên để lập và gửi phiếu công trình.',
              icon: Icons.assignment_outlined,
            )
          else
            MlInsetGroup(
              children: [
                for (final form in forms)
                  MlListRow(
                    title:
                        '${WorkspaceData.firstValue(form, const ['formCode'])} · lượt ${WorkspaceData.firstValue(form, const ['sequenceNumber'])} · v${WorkspaceData.firstValue(form, const ['version'])}',
                    subtitle: [
                      WorkspaceData.humanizeValue(form['status']),
                      if (WorkspaceData.firstValue(form, const [
                        'decisionReason',
                      ]).isNotEmpty)
                        WorkspaceData.firstValue(form, const [
                          'decisionReason',
                        ]),
                    ].join(' • '),
                    leading: Icon(
                      Icons.assignment_outlined,
                      color: colors.accent,
                      size: 20,
                    ),
                    showChevron: false,
                    trailing:
                        form['status'] == 'SUBMITTED' && _canManageTechnical
                        ? MlGlassMenuButton<String>(
                            useGlass: false,
                            tooltip: 'Duyệt biểu mẫu',
                            items: const [
                              MlMenuItem(
                                value: 'APPROVE',
                                label: 'Duyệt biểu mẫu',
                                icon: Icons.check_circle_outline_rounded,
                              ),
                              MlMenuItem(
                                value: 'REQUEST',
                                label: 'Yêu cầu sửa',
                                icon: Icons.edit_outlined,
                                destructive: true,
                              ),
                            ],
                            onSelected: (choice) => _decideForm(
                              WorkspaceData.firstValue(form, const [
                                'formCode',
                              ]),
                              _integer(form['sequenceNumber']),
                              choice == 'APPROVE',
                            ),
                          )
                        : MlStatusBadge(
                            label: WorkspaceData.humanizeValue(form['status']),
                            kind: mlStatusKindFrom(form['status']),
                          ),
                  ),
              ],
            ),
          if (!widget.readOnly) ...[
            const SizedBox(height: MlSpacing.xl),
            MlSectionHeader(
              'Phát sinh công trình',
              subtitle: _canManageTechnical
                  ? (_data['lastIssueReview'] == null
                        ? 'Chưa rà soát sổ phát sinh'
                        : 'Rà soát gần nhất: ${WorkspaceData.humanizeValue(WorkspaceData.asMap(_data['lastIssueReview'])['reviewedAt'])}')
                  : null,
              trailing: _canManageTechnical
                  ? MlButton(
                      label: 'Ghi rà soát tuần',
                      variant: MlButtonVariant.tonal,
                      size: MlButtonSize.compact,
                      onPressed: _saving ? null : _reviewIssues,
                    )
                  : null,
            ),
            if (issues.isEmpty)
              const MlEmptyState(
                title: 'Chưa ghi phát sinh',
                message: 'Các phát sinh tại công trình sẽ hiển thị tại đây.',
                icon: Icons.verified_outlined,
              )
            else
              for (final issue in issues) ...[
                MlCard(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: colors.warningSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.warning_amber_rounded,
                          color: colors.warning,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: MlSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              WorkspaceData.firstValue(issue, const [
                                'summary',
                              ]),
                              style: theme.typography.subheadEmphasized
                                  .copyWith(color: colors.label),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${WorkspaceData.firstValue(issue, const ['resolutionOwner'])} • hạn ${WorkspaceData.firstValue(issue, const ['dueDate'])}',
                              style: theme.typography.caption1.tabular.copyWith(
                                color: colors.secondaryLabel,
                              ),
                            ),
                            const SizedBox(height: 6),
                            MlStatusBadge(
                              label: WorkspaceData.humanizeValue(
                                issue['status'],
                              ),
                              kind: mlStatusKindFrom(issue['status']),
                            ),
                          ],
                        ),
                      ),
                      if (_canUpdateIssues)
                        MlIconChip(
                          icon: Icons.edit_outlined,
                          tooltip: 'Cập nhật phát sinh',
                          useGlass: false,
                          onPressed: _saving ? null : () => _updateIssue(issue),
                        ),
                      if (_canManageTechnical &&
                          _number(issue['gapMillimeters']) >= 50 &&
                          issue['gapResponsibility'] == null)
                        MlIconChip(
                          icon: Icons.gavel_outlined,
                          tooltip: 'TP Kỹ thuật kết luận khe hở',
                          useGlass: false,
                          onPressed: _saving ? null : () => _decideGap(issue),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: MlSpacing.sm),
              ],
          ],
          if (_list(_data['notices']).isNotEmpty) ...[
            const SizedBox(height: MlSpacing.xl),
            const MlSectionHeader('Thông báo đã ghi'),
            MlInsetGroup(
              children: [
                for (final notice in _list(_data['notices']))
                  MlListRow(
                    title: WorkspaceData.firstValue(notice, const ['message']),
                    subtitle:
                        '${WorkspaceData.humanizeValue(notice['sentAt'])} • ${WorkspaceData.firstValue(notice, const ['recipientGroup'])}',
                    leading: Icon(
                      Icons.chat_outlined,
                      color: colors.accent,
                      size: 20,
                    ),
                    showChevron: false,
                  ),
              ],
            ),
          ],
          if (!widget.readOnly) ...[
            const SizedBox(height: MlSpacing.xl),
            const MlSectionHeader('Giao việc nội bộ & bằng chứng gửi'),
            if (_list(_data['tasks']).isEmpty)
              const MlEmptyState(
                title: 'Chưa có giao việc nội bộ',
                message: 'Các yêu cầu thanh toán và đơn sản xuất sẽ hiển thị tại đây.',
                icon: Icons.assignment_ind_outlined,
              )
            else
              for (final task in _list(_data['tasks'])) ...[
                MlCard(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: colors.accentSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          task['taskType'] == 'PRODUCTION_ORDER'
                              ? Icons.precision_manufacturing_outlined
                              : Icons.request_quote_outlined,
                          color: colors.accent,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: MlSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _taskTitle(task),
                              style: theme.typography.subheadEmphasized
                                  .copyWith(color: colors.label),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Giao cho ${WorkspaceData.firstValue(task, const ['assignedName'])} • ${WorkspaceData.humanizeValue(task['status'])}'
                              '${task['sentAt'] == null ? '' : '\nĐã gửi bởi ${WorkspaceData.firstValue(task, const ['sentByName'])} • ${WorkspaceData.humanizeValue(task['sentAt'])}'}'
                              '${_list(task['evidenceRefs']).isEmpty ? '' : ' • ${_list(task['evidenceRefs']).length} bằng chứng'}',
                              style: theme.typography.caption1.copyWith(
                                color: colors.secondaryLabel,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (task['status'] == 'ASSIGNED' &&
                          task['assignedToViewer'] == true)
                        MlButton(
                          label: 'Ghi đã gửi',
                          variant: MlButtonVariant.tonal,
                          size: MlButtonSize.compact,
                          onPressed: _saving ? null : () => _markTaskSent(task),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: MlSpacing.sm),
              ],
            if (_list(_data['events']).isNotEmpty) ...[
              const SizedBox(height: MlSpacing.xl),
              const MlSectionHeader('Lịch sử quy trình'),
              MlTimeline(
                entries: [
                  for (final event in _list(_data['events']).take(20))
                    MlTimelineEntry(
                      title: WorkspaceData.humanizeValue(
                        WorkspaceData.firstValue(event, const ['eventType']),
                      ),
                      timestamp: WorkspaceData.humanizeValue(
                        WorkspaceData.firstValue(event, const ['occurredAt']),
                      ),
                      statusKind: MlStatusKind.info,
                    ),
                ],
              ),
            ],
          ],
        ],
      ],
    );
  }

  /// Trả dữ liệu workflow đã unwrap.
  Map<String, Object?> get _workflow => WorkspaceData.asMap(_data['workflow']);

  bool get _isAdmin => widget.viewerRole == 'ADMIN';

  bool get _canManageTechnical =>
      _responsibilities.contains('TECHNICAL_MANAGER');

  bool get _canMaintain =>
      _isAdmin || _responsibilities.contains('MAINTENANCE');

  bool get _canCreatePaymentTask =>
      !widget.readOnly &&
      (_isAdmin || _responsibilities.contains('ACCOUNTING'));

  bool get _canCreateProductionTask =>
      !widget.readOnly && (_isAdmin || _canManageTechnical);

  /// Đổi loại giao việc nội bộ thành nhãn theo đợt thanh toán.
  String _taskTitle(Map<String, Object?> task) {
    if (task['taskType'] == 'PRODUCTION_ORDER') return 'Đơn đặt sản xuất';
    return switch (task['installment']) {
      'PRODUCTION' => 'Đề nghị thanh toán 40%',
      'DELIVERY' => 'Đề nghị chuẩn bị thanh toán 50%',
      'HANDOVER' => 'Đề nghị thanh toán 10% sau kiểm định',
      _ => 'Đề nghị thanh toán',
    };
  }

  bool get _canSendNotice =>
      widget.viewerRole == 'SALE' ||
      widget.viewerRole == 'TECHNICIAN' ||
      _canManageTechnical;

  bool get _canRecordDelivery =>
      widget.viewerRole == 'TECHNICIAN' || _canManageTechnical;

  bool get _canWriteIssues =>
      widget.viewerRole == 'SALE' ||
      widget.viewerRole == 'TECHNICIAN' ||
      _responsibilities.contains('MAINTENANCE') ||
      _canManageTechnical;

  bool get _canUpdateIssues =>
      widget.viewerRole == 'TECHNICIAN' || _canManageTechnical;

  /// Ẩn thao tác không được backend cho phép với vai trò hiện hành.
  bool _canEditForm(String code) {
    if (widget.readOnly) return false;
    if (code == 'BM-11') return _canMaintain;
    if (code == 'BM-09' &&
        widget.viewerRole == 'SALE' &&
        _integer(_workflow['currentStep']) == 14) {
      return true;
    }
    if (code == 'BM-01' || code == 'BM-10') {
      return widget.viewerRole == 'SALE' ||
          widget.viewerRole == 'TECHNICIAN' ||
          _canManageTechnical;
    }
    return widget.viewerRole == 'TECHNICIAN' || _canManageTechnical;
  }

  /// Áp dụng người chịu trách nhiệm theo từng bước của QT-KT-01.
  bool _canCompleteStep(int step) {
    if (step == 15) return _responsibilities.contains('MATERIALS');
    if (step == 16) return false;
    if (_isAdmin || _canManageTechnical) return true;
    if (step == 1 || step == 14) return widget.viewerRole == 'SALE';
    return widget.viewerRole == 'TECHNICIAN';
  }

  /// Chuẩn hóa collection JSON thành map hàng.
  List<Map<String, Object?>> _list(Object? value) =>
      value is List ? value.map(WorkspaceData.asMap).toList() : const [];

  /// Đọc số nguyên từ payload động.
  int _integer(Object? value) =>
      value is num ? value.toInt() : int.tryParse('$value') ?? 0;

  /// Đọc số có thể null từ payload động.
  double _number(Object? value) =>
      value is num ? value.toDouble() : double.tryParse('$value') ?? 0;

  /// Định dạng ngày cho cột PostgreSQL DATE.
  String _dateOnly(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

  /// Lấy phần mở rộng file ảnh từ camera.
  String _extension(String path) => path.contains('.')
      ? path.substring(path.lastIndexOf('.')).toLowerCase()
      : '.jpg';
}

/// Giá trị form BM-11 vừa được nhân sự Bảo trì nhập.
class _MaintenanceTemplateDraft {
  const _MaintenanceTemplateDraft({
    required this.elevatorType,
    required this.items,
  });

  final String elevatorType;
  final List<String> items;
}

/// Nhập checklist bảo trì theo từng dòng với giới hạn mười mục.
class _MaintenanceTemplateDialog extends StatefulWidget {
  const _MaintenanceTemplateDialog({required this.elevatorType});

  final String elevatorType;

  @override
  State<_MaintenanceTemplateDialog> createState() =>
      _MaintenanceTemplateDialogState();
}

class _MaintenanceTemplateDialogState
    extends State<_MaintenanceTemplateDialog> {
  late String _elevatorType = widget.elevatorType == 'MASONRY'
      ? 'MASONRY'
      : 'GLASS';
  final _items = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _items.dispose();
    super.dispose();
  }

  void _submit() {
    final items = _items.text
        .split('\n')
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
    if (items.isEmpty || items.length > 10) {
      setState(
        () => _error = 'Nhập từ 1 đến 10 hạng mục, mỗi hạng mục một dòng.',
      );
      return;
    }
    if (items.map((item) => item.toLowerCase()).toSet().length !=
        items.length) {
      setState(() => _error = 'Các hạng mục không được trùng nhau.');
      return;
    }
    Navigator.pop(
      context,
      _MaintenanceTemplateDraft(elevatorType: _elevatorType, items: items),
    );
  }

  @override
  Widget build(BuildContext context) => MlAlertDialog(
    title: 'Tạo mẫu bảo trì',
    content: SizedBox(
      width: 480,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MlPickerField<String>(
            label: 'Loại thang',
            value: _elevatorType,
            options: const [
              MlPickerOption(value: 'GLASS', label: 'Thang kính'),
              MlPickerOption(value: 'MASONRY', label: 'Thang hố gạch'),
            ],
            onChanged: (value) =>
                setState(() => _elevatorType = value ?? 'GLASS'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _items,
            minLines: 4,
            maxLines: 10,
            decoration: const InputDecoration(
              labelText: 'Checklist bảo trì',
              helperText: 'Mỗi dòng là một mục, tối đa 10 mục.',
              border: OutlineInputBorder(),
            ),
          ),
          if (_error != null)
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
    ),
    actions: [
      MlButton(
        label: 'Hủy',
        variant: MlButtonVariant.ghost,
        size: MlButtonSize.compact,
        onPressed: () => Navigator.pop(context),
      ),
      MlButton(
        label: 'Gửi TP Kỹ thuật duyệt',
        variant: MlButtonVariant.primary,
        size: MlButtonSize.compact,
        onPressed: _submit,
      ),
    ],
  );
}

/// Dữ liệu một khoản Sale ghi nhận đã nhận từ khách hàng.
class _PaymentDraft {
  const _PaymentDraft({
    required this.installment,
    required this.amount,
    required this.receivedAt,
    required this.reference,
    required this.image,
  });

  final String installment;
  final int amount;
  final DateTime receivedAt;
  final String? reference;
  final XFile image;
}

/// Thu thập đợt thu, số tiền, ngày nhận và chứng từ cần Kế toán đối soát.
class _PaymentDialog extends StatefulWidget {
  const _PaymentDialog();

  @override
  State<_PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends State<_PaymentDialog> {
  final _amount = TextEditingController();
  final _reference = TextEditingController();
  String _installment = 'DEPOSIT';
  DateTime _receivedAt = DateTime.now();
  XFile? _image;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _reference.dispose();
    super.dispose();
  }

  Future<void> _chooseImage(ImageSource source) async {
    final image = await ImagePicker().pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 2200,
    );
    if (image != null && mounted) setState(() => _image = image);
  }

  Future<void> _chooseDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _receivedAt,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_receivedAt),
    );
    if (time != null && mounted) {
      setState(
        () => _receivedAt = DateTime(
          date.year,
          date.month,
          date.day,
          time.hour,
          time.minute,
        ),
      );
    }
  }

  void _submit() {
    final amount = int.tryParse(_amount.text.replaceAll(',', '').trim());
    if (amount == null || amount <= 0) {
      setState(() => _error = 'Nhập số tiền hợp lệ bằng VND.');
      return;
    }
    if (_image == null) {
      setState(() => _error = 'Chụp hoặc chọn ảnh chứng từ thanh toán.');
      return;
    }
    Navigator.pop(
      context,
      _PaymentDraft(
        installment: _installment,
        amount: amount,
        receivedAt: _receivedAt,
        reference: _reference.text.trim().isEmpty
            ? null
            : _reference.text.trim(),
        image: _image!,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => MlAlertDialog(
    title: 'Ghi nhận khoản thanh toán',
    content: SizedBox(
      width: 480,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MlPickerField<String>(
              label: 'Đợt thanh toán',
              value: _installment,
              options: const [
                MlPickerOption(value: 'DEPOSIT', label: 'Cọc 30 triệu'),
                MlPickerOption(value: 'PRODUCTION', label: 'Sau L4 · 40%'),
                MlPickerOption(
                  value: 'DELIVERY',
                  label: 'Trước khi hàng về · đủ 90%',
                ),
                MlPickerOption(
                  value: 'HANDOVER',
                  label: 'Sau kiểm định · đủ 100%',
                ),
              ],
              onChanged: (value) =>
                  setState(() => _installment = value ?? 'DEPOSIT'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _amount,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Số tiền thực nhận (VND)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _reference,
              decoration: const InputDecoration(
                labelText: 'Mã giao dịch / ghi chú',
              ),
            ),
            const SizedBox(height: 6),
            MlButton(
              label: 'Thời điểm nhận: ${_receivedAt.toLocal()}',
              icon: Icons.schedule_outlined,
              variant: MlButtonVariant.secondary,
              size: MlButtonSize.compact,
              onPressed: _chooseDateTime,
            ),
            Wrap(
              spacing: 8,
              children: [
                MlButton(
                  label: 'Chụp chứng từ',
                  icon: Icons.photo_camera_outlined,
                  variant: MlButtonVariant.secondary,
                  size: MlButtonSize.compact,
                  onPressed: () => _chooseImage(ImageSource.camera),
                ),
                MlButton(
                  label: 'Chọn ảnh',
                  icon: Icons.photo_library_outlined,
                  variant: MlButtonVariant.secondary,
                  size: MlButtonSize.compact,
                  onPressed: () => _chooseImage(ImageSource.gallery),
                ),
              ],
            ),
            if (_image != null) Text('Đã chọn ${_image!.name}'),
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
    ),
    actions: [
      MlButton(
        label: 'Hủy',
        variant: MlButtonVariant.ghost,
        size: MlButtonSize.compact,
        onPressed: () => Navigator.pop(context),
      ),
      MlButton(
        label: 'Ghi khoản thu',
        variant: MlButtonVariant.primary,
        size: MlButtonSize.compact,
        onPressed: _submit,
      ),
    ],
  );
}

/// Thu thập trường BM và các tiêu chí được backend kiểm tra theo bước.
class _WorkflowFormDialog extends StatefulWidget {
  const _WorkflowFormDialog({
    required this.formCode,
    required this.sequenceNumber,
    required this.floorCount,
    this.saleHandover = false,
    this.initialPayload = const {},
    this.onSubmit,
  });

  final String formCode;
  final int sequenceNumber;
  final int floorCount;
  final bool saleHandover;
  final Map<String, Object?> initialPayload;
  final Future<String?> Function(_FormResult result)? onSubmit;

  @override
  State<_WorkflowFormDialog> createState() => _WorkflowFormDialogState();
}

/// Tạo payload có cấu trúc để lưu phiên bản BM-01 đến BM-09.
class _WorkflowFormDialogState extends State<_WorkflowFormDialog> {
  late final Map<String, TextEditingController> _fields = {
    for (final field
        in (_textFields[widget.formCode] ?? const <String, String>{}).entries)
      field.key: TextEditingController(),
  };
  final _sequence = TextEditingController();
  final _flags = <String, bool>{};
  String? _houseType;
  String? _elevatorType;
  String? _masonrySurfaceType;
  String? _error;
  bool _submitting = false;
  bool _submit = true;
  PlatformFile? _structuralDrawing;
  PlatformFile? _architecturalDrawing;
  final _evidenceFiles = <PlatformFile>[];
  final _l4Rows = <String, Map<String, TextEditingController>>{};
  final _surveyRows = <int, Map<String, TextEditingController>>{};

  static const _textFields = <String, Map<String, String>>{
    'BM-01': {
      'ownerName': 'Họ tên chủ nhà',
      'ownerPhone': 'Số điện thoại',
      'xDPhone': 'Số điện thoại thợ xây dựng',
      'technicianPhone': 'Số điện thoại Kỹ thuật phụ trách',
      'siteAddress': 'Địa chỉ công trình',
      'floorCount': 'Số tầng',
      'googleMapsUrl': 'Định vị công trình (Google Maps)',
      'elevatorSpecs': 'Thông số thang',
      'constructionStartDate': 'Ngày khởi công',
      'renovationSurveyMeasuredAt':
          'Thời điểm đo hiện trạng (vd: 2026-12-31T09:00+07:00)',
      'renovationSurveyNotes': 'Số đo và ghi chú hiện trạng nhà cải tạo',
    },
    'BM-02': {
      'concreteCompletedAt':
          'Thời điểm đổ bê tông xong (vd: 2026-12-31T09:00+07:00)',
      'verifiedAddress': 'Địa chỉ thực tế đã xác nhận',
      'pitLengthMm': 'Chiều dài pit (mm)',
      'pitWidthMm': 'Chiều rộng pit (mm)',
      'pitDepthMm': 'Chiều sâu pit (mm)',
      'diagonal1Mm': 'Đường chéo 1 (mm)',
      'diagonal2Mm': 'Đường chéo 2 (mm)',
      'squaredPitLengthMm': 'Chiều dài sau khi lấy vuông (mm)',
      'squaredPitWidthMm': 'Chiều rộng sau khi lấy vuông (mm)',
    },
    'BM-03': {'floor': 'Tầng đang khảo sát'},
    'BM-04': {'ohHeightMm': 'Chiều cao OH (mm)'},
    'BM-05': {
      'measurementSummary':
          'Kích thước chốt, phòng máy, cửa thô và vị trí vướng',
    },
    'BM-09': {'handoverNotes': 'Ghi chú bàn giao cho chủ nhà'},
  };
  static const _measurementKeys = ['A', 'B', 'C', 'D', 'H'];
  static const _flagNames = <String, Map<String, String>>{
    'BM-01': {
      'pitGuidanceSentAt': 'Đã gửi hướng dẫn pit',
      'customerAcknowledgedAt': 'Chủ nhà / thợ xây xác nhận đã hiểu',
    },
    'BM-02': {
      'siteAddressConfirmed': 'Đã xác nhận địa chỉ thực tế',
      'pitIrregular': 'Hố méo, cần lấy vuông lại',
    },
  };
  static const _checklistLabels = <String, Map<String, String>>{
    'BM-01': {
      'saleVisitedBeforePlan':
          'Sale đã khảo sát trước khi thống nhất phương án',
      'technicianVisitedBeforePlan':
          'Kỹ thuật đã khảo sát trước khi thống nhất phương án',
    },
    'BM-02': {
      'concreteAtLeast72Hours': 'Bê tông đã đổ xong ít nhất 3 ngày',
      'pitDimensionsMeasured': 'Đã đo A, B, C, D, H và kích thước pit',
      'diagonalsMeasured': 'Đã đo đủ hai đường chéo',
      'pitSquaredIfNeeded': 'Đã lấy vuông lại hố méo',
      'matchesDrawing': 'Kích thước thực tế phù hợp bản vẽ',
      'shaftMeasured': 'Đã đo dọc hố',
      'customerWarned': 'Đã khuyến cáo khách về khe hở/điểm không đạt',
      'evidenceShared': 'Đã gửi số đo và ảnh lên nhóm công ty',
    },
    'BM-03': {
      'siteOverviewPhoto': 'Đã chụp toàn cảnh nhà và công trình',
      'shaftMeasurements': 'Đã đo A, B, C, D, H các tầng đã xây',
      'verticalAlignment': 'Đã kiểm tra laser độ thẳng đứng',
      'beamsChecked': 'Đã kiểm tra dầm phụ',
      'lintelsChecked': 'Đã kiểm tra lanh tô',
      'roughDoorsChecked': 'Đã kiểm tra cửa thô',
      'customerWarned': 'Đã khuyến cáo khách về khe hở',
      'issuesRecorded': 'Đã ghi các vấn đề phát sinh',
      'evidenceShared': 'Đã gửi số đo và ảnh lên nhóm công ty',
    },
    'BM-04': {
      'ohAgreed': 'Đã chốt điểm gác máy (OH) với chủ nhà & thợ xây',
      'machineRoom3dShared': 'Đã gửi ảnh 3D phòng máy',
      'overhead3dShared': 'Đã gửi ảnh 3D gác máy',
      'roofChecked': 'Quy cách tum đạt bản vẽ',
      'ventChecked': 'Ô thoáng đúng bản vẽ',
      'liftingHookChecked': 'Móc treo đúng bản vẽ',
      'threePhaseRouteAgreed': 'Đã thống nhất đường kéo dây 3P',
      'shaftMeasured': 'Đã đo dọc hố A, B, C, D, H',
      'customerWarned': 'Đã khuyến cáo khách về khe hở',
      'evidenceShared': 'Đã gửi số đo và ảnh lên nhóm công ty',
    },
    'BM-05': {
      'pitCleanPhoto': 'Pit sạch, có ảnh hoặc video',
      'shaftClear': 'Hố không vướng giàn giáo',
      'roofAccess': 'Có lối lên tum',
      'productionDimensionsReviewed': 'TP Kỹ thuật đã chốt kích thước thang',
    },
    'BM-06': {
      'pitClean': 'Pit sạch',
      'waterproofingDone': 'Đã chống thấm',
      'stairsStoneNotStarted': 'Đá và má thang bộ chưa làm',
      'siteReady': 'Điều kiện và tiến độ phù hợp',
      'risksWarned': 'Đã khuyến cáo nguy cơ trước khi khung về',
      'frameInstalledWrapped': 'Khung đã lắp, bọc và có ảnh báo cáo',
      'gapChecked': 'Đã kiểm tra khe hở với thang bộ',
      'stairsStoneDone': 'Đã ốp đá thang bộ',
      'ceilingStyleDone': 'Thạch cao đúng kiểu đã thống nhất',
      'sideWallPlastered': 'Đã trát má',
      'sideWallPainted': 'Đã sơn má',
      'frontStoneWarned': 'Đã nhắc chưa làm đá mặt tiền',
      'threePhaseReady': 'Đã có điện 3P',
      'remainingRisksWarned': 'Đã khuyến cáo các rủi ro còn lại',
    },
    'BM-07': {
      'threePhaseReady': 'Đã kéo dây 3P và có điện',
      'storageAreaReady': 'Có mặt bằng để hàng',
      'pitReady': 'Pit sạch, đã chống thấm',
      'liftingStructureReady': 'Móc treo và dầm gác bệ máy đạt',
      'roughWorkReady': 'Cửa thô hoặc phần hoàn thiện thang kính đạt',
      'machineRoomDoorReady': 'Có cửa phòng máy',
      'houseDoorReady': 'Có cửa nhà để bảo vệ hàng',
      'landingStainlessChecked': 'Inox cửa tầng không xước, có ảnh',
      'reportPhotosComplete': 'Đủ ảnh báo cáo',
      'mechanicalInstalledToUdPoint': 'Cơ khí đã lắp đến điểm có thể chạy UD',
      'sillProtected': 'Sill được bảo vệ nếu ốp gạch',
      'masonryFinished': 'Hố gạch đã ốp đá/gạch cửa và cửa phòng máy',
      'callButtonHoleDrilled': 'Đã khoan lỗ mặt gọi tầng',
      'glassFrameWrapped': 'Bạt bọc khung còn nguyên',
      'glassPreparationFinished': 'Đã hoàn thiện các mục sau lắp khung',
      'frontStoneFinished': 'Đá mặt tiền hoàn thành đúng thời điểm',
    },
    'BM-08': {
      'mechanicalComplete': 'Đã xong cơ khí',
      'frameAndFrontStoneReady': 'Mục sau lắp khung đạt, đã ốp đá mặt tiền',
      'stainlessUndamaged': 'Inox thang không xước, không móp méo',
      'cornerTrimCorrect': 'Nẹp góc đẹp, liền và đúng loại',
      'coverTrimJoined': 'Nẹp sập ghép bén',
      'coverTrimUndamaged': 'Nẹp sập không móp, vênh hoặc vặn',
      'glassProjectionChecked': 'Độ nhô giữa kính và khung bao đạt',
      'floorSealDone': 'Keo sàn đạt',
      'frontAndDoorSealDone': 'Keo mặt tiền và chân cửa đạt',
      'wallGapTrimDone': 'Nẹp khe hở cạnh tường đạt',
      'ceilingTrimDone': 'Keo trần và nẹp trần đạt',
      'cabinGlassClean': 'Đã vệ sinh vách kính cabin',
      'saleAppearanceReviewed': 'Sale đã kiểm tra hình thức',
    },
    'BM-09': {
      'manualRunPassed': 'Điện lần 1: thang đã chạy UD',
      'automaticRunPassed': 'Điện hoàn thiện: thang tự động qua mọi tầng',
      'doorsRunNormally': 'Cửa tầng và cabin đóng mở bình thường',
      'safetyDevicesConnected': 'Thiết bị an toàn lắp và đấu nối đủ',
      'inspectionScheduled': 'Đã báo đơn vị kiểm định, Sale và chủ nhà',
      'inspectionPassed': 'Kiểm định đạt, KT đã báo xong',
      'customerHandoverComplete': 'Sale đã bàn giao cho chủ nhà',
      'paymentRequested': 'Kế toán đã báo thu tiền',
      'paymentComplete': 'Sale đã xác nhận thu đủ tiền',
    },
  };

  @override
  void initState() {
    super.initState();
    _sequence.text = '${widget.sequenceNumber}';
    for (final flag in _flagNames[widget.formCode]?.keys ?? const <String>[]) {
      _flags[flag] = false;
    }
    for (final flag
        in _checklistLabels[widget.formCode]?.keys ?? const <String>[]) {
      _flags['check:$flag'] = false;
    }
    for (final entry in widget.initialPayload.entries) {
      final field = _fields[entry.key];
      if (field != null && entry.value != null) {
        field.text = '${entry.value}';
      }
    }
    if (widget.formCode == 'BM-05' &&
        _fields['measurementSummary']!.text.isEmpty) {
      _fields['measurementSummary']!.text =
          '${widget.initialPayload['measurementsSummary'] ?? ''}';
    }
    final initialChecks = WorkspaceData.asMap(widget.initialPayload['checks']);
    for (final key in _flagNames[widget.formCode]?.keys ?? const <String>[]) {
      final value = widget.initialPayload[key];
      _flags[key] = value == true || (value is String && value.isNotEmpty);
    }
    for (final key
        in _checklistLabels[widget.formCode]?.keys ?? const <String>[]) {
      _flags['check:$key'] = initialChecks[key] == true;
    }
    if (widget.initialPayload['houseType'] == 'NEW' ||
        widget.initialPayload['houseType'] == 'RENOVATION') {
      _houseType = '${widget.initialPayload['houseType']}';
    }
    if (widget.initialPayload['elevatorType'] == 'GLASS' ||
        widget.initialPayload['elevatorType'] == 'MASONRY') {
      _elevatorType = '${widget.initialPayload['elevatorType']}';
    }
    if (widget.formCode == 'BM-02') {
      for (final key in _measurementKeys) {
        _fields['measure$key'] = TextEditingController();
      }
    }
    final initialMeasurements = widget.initialPayload['measurements'];
    if (widget.formCode == 'BM-02' &&
        initialMeasurements is List &&
        initialMeasurements.isNotEmpty) {
      final row = WorkspaceData.asMap(initialMeasurements.first);
      for (final key in _measurementKeys) {
        if (row[key] != null) _fields['measure$key']!.text = '${row[key]}';
      }
    }
    if (widget.formCode == 'BM-03' || widget.formCode == 'BM-04') {
      final builtFloor = widget.formCode == 'BM-03'
          ? widget.sequenceNumber
          : widget.floorCount;
      for (var floor = 1; floor <= builtFloor; floor++) {
        _surveyRows[floor] = {
          for (final key in _measurementKeys) key: TextEditingController(),
        };
      }
      final initialRows = widget.initialPayload['measurementsByFloor'];
      if (initialRows is List) {
        for (final rawRow in initialRows) {
          final row = WorkspaceData.asMap(rawRow);
          final floor = row['floor'];
          if (floor is! num) continue;
          final target = _surveyRows[floor.toInt()];
          if (target == null) continue;
          for (final key in _measurementKeys) {
            if (row[key] != null) target[key]!.text = '${row[key]}';
          }
        }
      }
    }
    if (widget.initialPayload['masonrySurfaceType'] == 'TILE' ||
        widget.initialPayload['masonrySurfaceType'] == 'STONE') {
      _masonrySurfaceType = '${widget.initialPayload['masonrySurfaceType']}';
    }
    if (widget.formCode == 'BM-05') {
      for (final level in _measurementLevels()) {
        _l4Rows[level] = {
          for (final key in _measurementKeys) key: TextEditingController(),
        };
      }
      final rows = widget.initialPayload['measurementsByFloor'];
      if (rows is List) {
        for (final rawRow in rows) {
          final row = WorkspaceData.asMap(rawRow);
          final level = '${row['level'] ?? ''}';
          final target = _l4Rows[level];
          if (target == null) continue;
          for (final key in _measurementKeys) {
            if (row[key] != null) target[key]!.text = '${row[key]}';
          }
        }
      }
    }
  }

  @override
  void dispose() {
    for (final controller in _fields.values) {
      controller.dispose();
    }
    for (final row in _l4Rows.values) {
      for (final controller in row.values) {
        controller.dispose();
      }
    }
    for (final row in _surveyRows.values) {
      for (final controller in row.values) {
        controller.dispose();
      }
    }
    _sequence.dispose();
    super.dispose();
  }

  /// Đóng dialog và trả payload chỉ sau validation cục bộ cơ bản.
  Future<void> _save() async {
    final sequence = int.tryParse(_sequence.text.trim());
    if (sequence == null || sequence < 1 || sequence > 100) {
      setState(() => _error = 'Số lượt phải nằm trong khoảng 1 đến 100.');
      return;
    }
    final payload = <String, Object?>{
      for (final entry in _fields.entries)
        if (!entry.key.startsWith('measure') &&
            entry.value.text.trim().isNotEmpty)
          entry.key: entry.value.text.trim(),
      for (final entry in _flags.entries)
        if (!entry.key.startsWith('check:')) entry.key: entry.value,
    };
    final checks = <String, bool>{
      for (final entry in _flags.entries)
        if (entry.key.startsWith('check:'))
          entry.key.substring('check:'.length): entry.value,
    };
    if (widget.saleHandover) {
      payload['checks'] = {
        ...WorkspaceData.asMap(widget.initialPayload['checks']),
        'customerHandoverComplete': checks['customerHandoverComplete'],
      };
      payload['customerHandoverComplete'] = checks['customerHandoverComplete'];
    } else if (checks.isNotEmpty) {
      payload['checks'] = checks;
    }
    if (widget.formCode == 'BM-01') {
      if (_houseType != null) payload['houseType'] = _houseType;
      if (_elevatorType != null) payload['elevatorType'] = _elevatorType;
      payload['floorCount'] = int.tryParse(
        _fields['floorCount']?.text.trim() ?? '',
      );
      if (_flags['pitGuidanceSentAt'] == true) {
        payload['pitGuidanceSentAt'] = DateTime.now().toUtc().toIso8601String();
      }
      if (_flags['customerAcknowledgedAt'] == true) {
        payload['customerAcknowledgedAt'] = DateTime.now()
            .toUtc()
            .toIso8601String();
      }
    }
    final savedEvidence = widget.initialPayload['evidenceRefs'];
    if (_submit &&
        (widget.formCode != 'BM-01' || widget.saleHandover) &&
        _evidenceFiles.isEmpty &&
        (savedEvidence is! List || savedEvidence.isEmpty)) {
      setState(
        () => _error = 'Đính kèm ảnh hoặc PDF bằng chứng trước khi gửi.',
      );
      return;
    }
    if (_submit && widget.saleHandover && _evidenceFiles.isEmpty) {
      setState(
        () => _error = 'Đính kèm ảnh/PDF ghi nhận việc bàn giao cho chủ nhà.',
      );
      return;
    }
    if (widget.formCode == 'BM-02') {
      final measurements = <String, int>{};
      for (final key in _measurementKeys) {
        final value = int.tryParse(_fields['measure$key']?.text.trim() ?? '');
        if (value != null && value > 0) measurements[key] = value;
      }
      if (measurements.isEmpty) {
        setState(
          () => _error = 'Nhập ít nhất một số đo thực tế trước khi gửi.',
        );
        return;
      }
      payload['measurements'] = [measurements];
    }
    if (widget.formCode == 'BM-03' || widget.formCode == 'BM-04') {
      final rows = <Map<String, Object?>>[];
      for (final entry in _surveyRows.entries) {
        final row = <String, Object?>{'floor': entry.key};
        for (final key in _measurementKeys) {
          final value = int.tryParse(entry.value[key]!.text.trim());
          if (value != null && value > 0) row[key] = value;
        }
        rows.add(row);
      }
      if (_submit &&
          rows.any(
            (row) => !_measurementKeys.every((key) => row[key] is int),
          )) {
        setState(() => _error = 'Nhập đủ A/B/C/D/H cho từng tầng đã xây.');
        return;
      }
      if (widget.formCode == 'BM-03') payload['floor'] = sequence;
      payload['measurementsByFloor'] = rows;
    }
    if (widget.formCode == 'BM-02') {
      payload['siteAddressConfirmed'] = _flags['siteAddressConfirmed'] == true;
      if (_submit &&
          (_fields['concreteCompletedAt']?.text.trim() ?? '').isEmpty) {
        setState(() => _error = 'Nhập đúng thời điểm pit đổ bê tông xong.');
        return;
      }
      const pitDimensions = [
        'pitLengthMm',
        'pitWidthMm',
        'pitDepthMm',
        'diagonal1Mm',
        'diagonal2Mm',
      ];
      final requiredDimensions = _submit
          ? [
              ...pitDimensions,
              if (_flags['pitIrregular'] == true) ...[
                'squaredPitLengthMm',
                'squaredPitWidthMm',
              ],
            ]
          : const <String>[];
      final parsedDimensions = <String, int>{};
      for (final key in requiredDimensions) {
        final value = int.tryParse(_fields[key]?.text.trim() ?? '');
        if (value == null || value <= 0) {
          if (_submit) {
            setState(
              () => _error = 'Nhập số đo pit và đường chéo lớn hơn 0 mm.',
            );
            return;
          }
          continue;
        }
        parsedDimensions[key] = value;
      }
      payload.addAll(parsedDimensions);
    }
    if (widget.formCode == 'BM-04') {
      payload['threePhaseRouteAgreed'] =
          checks['threePhaseRouteAgreed'] == true;
      payload['ohHeightMm'] = int.tryParse(
        _fields['ohHeightMm']?.text.trim() ?? '',
      );
    }
    if (widget.formCode == 'BM-06') {
      payload['beforeArrivalPassed'] = [
        'pitClean',
        'waterproofingDone',
        'stairsStoneNotStarted',
        'siteReady',
        'risksWarned',
      ].every((key) => checks[key] == true);
      payload['frameWrapped'] = checks['frameInstalledWrapped'] == true;
    }
    if (widget.formCode == 'BM-07') {
      payload['beforeArrivalPassed'] = [
        'threePhaseReady',
        'storageAreaReady',
        'pitReady',
        'liftingStructureReady',
        'roughWorkReady',
        'machineRoomDoorReady',
        'houseDoorReady',
      ].every((key) => checks[key] == true);
      payload['threePhaseReady'] = checks['threePhaseReady'] == true;
      payload['mechanicalInstalledToUdPoint'] =
          checks['mechanicalInstalledToUdPoint'] == true;
      payload['mechanicalComplete'] = [
        'landingStainlessChecked',
        'reportPhotosComplete',
      ].every((key) => checks[key] == true);
      payload['masonryFinishingPassed'] =
          [
            'masonryFinished',
            'callButtonHoleDrilled',
          ].every((key) => checks[key] == true) &&
          (_masonrySurfaceType != 'TILE' || checks['sillProtected'] == true);
      if (_masonrySurfaceType != null) {
        payload['masonrySurfaceType'] = _masonrySurfaceType;
      }
    }
    if (widget.formCode == 'BM-08') {
      payload['glassInstallationPassed'] =
          checks.isNotEmpty && checks.values.every((value) => value);
    }
    if (widget.formCode == 'BM-09' && !widget.saleHandover) {
      payload['manualRunPassed'] = checks['manualRunPassed'] == true;
      payload['automaticRunStable'] =
          checks['automaticRunPassed'] == true &&
          checks['doorsRunNormally'] == true &&
          checks['safetyDevicesConnected'] == true;
      payload['inspectionPassed'] = checks['inspectionPassed'] == true;
      payload['customerHandoverComplete'] =
          checks['customerHandoverComplete'] == true;
    }
    if (widget.formCode == 'BM-05') {
      payload['measurementsSummary'] =
          _fields['measurementSummary']?.text.trim() ?? '';
      final rows = <Map<String, Object?>>[];
      final minimums = <String, int>{};
      for (final entry in _l4Rows.entries) {
        final row = <String, Object?>{'level': entry.key};
        for (final key in _measurementKeys) {
          final value = int.tryParse(entry.value[key]!.text.trim());
          if (value != null && value > 0) {
            row[key] = value;
            final currentMinimum = minimums[key];
            if (currentMinimum == null || value < currentMinimum) {
              minimums[key] = value;
            }
          }
        }
        rows.add(row);
      }
      if (_submit &&
          rows.any(
            (row) => !_measurementKeys.every((key) => row[key] is int),
          )) {
        setState(() => _error = 'Nhập đủ số đo A/B/C/D/H từ pit đến tum.');
        return;
      }
      payload['measurementsByFloor'] = rows;
      if (minimums.length == _measurementKeys.length) {
        payload['minimumMeasurements'] = minimums;
      }
    }
    if (widget.formCode == 'BM-01') {
      final floors = int.tryParse(_fields['floorCount']?.text.trim() ?? '');
      if (_fields['floorCount']!.text.trim().isNotEmpty &&
          (floors == null || floors < 1 || floors > 100)) {
        setState(() => _error = 'Số tầng phải nằm trong khoảng 1 đến 100.');
        return;
      }
      if (_submit &&
          _houseType == 'RENOVATION' &&
          (widget.initialPayload['pitGuidanceSentAt'] != null ||
              _flags['pitGuidanceSentAt'] == true)) {
        final measuredAt =
            _fields['renovationSurveyMeasuredAt']?.text.trim() ?? '';
        final notes = _fields['renovationSurveyNotes']?.text.trim() ?? '';
        final parsed = DateTime.tryParse(measuredAt);
        if (parsed == null ||
            !RegExp(r'(Z|[+-]\d{2}:?\d{2})$').hasMatch(measuredAt)) {
          setState(
            () => _error = 'Nhà cải tạo cần thời điểm đo hiện trạng theo ISO 8601, có múi giờ.',
          );
          return;
        }
        if (notes.isEmpty) {
          setState(
            () => _error = 'Ghi số đo và tình trạng hiện trạng nhà cải tạo.',
          );
          return;
        }
        if (_evidenceFiles.isEmpty &&
            (widget.initialPayload['renovationSurveyEvidenceRefs'] is! List ||
                (widget.initialPayload['renovationSurveyEvidenceRefs'] as List)
                    .isEmpty)) {
          setState(
            () => _error = 'Đính kèm ảnh/PDF khảo sát hiện trạng nhà cải tạo.',
          );
          return;
        }
      }
      if (_houseType == 'RENOVATION') {
        payload['renovationSurveyMeasuredAt'] =
            _fields['renovationSurveyMeasuredAt']?.text.trim();
        payload['renovationSurveyNotes'] = _fields['renovationSurveyNotes']
            ?.text
            .trim();
      }
    }
    if (payload.isEmpty) {
      setState(() => _error = 'Biểu mẫu cần có dữ liệu.');
      return;
    }
    final formResult = _FormResult(
      sequenceNumber: sequence,
      payload: payload,
      submit: _submit,
      structuralDrawing: _structuralDrawing,
      architecturalDrawing: _architecturalDrawing,
      evidenceFiles: _evidenceFiles,
    );
    if (widget.onSubmit == null) {
      Navigator.pop(context, formResult);
      return;
    }
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final error = await widget.onSubmit!(formResult);
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context, formResult);
      return;
    }
    setState(() {
      _submitting = false;
      _error = error;
    });
  }

  /// Chọn một bản vẽ để gửi lên kho chứng cứ công trình.
  Future<PlatformFile?> _pickDrawing() => FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png', 'webp'],
  );

  /// Xếp dòng BM-05 từ tum qua từng tầng xuống pit.
  List<String> _measurementLevels() => [
    'TUM',
    for (var floor = widget.floorCount; floor >= 1; floor--) '$floor',
    'PIT',
  ];

  /// Chọn ảnh hoặc PDF làm bằng chứng cho biểu mẫu kỹ thuật hiện hành.
  Future<void> _pickEvidence() async {
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png', 'webp'],
    );
    if (picked.isNotEmpty && mounted) {
      setState(() {
        for (final file in picked) {
          if (!_evidenceFiles.any((current) => current.name == file.name)) {
            _evidenceFiles.add(file);
          }
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) => MlAlertDialog(
    title: '${widget.formCode} · lượt ${widget.sequenceNumber}',
    content: SizedBox(
      width: 520,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.formCode == 'BM-03' || widget.formCode == 'BM-04')
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    widget.formCode == 'BM-03'
                        ? 'Lượt đến T${widget.sequenceNumber}: đo mọi tầng đã xây từ T1 đến T${widget.sequenceNumber}.'
                        : 'Đo dọc hố từ T1 đến T${widget.floorCount} khi chốt OH.',
                  ),
                ),
              ),
            if (widget.formCode == 'BM-02') ...[
              TextField(
                controller: _sequence,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Số lượt / tầng khảo sát',
                ),
              ),
              const SizedBox(height: 8),
              for (final key in _measurementKeys)
                TextField(
                  controller: _fields['measure$key'],
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: '$key (mm)'),
                ),
            ],
            if (widget.formCode == 'BM-03' || widget.formCode == 'BM-04') ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Số đo dọc hố theo tầng (mm)',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              for (final entry in _surveyRows.entries)
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text('Tầng ${entry.key}'),
                  children: [
                    for (final key in _measurementKeys)
                      TextField(
                        controller: entry.value[key],
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(labelText: '$key (mm)'),
                      ),
                  ],
                ),
            ],
            if (widget.formCode == 'BM-01') ...[
              MlPickerField<String>(
                label: 'Loại nhà',
                value: _houseType,
                options: const [
                  MlPickerOption(value: 'NEW', label: 'Nhà xây mới'),
                  MlPickerOption(value: 'RENOVATION', label: 'Nhà cải tạo'),
                ],
                onChanged: (value) => setState(() => _houseType = value),
              ),
              MlPickerField<String>(
                label: 'Loại thang',
                value: _elevatorType,
                options: const [
                  MlPickerOption(value: 'GLASS', label: 'Thang kính'),
                  MlPickerOption(value: 'MASONRY', label: 'Thang hố gạch'),
                ],
                onChanged: (value) => setState(() => _elevatorType = value),
              ),
              TextField(
                controller: _fields['floorCount'],
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Số tầng'),
              ),
              const SizedBox(height: 10),
              MlButton(
                label:
                    _structuralDrawing?.name ?? 'Chọn bản vẽ kết cấu (PDF/ảnh)',
                icon: Icons.architecture_outlined,
                variant: MlButtonVariant.secondary,
                size: MlButtonSize.compact,
                onPressed: () async {
                  final file = await _pickDrawing();
                  if (file != null && mounted) {
                    setState(() => _structuralDrawing = file);
                  }
                },
              ),
              MlButton(
                label:
                    _architecturalDrawing?.name ??
                    'Chọn bản vẽ kiến trúc (PDF/ảnh)',
                icon: Icons.map_outlined,
                variant: MlButtonVariant.secondary,
                size: MlButtonSize.compact,
                onPressed: () async {
                  final file = await _pickDrawing();
                  if (file != null && mounted) {
                    setState(() => _architecturalDrawing = file);
                  }
                },
              ),
              if (_houseType == 'RENOVATION') ...[
                const SizedBox(height: 8),
                MlButton(
                  label: _evidenceFiles.isEmpty
                      ? 'Đính kèm ảnh/PDF đo hiện trạng'
                      : 'Đã chọn ${_evidenceFiles.length} bằng chứng hiện trạng',
                  icon: Icons.add_photo_alternate_outlined,
                  variant: MlButtonVariant.secondary,
                  size: MlButtonSize.compact,
                  onPressed: _pickEvidence,
                ),
              ],
            ],
            for (final entry
                in (_textFields[widget.formCode] ?? const {}).entries)
              if (!(widget.formCode == 'BM-01' && entry.key == 'floorCount') &&
                  !(widget.formCode == 'BM-01' &&
                      entry.key.startsWith('renovationSurvey') &&
                      _houseType != 'RENOVATION') &&
                  !(widget.formCode == 'BM-03' && entry.key == 'floor') &&
                  !(widget.formCode == 'BM-02' &&
                      entry.key.startsWith('squaredPit') &&
                      _flags['pitIrregular'] != true))
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: TextField(
                    controller: _fields.putIfAbsent(
                      entry.key,
                      TextEditingController.new,
                    ),
                    minLines: entry.key.contains('Summary') ? 2 : 1,
                    maxLines: entry.key.contains('Summary') ? 4 : 1,
                    decoration: InputDecoration(
                      labelText: entry.value,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
            if (widget.formCode == 'BM-05') ...[
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Đo dọc hố (mm)',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              for (final entry in _l4Rows.entries)
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(
                    entry.key == 'TUM' || entry.key == 'PIT'
                        ? entry.key
                        : 'Tầng ${entry.key}',
                  ),
                  children: [
                    for (final key in _measurementKeys)
                      TextField(
                        controller: entry.value[key],
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(labelText: '$key (mm)'),
                      ),
                  ],
                ),
            ],
            for (final entry
                in (_flagNames[widget.formCode] ?? const {}).entries)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _flags[entry.key] ?? false,
                title: Text(entry.value),
                onChanged: (value) => setState(() => _flags[entry.key] = value),
              ),
            if (widget.formCode == 'BM-07' && _elevatorType == 'MASONRY')
              MlPickerField<String>(
                label: 'Bề mặt cửa hố gạch',
                value: _masonrySurfaceType,
                options: const [
                  MlPickerOption(value: 'TILE', label: 'Ốp gạch'),
                  MlPickerOption(value: 'STONE', label: 'Ốp đá'),
                ],
                onChanged: (value) =>
                    setState(() => _masonrySurfaceType = value),
              ),
            for (final entry
                in (_checklistLabels[widget.formCode] ??
                        const <String, String>{})
                    .entries)
              if ((!widget.saleHandover ||
                      entry.key == 'customerHandoverComplete') &&
                  (entry.key != 'pitSquaredIfNeeded' ||
                      _flags['pitIrregular'] == true) &&
                  (widget.formCode != 'BM-07' ||
                      (entry.key.startsWith('masonry') ||
                              entry.key == 'sillProtected' ||
                              entry.key == 'callButtonHoleDrilled'
                          ? _elevatorType == 'MASONRY'
                          : (entry.key.startsWith('glass') ||
                                    entry.key == 'frontStoneFinished'
                                ? _elevatorType == 'GLASS'
                                : true))))
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _flags['check:${entry.key}'] ?? false,
                  title: Text(entry.value),
                  onChanged: (value) => setState(
                    () => _flags['check:${entry.key}'] = value == true,
                  ),
                ),
            if (widget.formCode != 'BM-01')
              MlButton(
                label: _evidenceFiles.isEmpty
                    ? 'Đính kèm ảnh/PDF bằng chứng'
                    : 'Đã chọn ${_evidenceFiles.length} bằng chứng',
                icon: Icons.attach_file_outlined,
                variant: MlButtonVariant.secondary,
                size: MlButtonSize.compact,
                onPressed: _pickEvidence,
              ),
            for (final file in _evidenceFiles)
              ListTile(
                dense: true,
                leading: const Icon(Icons.insert_drive_file_outlined),
                title: Text(file.name),
                trailing: IconButton(
                  tooltip: 'Bỏ tệp',
                  onPressed: () => setState(() => _evidenceFiles.remove(file)),
                  icon: const Icon(Icons.close),
                ),
              ),
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
    ),
    actions: [
      MlButton(
        label: 'Hủy',
        variant: MlButtonVariant.ghost,
        size: MlButtonSize.compact,
        onPressed: _submitting ? null : () => Navigator.pop(context),
      ),
      MlButton(
        label: 'Lưu nháp',
        variant: MlButtonVariant.ghost,
        size: MlButtonSize.compact,
        onPressed: _submitting
            ? null
            : () {
                _submit = false;
                _save();
              },
      ),
      MlButton(
        label: _submitting ? 'Đang gửi…' : 'Gửi biểu mẫu',
        variant: MlButtonVariant.primary,
        size: MlButtonSize.compact,
        onPressed: _submitting ? null : _save,
      ),
    ],
  );
}

/// Chọn Kỹ thuật viên và lưu lý do bàn giao nếu cần thay người.
class _AssignmentDialog extends StatefulWidget {
  const _AssignmentDialog({required this.technicians, required this.replacing});
  final List<Map<String, Object?>> technicians;
  final bool replacing;
  @override
  State<_AssignmentDialog> createState() => _AssignmentDialogState();
}

/// Kiểm tra dữ liệu bắt buộc khi thay đổi người phụ trách.
class _AssignmentDialogState extends State<_AssignmentDialog> {
  String? _selected;
  final _reason = TextEditingController();
  final _handover = TextEditingController();
  @override
  void dispose() {
    _reason.dispose();
    _handover.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MlAlertDialog(
    title: widget.replacing ? 'Thay Kỹ thuật viên' : 'Phân công Kỹ thuật viên',
    content: SizedBox(
      width: 440,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MlPickerField<String>(
            label: 'Kỹ thuật viên',
            value: _selected,
            options: [
              for (final user in widget.technicians)
                MlPickerOption(
                  value: WorkspaceData.idFrom(user, 'technicianId'),
                  label: WorkspaceData.firstValue(user, const ['displayName']),
                ),
            ],
            onChanged: (value) => setState(() => _selected = value),
          ),
          if (widget.replacing) ...[
            TextField(
              controller: _reason,
              decoration: const InputDecoration(labelText: 'Lý do thay người'),
            ),
            TextField(
              controller: _handover,
              minLines: 2,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Nội dung bàn giao'),
            ),
          ],
        ],
      ),
    ),
    actions: [
      MlButton(
        label: 'Hủy',
        variant: MlButtonVariant.ghost,
        size: MlButtonSize.compact,
        onPressed: () => Navigator.pop(context),
      ),
      MlButton(
        label: 'Lưu phân công',
        variant: MlButtonVariant.primary,
        size: MlButtonSize.compact,
        onPressed: () {
          if (_selected == null ||
              (widget.replacing &&
                  (_reason.text.trim().isEmpty ||
                      _handover.text.trim().isEmpty))) {
            return;
          }
          Navigator.pop(context, {
            'technicianId': _selected,
            'reason': _reason.text.trim(),
            'handoverNotes': _handover.text.trim(),
          });
        },
      ),
    ],
  );
}

/// Thu thập thông tin đối chiếu lịch sử, loại thang và bước hiện hành.
class _ReconcileDialog extends StatefulWidget {
  const _ReconcileDialog({required this.technicians});
  final List<Map<String, Object?>> technicians;
  @override
  State<_ReconcileDialog> createState() => _ReconcileDialogState();
}

/// Bắt buộc lời xác nhận dài và các bước đã đối chiếu liên tục.
class _ReconcileDialogState extends State<_ReconcileDialog> {
  final _floorCount = TextEditingController();
  final _confirmation = TextEditingController();
  String _houseType = 'NEW';
  String _elevatorType = 'GLASS';
  String? _technicianId;
  int _currentStep = 1;
  @override
  void dispose() {
    _floorCount.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MlAlertDialog(
    title: 'Đối chiếu hồ sơ cũ',
    content: SizedBox(
      width: 480,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MlPickerField<String>(
              label: 'Loại nhà',
              value: _houseType,
              options: const [
                MlPickerOption(value: 'NEW', label: 'Nhà xây mới'),
                MlPickerOption(value: 'RENOVATION', label: 'Nhà cải tạo'),
              ],
              onChanged: (value) => setState(() => _houseType = value ?? 'NEW'),
            ),
            MlPickerField<String>(
              label: 'Loại thang',
              value: _elevatorType,
              options: const [
                MlPickerOption(value: 'GLASS', label: 'Thang kính'),
                MlPickerOption(value: 'MASONRY', label: 'Thang hố gạch'),
              ],
              onChanged: (value) =>
                  setState(() => _elevatorType = value ?? 'GLASS'),
            ),
            TextField(
              controller: _floorCount,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Số tầng'),
            ),
            MlPickerField<String>(
              label: 'Kỹ thuật phụ trách',
              value: null,
              options: [
                for (final user in widget.technicians)
                  MlPickerOption(
                    value: WorkspaceData.idFrom(user, 'technicianId'),
                    label: WorkspaceData.firstValue(user, const [
                      'displayName',
                    ]),
                  ),
              ],
              onChanged: (value) => setState(() => _technicianId = value),
            ),
            MlPickerField<int>(
              label: 'Bước hiện hành',
              value: _currentStep,
              options: [
                for (var step = 1; step <= 16; step++)
                  MlPickerOption(
                    value: step,
                    label:
                        '$step · ${_SiteWorkflowScreenState._stepNames[step - 1]}',
                  ),
              ],
              onChanged: (value) => setState(() => _currentStep = value ?? 1),
            ),
            TextField(
              controller: _confirmation,
              minLines: 3,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Căn cứ đã rà soát và xác nhận',
                helperText: 'Tối thiểu 20 ký tự',
              ),
            ),
          ],
        ),
      ),
    ),
    actions: [
      MlButton(
        label: 'Hủy',
        variant: MlButtonVariant.ghost,
        size: MlButtonSize.compact,
        onPressed: () => Navigator.pop(context),
      ),
      MlButton(
        label: 'Xác nhận đối chiếu',
        variant: MlButtonVariant.primary,
        size: MlButtonSize.compact,
        onPressed: () {
          final floors = int.tryParse(_floorCount.text.trim());
          if (floors == null ||
              floors < 1 ||
              floors > 100 ||
              _technicianId == null ||
              _confirmation.text.trim().length < 20) {
            return;
          }
          final completed = List<int>.generate(
            _currentStep - 1,
            (index) => index + 1,
          )..removeWhere((step) => _elevatorType == 'MASONRY' && step == 8);
          Navigator.pop(context, {
            'houseType': _houseType,
            'elevatorType': _elevatorType,
            'floorCount': floors,
            'technicianId': _technicianId,
            'currentStep': _currentStep,
            'completedSteps': completed,
            'confirmation': _confirmation.text.trim(),
          });
        },
      ),
    ],
  );
}

/// Dữ liệu form đã nhập cùng hành động gửi hoặc lưu nháp.
class _FormResult {
  const _FormResult({
    required this.sequenceNumber,
    required this.payload,
    required this.submit,
    this.structuralDrawing,
    this.architecturalDrawing,
    this.evidenceFiles = const [],
  });
  final int sequenceNumber;
  final Map<String, Object?> payload;
  final bool submit;
  final PlatformFile? structuralDrawing;
  final PlatformFile? architecturalDrawing;
  final List<PlatformFile> evidenceFiles;
}

/// Thông tin tin nhắn Zalo và ảnh chụp bằng chứng gửi tin.
class _NoticeDraft {
  const _NoticeDraft({
    required this.stepNumber,
    required this.sequenceNumber,
    required this.recipientGroup,
    required this.message,
    required this.image,
  });
  final int stepNumber;
  final int sequenceNumber;
  final String recipientGroup;
  final String message;
  final XFile image;
}

/// Nhập thông tin Zalo, chỉ cho gửi khi có chữ và ảnh chứng minh.
class _NoticeDialog extends StatefulWidget {
  const _NoticeDialog({required this.stepNumber, required this.sequenceNumber});
  final int stepNumber;
  final int sequenceNumber;
  @override
  State<_NoticeDialog> createState() => _NoticeDialogState();
}

/// Điều khiển ảnh, nhóm nhận và nội dung Zalo thủ công.
class _NoticeDialogState extends State<_NoticeDialog> {
  final _message = TextEditingController();
  final _sequence = TextEditingController();
  final _picker = ImagePicker();
  String _recipient = 'CUSTOMER';
  XFile? _image;

  @override
  void initState() {
    super.initState();
    _sequence.text = '${widget.sequenceNumber}';
  }

  @override
  void dispose() {
    _message.dispose();
    _sequence.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final image = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 82,
      maxWidth: 1800,
    );
    if (mounted && image != null) setState(() => _image = image);
  }

  @override
  Widget build(BuildContext context) => MlAlertDialog(
    title: 'Ghi tin Zalo đã gửi',
    content: SizedBox(
      width: 460,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MlPickerField<String>(
            label: 'Nhóm nhận',
            value: _recipient,
            options: const [
              MlPickerOption(value: 'CUSTOMER', label: 'Nhóm Zalo khách hàng'),
              MlPickerOption(value: 'COMPANY', label: 'Nhóm Zalo công ty'),
            ],
            onChanged: (value) =>
                setState(() => _recipient = value ?? 'CUSTOMER'),
          ),
          TextField(
            controller: _sequence,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Số lượt khảo sát'),
          ),
          TextField(
            controller: _message,
            minLines: 3,
            maxLines: 5,
            decoration: const InputDecoration(labelText: 'Nội dung bằng chữ'),
          ),
          MlButton(
            label: _image == null
                ? 'Chọn ảnh chụp tin Zalo'
                : 'Đổi ảnh bằng chứng',
            icon: Icons.image_outlined,
            variant: MlButtonVariant.secondary,
            size: MlButtonSize.compact,
            onPressed: _pick,
          ),
        ],
      ),
    ),
    actions: [
      MlButton(
        label: 'Hủy',
        variant: MlButtonVariant.ghost,
        size: MlButtonSize.compact,
        onPressed: () => Navigator.pop(context),
      ),
      MlButton(
        label: 'Lưu bằng chứng',
        variant: MlButtonVariant.primary,
        size: MlButtonSize.compact,
        onPressed: _image == null || _message.text.trim().isEmpty
            ? null
            : () {
                final sequence = int.tryParse(_sequence.text.trim());
                if (sequence == null || sequence < 1) return;
                Navigator.pop(
                  context,
                  _NoticeDraft(
                    stepNumber: widget.stepNumber,
                    sequenceNumber: sequence,
                    recipientGroup: _recipient,
                    message: _message.text.trim(),
                    image: _image!,
                  ),
                );
              },
      ),
    ],
  );
}

/// Nhập nội dung giao việc cho người phụ trách.
class _TaskInstructionDialog extends StatefulWidget {
  const _TaskInstructionDialog({required this.title, this.review = false});

  final String title;
  final bool review;

  @override
  State<_TaskInstructionDialog> createState() => _TaskInstructionDialogState();
}

/// Kiểm tra chỉ dẫn nội bộ trước khi giao việc.
class _TaskInstructionDialogState extends State<_TaskInstructionDialog> {
  late final _instructions = TextEditingController(
    text: widget.review ? '' : widget.title,
  );
  String? _error;

  @override
  void dispose() {
    _instructions.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MlAlertDialog(
    title: widget.review ? widget.title : 'Giao việc · ${widget.title}',
    content: TextField(
      controller: _instructions,
      minLines: 3,
      maxLines: 5,
      decoration: InputDecoration(
        labelText: widget.review ? 'Kết quả rà soát' : 'Nội dung cần thực hiện',
        errorText: _error,
      ),
    ),
    actions: [
      MlButton(
        label: 'Hủy',
        variant: MlButtonVariant.ghost,
        size: MlButtonSize.compact,
        onPressed: () => Navigator.pop(context),
      ),
      MlButton(
        label: widget.review ? 'Lưu rà soát' : 'Giao việc',
        variant: MlButtonVariant.primary,
        size: MlButtonSize.compact,
        onPressed: () {
          final value = _instructions.text.trim();
          if (value.length < 5) {
            setState(() => _error = 'Nội dung cần ít nhất 5 ký tự.');
            return;
          }
          Navigator.pop(context, value);
        },
      ),
    ],
  );
}

/// Dữ liệu gửi ra ngoài cùng bằng chứng cần lưu.
class _TaskSentDraft {
  const _TaskSentDraft({required this.evidence, this.externalReference});

  final PlatformFile evidence;
  final String? externalReference;
}

/// Chọn ảnh/PDF gửi bên ngoài và ghi mã tham chiếu nếu có.
class _TaskSentDialog extends StatefulWidget {
  const _TaskSentDialog();

  @override
  State<_TaskSentDialog> createState() => _TaskSentDialogState();
}

/// Yêu cầu bằng chứng trước khi đánh dấu giao việc đã gửi.
class _TaskSentDialogState extends State<_TaskSentDialog> {
  final _externalReference = TextEditingController();
  PlatformFile? _evidence;

  @override
  void dispose() {
    _externalReference.dispose();
    super.dispose();
  }

  Future<void> _pickEvidence() async {
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png', 'webp'],
    );
    if (mounted && picked != null) setState(() => _evidence = picked);
  }

  @override
  Widget build(BuildContext context) => MlAlertDialog(
    title: 'Ghi nhận đã gửi bên ngoài',
    content: SizedBox(
      width: 460,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Thời điểm gửi sẽ được ghi khi lưu. Đính kèm ảnh chụp hoặc PDF xác nhận.',
          ),
          TextField(
            controller: _externalReference,
            decoration: const InputDecoration(
              labelText: 'Mã đơn hoặc tham chiếu ngoài (nếu có)',
            ),
          ),
          MlButton(
            label: _evidence?.name ?? 'Chọn ảnh/PDF bằng chứng',
            icon: Icons.attach_file_outlined,
            variant: MlButtonVariant.secondary,
            size: MlButtonSize.compact,
            onPressed: _pickEvidence,
          ),
        ],
      ),
    ),
    actions: [
      MlButton(
        label: 'Hủy',
        variant: MlButtonVariant.ghost,
        size: MlButtonSize.compact,
        onPressed: () => Navigator.pop(context),
      ),
      MlButton(
        label: 'Lưu đã gửi',
        variant: MlButtonVariant.primary,
        size: MlButtonSize.compact,
        onPressed: _evidence == null
            ? null
            : () => Navigator.pop(
                context,
                _TaskSentDraft(
                  evidence: _evidence!,
                  externalReference: _externalReference.text.trim().isEmpty
                      ? null
                      : _externalReference.text.trim(),
                ),
              ),
      ),
    ],
  );
}

/// Một đợt hàng đã về công trình.
class _DeliveryDraft {
  const _DeliveryDraft(this.type, this.sequence, this.arrivedAt, this.image);
  final String type;
  final int sequence;
  final DateTime arrivedAt;
  final XFile image;
}

/// Chọn loại hàng và thời điểm đến công trình.
class _DeliveryDialog extends StatefulWidget {
  const _DeliveryDialog();
  @override
  State<_DeliveryDialog> createState() => _DeliveryDialogState();
}

/// Hiển thị đúng các loại hàng theo QT-KT-01.
class _DeliveryDialogState extends State<_DeliveryDialog> {
  String _type = 'ELEVATOR';
  final _sequence = TextEditingController(text: '1');
  final _picker = ImagePicker();
  XFile? _image;
  String? _error;
  @override
  void dispose() {
    _sequence.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final photo = await _picker.pickImage(
      source: source,
      imageQuality: 82,
      maxWidth: 1800,
    );
    if (photo != null && mounted) setState(() => _image = photo);
  }

  @override
  Widget build(BuildContext context) => MlAlertDialog(
    title: 'Ghi đợt hàng đến',
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MlPickerField<String>(
          label: 'Loại hàng',
          value: _type,
          options: const [
            MlPickerOption(value: 'FRAME', label: 'Khung'),
            MlPickerOption(value: 'ELEVATOR', label: 'Thang'),
            MlPickerOption(value: 'GLASS', label: 'Kính'),
          ],
          onChanged: (value) => setState(() => _type = value ?? 'ELEVATOR'),
        ),
        TextField(
          controller: _sequence,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Số đợt'),
        ),
        Wrap(
          spacing: 8,
          children: [
            MlButton(
              label: 'Chụp hàng',
              icon: Icons.photo_camera_outlined,
              variant: MlButtonVariant.secondary,
              size: MlButtonSize.compact,
              onPressed: () => _pickPhoto(ImageSource.camera),
            ),
            MlButton(
              label: 'Chọn ảnh',
              icon: Icons.photo_library_outlined,
              variant: MlButtonVariant.secondary,
              size: MlButtonSize.compact,
              onPressed: () => _pickPhoto(ImageSource.gallery),
            ),
          ],
        ),
        if (_image != null) Text('Đã chọn ${_image!.name}'),
        if (_error != null)
          Text(
            _error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
      ],
    ),
    actions: [
      MlButton(
        label: 'Hủy',
        variant: MlButtonVariant.ghost,
        size: MlButtonSize.compact,
        onPressed: () => Navigator.pop(context),
      ),
      MlButton(
        label: 'Lưu đợt hàng',
        variant: MlButtonVariant.primary,
        size: MlButtonSize.compact,
        onPressed: () {
          final sequence = int.tryParse(_sequence.text.trim());
          if (sequence == null || sequence < 1 || _image == null) {
            setState(() => _error = 'Nhập số đợt và chọn ảnh hàng đã về.');
            return;
          }
          Navigator.pop(
            context,
            _DeliveryDraft(_type, sequence, DateTime.now(), _image!),
          );
        },
      ),
    ],
  );
}

/// Dữ liệu một phát sinh cần theo dõi trong BM-10.
class _IssueDraft {
  const _IssueDraft(
    this.summary,
    this.owner,
    this.stepNumber,
    this.dueDate,
    this.estimatedCost,
    this.gapMillimeters,
  );
  final String summary;
  final String owner;
  final int stepNumber;
  final DateTime dueDate;
  final int? estimatedCost;
  final double? gapMillimeters;
}

/// Dữ liệu trạng thái mới của một dòng BM-10.
class _IssueUpdateDraft {
  const _IssueUpdateDraft({
    required this.status,
    required this.owner,
    required this.dueDate,
    required this.actualCost,
    required this.reason,
  });

  final String status;
  final String owner;
  final DateTime dueDate;
  final int? actualCost;
  final String reason;
}

/// Thu thập thông tin cập nhật và yêu cầu ghi lý do vào lịch sử BM-10.
class _IssueUpdateDialog extends StatefulWidget {
  const _IssueUpdateDialog({required this.issue});

  final Map<String, Object?> issue;

  @override
  State<_IssueUpdateDialog> createState() => _IssueUpdateDialogState();
}

class _IssueUpdateDialogState extends State<_IssueUpdateDialog> {
  late String _status = WorkspaceData.firstValue(widget.issue, const [
    'status',
  ]);
  late DateTime _dueDate =
      DateTime.tryParse('${widget.issue['dueDate']}') ?? DateTime.now();
  late final TextEditingController _owner = TextEditingController(
    text: WorkspaceData.firstValue(widget.issue, const ['resolutionOwner']),
  );
  late final TextEditingController _cost = TextEditingController(
    text: WorkspaceData.firstValue(widget.issue, const ['actualCost']),
  );
  final _reason = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _owner.dispose();
    _cost.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _chooseDueDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (selected != null && mounted) setState(() => _dueDate = selected);
  }

  void _submit() {
    final cost = _cost.text.trim().isEmpty
        ? null
        : int.tryParse(_cost.text.replaceAll(',', '').trim());
    if (_owner.text.trim().isEmpty ||
        _reason.text.trim().isEmpty ||
        (_cost.text.trim().isNotEmpty && (cost == null || cost < 0))) {
      setState(
        () => _error = 'Nhập người xử lý, lý do và chi phí thực tế hợp lệ.',
      );
      return;
    }
    Navigator.pop(
      context,
      _IssueUpdateDraft(
        status: _status,
        owner: _owner.text.trim(),
        dueDate: _dueDate,
        actualCost: cost,
        reason: _reason.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => MlAlertDialog(
    title: 'Cập nhật phát sinh',
    content: SizedBox(
      width: 460,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            MlPickerField<String>(
              label: 'Tình trạng',
              value: _status,
              options: const [
                MlPickerOption(value: 'OPEN', label: 'Mới mở'),
                MlPickerOption(value: 'IN_PROGRESS', label: 'Đang xử lý'),
                MlPickerOption(value: 'DONE', label: 'Đã hoàn tất'),
                MlPickerOption(value: 'CANCELLED', label: 'Đã hủy'),
              ],
              onChanged: (value) => setState(() => _status = value ?? 'OPEN'),
            ),
            TextField(
              controller: _owner,
              decoration: const InputDecoration(labelText: 'Người xử lý'),
            ),
            MlButton(
              label: 'Ngày hẹn: ${_dueDate.toLocal()}',
              icon: Icons.event_outlined,
              variant: MlButtonVariant.secondary,
              size: MlButtonSize.compact,
              onPressed: _chooseDueDate,
            ),
            TextField(
              controller: _cost,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Chi phí thực tế (VND)',
              ),
            ),
            TextField(
              controller: _reason,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Lý do cập nhật'),
            ),
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
    ),
    actions: [
      MlButton(
        label: 'Hủy',
        variant: MlButtonVariant.ghost,
        size: MlButtonSize.compact,
        onPressed: () => Navigator.pop(context),
      ),
      MlButton(
        label: 'Lưu cập nhật',
        variant: MlButtonVariant.primary,
        size: MlButtonSize.compact,
        onPressed: _submit,
      ),
    ],
  );
}

/// Ghi mô tả, người xử lý, ngày hẹn và chi phí dự kiến của phát sinh.
class _IssueDialog extends StatefulWidget {
  const _IssueDialog({required this.stepNumber});
  final int stepNumber;
  @override
  State<_IssueDialog> createState() => _IssueDialogState();
}

/// Kiểm tra BM-10 có người phụ trách và hạn xử lý.
class _IssueDialogState extends State<_IssueDialog> {
  final _summary = TextEditingController();
  final _owner = TextEditingController();
  final _cost = TextEditingController();
  final _gap = TextEditingController();
  DateTime _due = DateTime.now().add(const Duration(days: 7));
  @override
  void dispose() {
    _summary.dispose();
    _owner.dispose();
    _cost.dispose();
    _gap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MlAlertDialog(
    title: 'Ghi phát sinh',
    content: SizedBox(
      width: 460,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _summary,
              minLines: 2,
              maxLines: 4,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(labelText: 'Mô tả phát sinh'),
            ),
            TextField(
              controller: _owner,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Người/đơn vị xử lý',
              ),
            ),
            TextField(
              controller: _cost,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Chi phí dự kiến (VND)',
              ),
            ),
            TextField(
              controller: _gap,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Khe hở (mm), nếu có',
              ),
            ),
            ListTile(
              title: Text('Hẹn xử lý: ${_dateOnly(_due)}'),
              trailing: const Icon(Icons.calendar_month),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _due,
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 3650)),
                );
                if (picked != null) setState(() => _due = picked);
              },
            ),
          ],
        ),
      ),
    ),
    actions: [
      MlButton(
        label: 'Hủy',
        variant: MlButtonVariant.ghost,
        size: MlButtonSize.compact,
        onPressed: () => Navigator.pop(context),
      ),
      MlButton(
        label: 'Lưu phát sinh',
        variant: MlButtonVariant.primary,
        size: MlButtonSize.compact,
        onPressed: _summary.text.trim().isEmpty || _owner.text.trim().isEmpty
            ? null
            : () => Navigator.pop(
                context,
                _IssueDraft(
                  _summary.text.trim(),
                  _owner.text.trim(),
                  widget.stepNumber,
                  _due,
                  int.tryParse(_cost.text.trim()),
                  double.tryParse(_gap.text.trim()),
                ),
              ),
      ),
    ],
  );
}

/// Nhập kế hoạch tầng khảo sát và căn cứ phê duyệt riêng.
class _MeasurementPlanDraft {
  const _MeasurementPlanDraft(this.floors, this.reason);
  final List<int> floors;
  final String reason;
}

/// Chọn các tầng khảo sát cho công trình ngoài bảng chuẩn.
class _MeasurementPlanDialog extends StatefulWidget {
  const _MeasurementPlanDialog({required this.floorCount});
  final int floorCount;
  @override
  State<_MeasurementPlanDialog> createState() => _MeasurementPlanDialogState();
}

/// Lưu ít nhất một tầng và lý do kỹ thuật.
class _MeasurementPlanDialogState extends State<_MeasurementPlanDialog> {
  final _floors = TextEditingController();
  final _reason = TextEditingController();
  @override
  void dispose() {
    _floors.dispose();
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MlAlertDialog(
    title: 'Lượt khảo sát riêng',
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _floors,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Các tầng, phân cách bằng dấu phẩy',
          ),
        ),
        TextField(
          controller: _reason,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(labelText: 'Lý do và căn cứ duyệt'),
        ),
      ],
    ),
    actions: [
      MlButton(
        label: 'Hủy',
        variant: MlButtonVariant.ghost,
        size: MlButtonSize.compact,
        onPressed: () => Navigator.pop(context),
      ),
      MlButton(
        label: 'Lưu kế hoạch',
        variant: MlButtonVariant.primary,
        size: MlButtonSize.compact,
        onPressed: () {
          final values =
              _floors.text
                  .split(',')
                  .map((value) => int.tryParse(value.trim()))
                  .whereType<int>()
                  .toSet()
                  .toList()
                ..sort();
          if (values.isEmpty ||
              values.any((floor) => floor < 1 || floor > widget.floorCount) ||
              _reason.text.trim().length < 10) {
            return;
          }
          Navigator.pop(
            context,
            _MeasurementPlanDraft(values, _reason.text.trim()),
          );
        },
      ),
    ],
  );
}

/// Thu kết luận TP Kỹ thuật cho khe hở từ 50 mm.
class _GapDecisionDialog extends StatefulWidget {
  const _GapDecisionDialog({
    required this.notices,
    required this.expectedTurns,
  });

  final List<Map<String, Object?>> notices;
  final List<Map<String, int>> expectedTurns;

  @override
  State<_GapDecisionDialog> createState() => _GapDecisionDialogState();
}

/// Bắt buộc đánh giá chứng cứ và ghi lý do phân định trách nhiệm.
class _GapDecisionDialogState extends State<_GapDecisionDialog> {
  String _responsibility = 'HOMEOWNER';
  String _assessment = 'COMPLETE';
  final _reason = TextEditingController();
  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MlAlertDialog(
    title: 'Kết luận khe hở từ 50 mm',
    content: SizedBox(
      width: 560,
      height: 420,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Rà soát tin Zalo khách hàng theo L1, từng lượt giữa và L3 (OH). TP KT có thể kết luận khi thiếu hoặc mâu thuẫn nếu ghi rõ lý do.',
              ),
            ),
            const SizedBox(height: 8),
            for (final turn in widget.expectedTurns)
              Builder(
                builder: (context) {
                  final step = turn['stepNumber'];
                  final sequence = turn['sequenceNumber'];
                  final related = widget.notices
                      .where(
                        (notice) =>
                            notice['recipientGroup'] == 'CUSTOMER' &&
                            notice['stepNumber'] == step &&
                            notice['sequenceNumber'] == sequence,
                      )
                      .toList(growable: false);
                  final stepLabel = switch (step) {
                    3 => 'L1',
                    4 => 'L2 · T$sequence',
                    5 => 'L3 · OH',
                    _ => 'Bước $step',
                  };
                  return MlCard(
                    padding: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$stepLabel · ${related.isEmpty ? 'chưa có tin khách' : '${related.length} tin khách'}',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          for (final notice in related) ...[
                            Text(
                              WorkspaceData.firstValue(notice, const [
                                'message',
                              ]),
                            ),
                            Text(
                              'Gửi lúc ${WorkspaceData.firstValue(notice, const ['sentAt'])} · bằng chứng ${(notice['evidenceRefs'] is List ? (notice['evidenceRefs'] as List).join(', ') : 'không có')}',
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            MlPickerField<String>(
              label: 'Tình trạng chứng cứ',
              value: _assessment,
              options: const [
                MlPickerOption(value: 'COMPLETE', label: 'Đầy đủ'),
                MlPickerOption(value: 'INCOMPLETE', label: 'Chưa đầy đủ'),
                MlPickerOption(value: 'CONFLICTING', label: 'Mâu thuẫn'),
              ],
              onChanged: (value) =>
                  setState(() => _assessment = value ?? 'COMPLETE'),
            ),
            MlPickerField<String>(
              label: 'Bên chịu trách nhiệm',
              value: _responsibility,
              options: const [
                MlPickerOption(value: 'HOMEOWNER', label: 'Chủ nhà'),
                MlPickerOption(value: 'COMPANY', label: 'Công ty'),
              ],
              onChanged: (value) =>
                  setState(() => _responsibility = value ?? 'HOMEOWNER'),
            ),
            TextField(
              controller: _reason,
              minLines: 2,
              maxLines: 4,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Căn cứ kết luận',
                helperText: 'Tối thiểu 10 ký tự',
              ),
            ),
          ],
        ),
      ),
    ),
    actions: [
      MlButton(
        label: 'Hủy',
        variant: MlButtonVariant.ghost,
        size: MlButtonSize.compact,
        onPressed: () => Navigator.pop(context),
      ),
      MlButton(
        label: 'Lưu kết luận',
        variant: MlButtonVariant.primary,
        size: MlButtonSize.compact,
        onPressed: _reason.text.trim().length < 10
            ? null
            : () => Navigator.pop(context, {
                'responsibility': _responsibility,
                'evidenceAssessment': _assessment,
                'reason': _reason.text.trim(),
              }),
      ),
    ],
  );
}

/// Định dạng ngày không kèm giờ để gửi đúng kiểu DATE.
String _dateOnly(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
