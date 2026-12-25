import 'dart:async';
import 'dart:convert';
import 'dart:io';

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
  DateTime _signedAt = DateTime.now();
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
        setState(() {
          _photo = photo;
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
      final size = await File(photo.path).length();
      if (size == 0 || size > 10 * 1024 * 1024) {
        throw const WorkspaceApiException(
          'Ảnh phải có dữ liệu và không vượt quá 10 MiB.',
        );
      }
      final response = await widget.controller.submit(
        'sale.signing.photo',
        pathParameters: {'recordId': widget.recordId},
        data: FormData.fromMap({
          'file': await MultipartFile.fromFile(photo.path),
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
      initialDate: _signedAt,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_signedAt),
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
          'signedAt': _signedAt.toUtc().toIso8601String(),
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
  Widget build(BuildContext context) => MetaLiftPage(
    title: 'Xác nhận ký hợp đồng',
    subtitle: 'Nhật ký ký ${widget.recordId}',
    children: [
      const WorkspaceScreenIdBadge(screenId: 'S05'),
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
        if (_record is Map)
          WorkspaceRecordCard(data: Map<String, Object?>.from(_record as Map)),
        const SizedBox(height: 12),
        MetaLiftCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const MetaLiftSectionTitle('Ngày ký thực tế'),
              OutlinedButton.icon(
                onPressed: _pickSignedAt,
                icon: const Icon(Icons.event_outlined),
                label: Text(
                  '${_signedAt.day.toString().padLeft(2, '0')}/'
                  '${_signedAt.month.toString().padLeft(2, '0')}/'
                  '${_signedAt.year}  '
                  '${_signedAt.hour.toString().padLeft(2, '0')}:'
                  '${_signedAt.minute.toString().padLeft(2, '0')}',
                ),
              ),
              const SizedBox(height: 16),
              const MetaLiftSectionTitle('Ảnh ký hợp đồng'),
              if (_photo != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.file(
                    File(_photo!.path),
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
                onPressed: _busy ? null : _capturePhoto,
                icon: const Icon(Icons.camera_alt_outlined),
                label: Text(_photo == null ? 'Chụp ảnh ký' : 'Chụp lại ảnh'),
              ),
              if (_photo != null) ...[
                const SizedBox(height: 8),
                MetaLiftPrimaryButton(
                  label: _photoId == null ? 'Tải ảnh lên' : 'Tải ảnh khác',
                  icon: Icons.cloud_upload_outlined,
                  isBusy: _busy,
                  onPressed: _uploadPhoto,
                ),
              ],
              if (_photoId != null) ...[
                const SizedBox(height: 10),
                MetaLiftStatusBadge(
                  label: 'Đã tải ảnh • $_photoId',
                  kind: MetaLiftStatusKind.success,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        const MetaLiftNotice(
          title: 'Tệp PDF',
          message: 'Backend hiện chỉ hỗ trợ upload ảnh JPEG, PNG hoặc WebP cho nhật ký ký. Chưa có endpoint PDF.',
          kind: MetaLiftStatusKind.warning,
          icon: Icons.picture_as_pdf_outlined,
        ),
        const SizedBox(height: 14),
        MetaLiftPrimaryButton(
          label: 'Xác nhận đã ký',
          icon: Icons.verified_outlined,
          isBusy: _busy,
          onPressed: _confirm,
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

/// Bàn giao dự án dùng danh sách và yêu cầu bàn giao có thật.
