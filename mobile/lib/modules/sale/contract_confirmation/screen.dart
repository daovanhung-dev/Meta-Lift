import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:metalift_mobile/core/constants/meta_lift_design_tokens.dart';
import 'package:metalift_mobile/modules/sale/contract_confirmation/controller.dart';
import 'package:metalift_mobile/modules/shared/meta_lift_components.dart';
import 'package:metalift_mobile/modules/shared/role_workspace_controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// Xác nhận ký chỉ chạy khi người dùng cung cấp dữ liệu API yêu cầu.
class SaleContractConfirmationScreen extends StatefulWidget {
  const SaleContractConfirmationScreen({
    required this.controller,
    required this.recordId,
    super.key,
  });

  final SaleContractConfirmationController controller;
  final String recordId;

  @override
  State<SaleContractConfirmationScreen> createState() =>
      _SaleContractConfirmationScreenState();
}

class _SaleContractConfirmationScreenState
    extends State<SaleContractConfirmationScreen> {
  final ImagePicker _picker = ImagePicker();
  Object? _record;
  XFile? _photo;
  Uint8List? _photoBytes;
  DateTime? _signedAt;
  String? _photoId;
  String? _error;
  String? _notice;
  bool _loading = true;
  bool _busy = false;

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
      final record = await widget.controller.read(
        'sale.signing.record.detail',
        pathParameters: {'recordId': widget.recordId},
      );
      if (mounted) setState(() => _record = record);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _capturePhoto() async {
    try {
      final photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 88,
      );
      if (photo != null && mounted) {
        final photoBytes = await photo.readAsBytes();
        setState(() {
          _photo = photo;
          _photoBytes = photoBytes;
          _photoId = null;
          _notice = null;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = 'Không mở được camera: $error');
    }
  }

  Future<void> _uploadPhoto() async {
    final photo = _photo;
    if (photo == null) {
      setState(() => _error = 'Chụp ảnh ký hợp đồng trước khi tải lên.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      final photoBytes = _photoBytes ?? await photo.readAsBytes();
      final size = photoBytes.length;
      if (size == 0 || size > 10 * 1024 * 1024) {
        throw const WorkspaceApiException(
          'Ảnh phải có dữ liệu và không vượt quá 10 MiB.',
        );
      }
      final response = await widget.controller.submit(
        'sale.signing.photo',
        pathParameters: {'recordId': widget.recordId},
        data: FormData.fromMap({
          'file': MultipartFile.fromBytes(photoBytes, filename: photo.name),
          'metadata': jsonEncode({
            'capturedAt': DateTime.now().toUtc().toIso8601String(),
          }),
        }),
      );
      final photoId = WorkspaceData.firstValue(
        WorkspaceData.asMap(response),
        const ['photoId'],
      );
      if (photoId.isEmpty) {
        throw const WorkspaceApiException(
          'Máy chủ chưa trả photoId; ảnh chưa thể dùng để xác nhận ký.',
        );
      }
      if (mounted) {
        setState(() {
          _photoId = photoId;
          _notice = 'Ảnh bằng chứng đã được máy chủ lưu.';
        });
      }
      await _load();
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickSignedAt() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _signedAt ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_signedAt ?? DateTime.now()),
    );
    if (time == null || !mounted) return;
    setState(() {
      _signedAt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> _confirm() async {
    final photoId = _photoId;
    final signedAt = _signedAt;
    if (signedAt == null) {
      setState(
        () => _error = 'Chọn ngày và giờ ký thực tế trước khi xác nhận.',
      );
      return;
    }
    if (photoId == null) {
      setState(
        () => _error = 'Tải ít nhất một ảnh bằng chứng trước khi xác nhận.',
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.controller.submit(
        'sale.signing.confirm',
        pathParameters: {'recordId': widget.recordId},
        data: {
          'signedAt': signedAt.toUtc().toIso8601String(),
          'photoIds': [photoId],
        },
      );
      if (mounted) {
        setState(() => _notice = 'Yêu cầu xác nhận đã được máy chủ xử lý.');
      }
      await _load();
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final record = WorkspaceData.asMap(_record);
    final status = WorkspaceData.firstValue(record, const ['status']);
    final isConfirmed =
        status.toUpperCase() == 'CONFIRMED' || status.toUpperCase() == 'SIGNED';
    final readyToConfirm = _signedAt != null && _photoId != null && !_busy;
    return MetaLiftPage(
      title: 'Xác nhận ký hợp đồng',
      subtitle: 'Kiểm tra thời điểm và ảnh bằng chứng.',
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
          child: MetaLiftPrimaryButton(
            label: isConfirmed ? 'Đã xác nhận ký' : 'Xác nhận đã ký',
            icon: Icons.verified_outlined,
            isBusy: _busy,
            onPressed: readyToConfirm ? _confirm : null,
          ),
        ),
      ),
      children: [
        WorkspaceHeroCard(
          eyebrow: 'Hồ sơ ký hợp đồng',
          title:
              WorkspaceData.firstValue(record, const [
                'customerName',
                'leadName',
                'fullName',
                'projectName',
                'contractName',
              ]).isEmpty
              ? 'Hợp đồng'
              : WorkspaceData.firstValue(record, const [
                  'customerName',
                  'leadName',
                  'fullName',
                  'projectName',
                  'contractName',
                ]),
          message: WorkspaceData.humanizeValue(
            WorkspaceData.firstValue(record, const [
              'contractValue',
              'plannedDate',
            ]),
          ),
          status: status.isEmpty ? null : status,
        ),
        const SizedBox(height: 12),
        if (_loading)
          const MetaLiftLoadingState()
        else if (_error != null && _record == null)
          MetaLiftNotice(
            title: 'Không tải được hợp đồng',
            message: _error!,
            kind: MetaLiftStatusKind.error,
          )
        else ...[
          if (record.isNotEmpty) WorkspaceRecordCard(data: record),
          const SizedBox(height: 12),
          _SigningStepCard(
            signedAt: _signedAt,
            photoUploaded: _photoId != null,
            isConfirmed: isConfirmed,
          ),
          const SizedBox(height: 12),
          MetaLiftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const MetaLiftSectionTitle('Ngày ký thực tế'),
                OutlinedButton.icon(
                  onPressed: _busy || isConfirmed ? null : _pickSignedAt,
                  icon: const Icon(Icons.event_outlined),
                  label: Text(
                    _signedAt == null
                        ? 'Chọn ngày và giờ ký'
                        : '${_signedAt!.day.toString().padLeft(2, '0')}/'
                              '${_signedAt!.month.toString().padLeft(2, '0')}/'
                              '${_signedAt!.year}  '
                              '${_signedAt!.hour.toString().padLeft(2, '0')}:'
                              '${_signedAt!.minute.toString().padLeft(2, '0')}',
                  ),
                ),
                const SizedBox(height: 16),
                const MetaLiftSectionTitle('Ảnh ký hợp đồng'),
                if (_photoBytes != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.memory(
                      _photoBytes!,
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  )
                else
                  Container(
                    height: 120,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: MetaLiftDesignTokens.surfaceLow,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: MetaLiftDesignTokens.border),
                    ),
                    child: const Icon(Icons.photo_camera_outlined, size: 34),
                  ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _busy || isConfirmed ? null : _capturePhoto,
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: Text(_photo == null ? 'Chụp ảnh ký' : 'Chụp lại ảnh'),
                ),
                if (_photo != null) ...[
                  const SizedBox(height: 8),
                  MetaLiftPrimaryButton(
                    label: _photoId == null ? 'Tải ảnh lên' : 'Tải ảnh khác',
                    icon: Icons.cloud_upload_outlined,
                    isBusy: _busy,
                    onPressed: isConfirmed ? null : _uploadPhoto,
                  ),
                ],
                if (_photoId != null) ...[
                  const SizedBox(height: 10),
                  const MetaLiftStatusBadge(
                    label: 'Ảnh đã được máy chủ lưu',
                    kind: MetaLiftStatusKind.success,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          const MetaLiftNotice(
            title: 'Tệp PDF',
            message: 'Backend hỗ trợ ảnh JPEG, PNG hoặc WebP cho nhật ký ký. Upload PDF chưa được hỗ trợ.',
            kind: MetaLiftStatusKind.warning,
            icon: Icons.picture_as_pdf_outlined,
          ),
          if (_notice != null) ...[
            const SizedBox(height: 10),
            MetaLiftNotice(title: 'Trạng thái', message: _notice!),
          ],
          if (_error != null) ...[
            const SizedBox(height: 10),
            MetaLiftNotice(
              title: 'Chưa hoàn tất',
              message: _error!,
              kind: MetaLiftStatusKind.error,
            ),
          ],
        ],
      ],
    );
  }
}

class _SigningStepCard extends StatelessWidget {
  const _SigningStepCard({
    required this.signedAt,
    required this.photoUploaded,
    required this.isConfirmed,
  });

  final DateTime? signedAt;
  final bool photoUploaded;
  final bool isConfirmed;

  @override
  Widget build(BuildContext context) => MetaLiftCard(
    padding: const EdgeInsets.all(13),
    child: Row(
      children: [
        _SigningStep(
          label: 'Thời điểm',
          complete: signedAt != null,
          current: signedAt == null,
        ),
        const Expanded(child: Divider()),
        _SigningStep(
          label: 'Ảnh',
          complete: photoUploaded,
          current: signedAt != null && !photoUploaded,
        ),
        const Expanded(child: Divider()),
        _SigningStep(
          label: 'Xác nhận',
          complete: isConfirmed,
          current: photoUploaded && !isConfirmed,
        ),
      ],
    ),
  );
}

class _SigningStep extends StatelessWidget {
  const _SigningStep({
    required this.label,
    required this.complete,
    required this.current,
  });

  final String label;
  final bool complete;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final color = complete || current
        ? MetaLiftDesignTokens.gold
        : MetaLiftDesignTokens.secondaryText;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          complete ? Icons.check_circle_rounded : Icons.circle_outlined,
          color: color,
          size: 20,
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// Bàn giao dự án dùng danh sách và yêu cầu bàn giao có thật.
