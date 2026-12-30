import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/sale/contract_confirmation/controller.dart';
import 'package:metalift_mobile/modules/shared/role_workspace_controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// Màn xác nhận ký hợp đồng thực tế với luồng 3 bước trực quan và xem ảnh Clear Glass.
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
          'Máy chủ chưa trả mã ảnh; chưa thể dùng để xác nhận ký.',
        );
      }
      if (mounted) {
        setState(() {
          _photoId = photoId;
          _notice = 'Ảnh bằng chứng đã được lưu trên hệ thống.';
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
        setState(() => _notice = 'Đã xác nhận ký hợp đồng thành công.');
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
    final theme = context.ml;
    final colors = theme.colors;
    final record = WorkspaceData.asMap(_record);
    final status = WorkspaceData.firstValue(record, const ['status']);
    final isConfirmed =
        status.toUpperCase() == 'CONFIRMED' || status.toUpperCase() == 'SIGNED';
    final readyToConfirm = _signedAt != null && _photoId != null && !_busy;
    final customerName = WorkspaceData.firstValue(record, const [
      'customerName',
      'leadName',
      'fullName',
      'projectName',
      'contractName',
    ]);

    return MlPageScaffold(
      title: 'Xác nhận ký hợp đồng',
      subtitle: 'Ghi nhận thời điểm ký thực tế và tải ảnh bằng chứng.',
      onRefresh: _load,
      stickyBottom: MlGlassSurface(
        variant: MlGlassVariant.text,
        borderRadius: MlShapes.pillRadius,
        padding: const EdgeInsets.all(6),
        child: MlButton(
          label: isConfirmed ? 'Đã xác nhận ký' : 'Xác nhận đã ký',
          icon: Icons.verified_outlined,
          isBusy: _busy,
          expand: true,
          onPressed: readyToConfirm && !isConfirmed ? _confirm : null,
        ),
      ),
      children: [
        MlHeroCard(
          eyebrow: 'Hồ sơ ký hợp đồng',
          title: customerName.isEmpty ? 'Hợp đồng' : customerName,
          subtitle: WorkspaceData.humanizeValue(
            WorkspaceData.firstValue(record, const [
              'contractValue',
              'plannedDate',
            ]),
          ),
          trailing: status.isEmpty
              ? null
              : MlStatusBadge(
                  label: WorkspaceData.humanizeValue(status),
                  kind: mlStatusKindFrom(status),
                ),
        ),
        const SizedBox(height: MlSpacing.md),
        if (_loading)
          const MlLoadingState(label: 'Đang tải hồ sơ ký…')
        else if (_error != null && _record == null)
          MlErrorState(message: _error!, onRetry: _load)
        else ...[
          _SigningStepCard(
            signedAt: _signedAt,
            photoUploaded: _photoId != null,
            isConfirmed: isConfirmed,
          ),
          if (record.isNotEmpty) ...[
            const SizedBox(height: MlSpacing.md),
            WorkspaceRecordCard(data: record),
          ],
          const SizedBox(height: MlSpacing.md),
          MlCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const MlSectionHeader('1. Ngày và giờ ký thực tế'),
                MlButton(
                  label: _signedAt == null
                      ? 'Chọn ngày và giờ ký'
                      : '${_signedAt!.day.toString().padLeft(2, '0')}/'
                            '${_signedAt!.month.toString().padLeft(2, '0')}/'
                            '${_signedAt!.year} • '
                            '${_signedAt!.hour.toString().padLeft(2, '0')}:'
                            '${_signedAt!.minute.toString().padLeft(2, '0')}',
                  icon: Icons.event_outlined,
                  variant: MlButtonVariant.secondary,
                  onPressed: _busy || isConfirmed ? null : _pickSignedAt,
                ),
                const SizedBox(height: MlSpacing.xl),
                const MlSectionHeader('2. Ảnh bằng chứng ký hợp đồng'),
                if (_photoBytes != null)
                  GestureDetector(
                    onTap: () => showMlPhotoLightbox(
                      context: context,
                      title: 'Ảnh ký hợp đồng',
                      bytes: _photoBytes,
                    ),
                    child: ClipRRect(
                      borderRadius: MlShapes.cardRadius,
                      child: Stack(
                        children: [
                          Image.memory(
                            _photoBytes!,
                            height: 190,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                          Positioned(
                            right: 10,
                            bottom: 10,
                            child: MlIconChip(
                              icon: Icons.zoom_in_rounded,
                              tooltip: 'Phóng to ảnh',
                              clearOverMedia: true,
                              onPressed: () => showMlPhotoLightbox(
                                context: context,
                                title: 'Ảnh ký hợp đồng',
                                bytes: _photoBytes,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  Container(
                    height: 120,
                    decoration: BoxDecoration(
                      color: colors.surfaceSecondary,
                      borderRadius: MlShapes.cardRadius,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.photo_camera_outlined,
                          size: 32,
                          color: colors.secondaryLabel,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Hỗ trợ ảnh JPEG, PNG hoặc WebP',
                          style: theme.typography.caption1.copyWith(
                            color: colors.secondaryLabel,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: MlSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: MlButton(
                        label: _photo == null ? 'Chụp ảnh ký' : 'Chụp lại',
                        icon: Icons.camera_alt_outlined,
                        variant: MlButtonVariant.secondary,
                        onPressed: _busy || isConfirmed ? null : _capturePhoto,
                      ),
                    ),
                    if (_photo != null) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: MlButton(
                          label: _photoId == null ? 'Tải ảnh lên' : 'Tải lại',
                          icon: Icons.cloud_upload_outlined,
                          isBusy: _busy,
                          onPressed: isConfirmed ? null : _uploadPhoto,
                        ),
                      ),
                    ],
                  ],
                ),
                if (_photoId != null) ...[
                  const SizedBox(height: MlSpacing.md),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: MlStatusBadge(
                      label: 'Ảnh đã lưu trên máy chủ',
                      kind: MlStatusKind.success,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (_notice != null) ...[
            const SizedBox(height: MlSpacing.md),
            MlBanner(message: _notice!, kind: MlStatusKind.success),
          ],
          if (_error != null) ...[
            const SizedBox(height: MlSpacing.md),
            MlBanner(message: _error!, kind: MlStatusKind.error),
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
  Widget build(BuildContext context) {
    final colors = context.ml.colors;
    return MlCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          _StepDot(
            label: 'Thời điểm',
            complete: signedAt != null,
            current: signedAt == null,
          ),
          Expanded(
            child: Container(
              height: 1,
              margin: const EdgeInsets.symmetric(horizontal: 6),
              color: colors.separator,
            ),
          ),
          _StepDot(
            label: 'Ảnh ký',
            complete: photoUploaded,
            current: signedAt != null && !photoUploaded,
          ),
          Expanded(
            child: Container(
              height: 1,
              margin: const EdgeInsets.symmetric(horizontal: 6),
              color: colors.separator,
            ),
          ),
          _StepDot(
            label: 'Xác nhận',
            complete: isConfirmed,
            current: photoUploaded && !isConfirmed,
          ),
        ],
      ),
    );
  }
}

class _StepDot extends StatelessWidget {
  const _StepDot({
    required this.label,
    required this.complete,
    required this.current,
  });

  final String label;
  final bool complete;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final color = complete
        ? colors.success
        : current
        ? colors.accent
        : colors.tertiaryLabel;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          complete
              ? Icons.check_circle_rounded
              : current
              ? Icons.radio_button_checked_rounded
              : Icons.radio_button_unchecked_rounded,
          color: color,
          size: 20,
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: theme.typography.caption2Emphasized.copyWith(color: color),
        ),
      ],
    );
  }
}
