import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/engineer/maintenance_execution/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';

/// Thực hiện check-in, checklist BM-11, 5 ảnh hiện trạng và chữ ký 2 bên chuẩn Apple Liquid Glass.
class EngineerMaintenanceExecutionScreen extends StatefulWidget {
  const EngineerMaintenanceExecutionScreen({
    required this.controller,
    required this.scheduleId,
    super.key,
  });

  final EngineerMaintenanceExecutionController controller;
  final String scheduleId;

  @override
  State<EngineerMaintenanceExecutionScreen> createState() =>
      _EngineerMaintenanceExecutionScreenState();
}

class _EngineerMaintenanceExecutionScreenState
    extends State<EngineerMaintenanceExecutionScreen> {
  final _notes = TextEditingController();
  final _reason = TextEditingController(text: 'Có mặt tại công trình');
  final _homeownerName = TextEditingController();
  final _picker = ImagePicker();
  final _checked = <String>{};
  final _photos = <String, XFile>{};
  final _uploadedPhotos = <String, String>{};
  final _homeownerPadKey = GlobalKey<_SignaturePadState>();
  final _technicianPadKey = GlobalKey<_SignaturePadState>();
  Map<String, Object?> _data = const {};
  Position? _position;
  XFile? _checkinPhoto;
  XFile? _homeownerSignaturePhoto;
  XFile? _technicianSignaturePhoto;
  String? _notice;
  bool _noticeIsError = false;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _notes.dispose();
    _reason.dispose();
    _homeownerName.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final response = await widget.controller.read(
        'engineer.service.schedule.detail',
        pathParameters: {'serviceScheduleId': widget.scheduleId},
      );
      if (mounted) setState(() => _data = WorkspaceData.asMap(response));
    } catch (error) {
      if (mounted) {
        setState(() {
          _notice = error.toString();
          _noticeIsError = true;
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<Position?> _getPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) return null;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return null;
    }
    return Geolocator.getCurrentPosition();
  }

  Future<void> _captureCheckinPhoto() async {
    try {
      final image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 78,
        maxWidth: 1600,
      );
      if (mounted && image != null) setState(() => _checkinPhoto = image);
    } catch (error) {
      if (mounted) {
        setState(() {
          _notice = 'Không mở được camera: $error';
          _noticeIsError = true;
        });
      }
    }
  }

  Future<void> _captureMaintenancePhoto(String key) async {
    try {
      final image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 78,
        maxWidth: 1600,
      );
      if (mounted && image != null) {
        setState(() {
          _photos[key] = image;
          _uploadedPhotos.remove(key);
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _notice = 'Không mở được camera: $error';
          _noticeIsError = true;
        });
      }
    }
  }

  Future<void> _captureSignaturePhoto({required bool homeowner}) async {
    try {
      final image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 88,
        maxWidth: 1800,
      );
      if (image != null && mounted) {
        setState(() {
          if (homeowner) {
            _homeownerSignaturePhoto = image;
          } else {
            _technicianSignaturePhoto = image;
          }
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _notice = 'Không mở được camera: $error';
          _noticeIsError = true;
        });
      }
    }
  }

  Future<void> _checkIn() async {
    setState(() {
      _saving = true;
      _notice = null;
      _noticeIsError = false;
    });
    try {
      final position = _position ?? await _getPosition();
      _position = position;
      final form = <String, Object?>{
        'latitude': position?.latitude,
        'longitude': position?.longitude,
        'accuracy': position?.accuracy,
        'reason': _reason.text.trim(),
      };
      if (_checkinPhoto case final photo?) {
        form['photo'] = MultipartFile.fromBytes(
          await photo.readAsBytes(),
          filename: 'maintenance-checkin${_extension(photo.name)}',
        );
      }
      final response = await widget.controller.submit(
        'engineer.service.checkin',
        pathParameters: {'serviceScheduleId': widget.scheduleId},
        data: FormData.fromMap(form),
      );
      final status = WorkspaceData.firstValue(
        WorkspaceData.asMap(response),
        const ['status'],
      );
      if (mounted) {
        setState(() {
          _data = {..._data, 'checkinStatus': status};
          _notice = status == 'APPROVED'
              ? 'Check-in được xác nhận tại công trình.'
              : 'Check-in đang chờ Admin duyệt ảnh và lý do.';
          _noticeIsError = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _notice = _checkinPhoto == null
              ? '$error\nNếu GPS không đạt yêu cầu, chụp ảnh công trình và nhập lý do rồi gửi lại.'
              : error.toString();
          _noticeIsError = true;
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<String> _uploadEvidence({
    required Uint8List bytes,
    required String filename,
    required String evidenceType,
  }) async {
    final siteId = WorkspaceData.firstValue(_data, const ['siteId']);
    if (siteId.isEmpty) throw StateError('Lịch bảo trì thiếu mã công trình.');
    final response = await widget.controller.submit(
      'workflow.evidence.upload',
      pathParameters: {'siteId': siteId},
      idempotent: false,
      data: FormData.fromMap({
        'evidenceType': evidenceType,
        'file': MultipartFile.fromBytes(bytes, filename: filename),
      }),
    );
    final mediaRef = WorkspaceData.firstValue(
      WorkspaceData.asMap(response),
      const ['mediaRef'],
    );
    if (mediaRef.isEmpty) throw StateError('Máy chủ không trả mã bằng chứng.');
    return mediaRef;
  }

  Future<void> _complete() async {
    final template = WorkspaceData.asMap(_data['maintenanceTemplate']);
    final templateId = WorkspaceData.firstValue(template, const ['templateId']);
    final items = template['items'] is List
        ? (template['items'] as List).whereType<String>().toList()
        : const <String>[];
    if (templateId.isEmpty || items.isEmpty) {
      setState(() {
        _notice = 'Chưa có mẫu BM-11 đang hiệu lực cho loại thang này.';
        _noticeIsError = true;
      });
      return;
    }
    if (_checked.length != items.length ||
        _homeownerName.text.trim().isEmpty ||
        _photos.length != _photoNames.length) {
      setState(() {
        _notice =
            'Hoàn thành đủ checklist, nhập tên người đại diện và chụp đủ 5 ảnh hiện trạng.';
        _noticeIsError = true;
      });
      return;
    }
    final homeownerSignature = await _homeownerPadKey.currentState?.exportPng();
    final technicianSignature = await _technicianPadKey.currentState
        ?.exportPng();
    if ((homeownerSignature == null && _homeownerSignaturePhoto == null) ||
        (technicianSignature == null && _technicianSignaturePhoto == null)) {
      setState(() {
        _notice =
            'Mỗi người cần ký trực tiếp trên màn hình hoặc chụp chữ ký trên phiếu giấy.';
        _noticeIsError = true;
      });
      return;
    }
    setState(() {
      _saving = true;
      _notice = null;
      _noticeIsError = false;
    });
    try {
      final homeownerRef = homeownerSignature != null
          ? await _uploadEvidence(
              bytes: homeownerSignature,
              filename: 'chu-ky-chu-nha.png',
              evidenceType: 'SIGNATURE',
            )
          : await _uploadEvidence(
              bytes: await _homeownerSignaturePhoto!.readAsBytes(),
              filename:
                  'chu-ky-chu-nha${_extension(_homeownerSignaturePhoto!.name)}',
              evidenceType: 'SIGNATURE',
            );
      final technicianRef = technicianSignature != null
          ? await _uploadEvidence(
              bytes: technicianSignature,
              filename: 'chu-ky-ky-thuat.png',
              evidenceType: 'SIGNATURE',
            )
          : await _uploadEvidence(
              bytes: await _technicianSignaturePhoto!.readAsBytes(),
              filename:
                  'chu-ky-ky-thuat${_extension(_technicianSignaturePhoto!.name)}',
              evidenceType: 'SIGNATURE',
            );
      for (final key in _photoNames.keys) {
        if (_uploadedPhotos.containsKey(key)) continue;
        final photo = _photos[key]!;
        _uploadedPhotos[key] = await _uploadEvidence(
          bytes: await photo.readAsBytes(),
          filename: '$key${_extension(photo.name)}',
          evidenceType: 'PHOTO',
        );
      }
      final response = await widget.controller.submit(
        'engineer.service.complete',
        pathParameters: {'serviceScheduleId': widget.scheduleId},
        data: {
          'notes': _notes.text.trim().isEmpty
              ? 'Hoàn tất checklist BM-11.'
              : _notes.text.trim(),
          'templateId': templateId,
          'checklist': [
            for (final item in items)
              {'item': item, 'completed': true, 'notes': ''},
          ],
          'homeownerName': _homeownerName.text.trim(),
          'homeownerSignatureRef': homeownerRef,
          'technicianSignatureRef': technicianRef,
          'photos': _uploadedPhotos,
        },
      );
      final nextDate = WorkspaceData.firstValue(
        WorkspaceData.asMap(response),
        const ['nextScheduledAt'],
      );
      if (mounted) {
        setState(() {
          _data = {..._data, 'status': 'COMPLETED'};
          _notice = 'Đã lưu BM-11 và tạo lịch kỳ tiếp theo: $nextDate.';
          _noticeIsError = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _notice = error.toString();
          _noticeIsError = true;
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _reschedule() async {
    final tomorrow = DateUtils.dateOnly(
      DateTime.now(),
    ).add(const Duration(days: 1));
    final selected = await showDatePicker(
      context: context,
      initialDate: tomorrow,
      firstDate: tomorrow,
      lastDate: DateTime.now().add(const Duration(days: 730)),
      helpText: 'Chọn ngày bảo trì mới',
    );
    if (selected == null || !mounted) return;
    final reasonController = TextEditingController();
    final reason = await showMlGlassSheet<String>(
      context: context,
      title: 'Lý do đổi lịch bảo trì',
      subtitle: 'Ngày mới dự kiến: ${_dateOnly(selected)}',
      builder: (sheetContext) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MlTextField(
            controller: reasonController,
            label: 'Lý do đổi lịch *',
            hint: 'Nhập tối thiểu 10 ký tự để lưu lịch sử thay đổi.',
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
                  onPressed: () => Navigator.pop(sheetContext),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: MlButton(
                  label: 'Lưu lịch mới',
                  icon: Icons.check_rounded,
                  onPressed: () =>
                      Navigator.pop(sheetContext, reasonController.text.trim()),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    reasonController.dispose();
    if (!mounted || reason == null) return;
    if (reason.length < 10) {
      setState(() {
        _notice = 'Lý do đổi lịch cần ít nhất 10 ký tự.';
        _noticeIsError = true;
      });
      return;
    }
    setState(() {
      _saving = true;
      _notice = null;
      _noticeIsError = false;
    });
    try {
      await widget.controller.submit(
        'engineer.service.reschedule',
        pathParameters: {'serviceScheduleId': widget.scheduleId},
        data: {'scheduledAt': _dateOnly(selected), 'reason': reason},
      );
      await _load();
      if (mounted) {
        setState(() {
          _notice = 'Đã lưu ngày hẹn mới và lý do đổi lịch.';
          _noticeIsError = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _notice = error.toString();
          _noticeIsError = true;
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final checkin = WorkspaceData.firstValue(_data, const ['checkinStatus']);
    final status = WorkspaceData.firstValue(_data, const ['status']);
    final owner = WorkspaceData.asMap(_data['owner']);
    final template = WorkspaceData.asMap(_data['maintenanceTemplate']);
    final templateId = WorkspaceData.firstValue(template, const ['templateId']);
    final items = template['items'] is List
        ? (template['items'] as List).whereType<String>().toList()
        : const <String>[];
    final active = status != 'COMPLETED';
    final address = WorkspaceData.firstValue(_data, const ['siteAddress']);
    final showBm11Form = checkin == 'APPROVED' && active && items.isNotEmpty;

    return MlPageScaffold(
      title: 'Thực hiện bảo trì',
      subtitle: templateId.isEmpty
          ? 'Biểu mẫu bảo trì định kỳ BM-11'
          : 'Biểu mẫu BM-11 • v${WorkspaceData.firstValue(template, const ['version'])}',
      onRefresh: _load,
      stickyBottom: showBm11Form
          ? MlGlassSurface(
              variant: MlGlassVariant.text,
              borderRadius: MlShapes.pillRadius,
              padding: const EdgeInsets.all(6),
              child: MlButton(
                label: 'Lưu phiếu BM-11 & tạo lịch tiếp',
                icon: Icons.task_alt_rounded,
                isBusy: _saving,
                expand: true,
                onPressed: _complete,
              ),
            )
          : null,
      children: [
        if (_loading)
          const MlLoadingState(label: 'Đang tải phiếu bảo trì BM-11…')
        else ...[
          MlHeroCard(
            eyebrow: 'Phiếu bảo trì BM-11',
            title: address.isEmpty ? 'Công trình bảo trì' : address,
            subtitle: [
              if (WorkspaceData.firstValue(owner, const [
                'displayName',
              ]).isNotEmpty)
                'Khách: ${WorkspaceData.firstValue(owner, const ['displayName'])}',
              if (WorkspaceData.firstValue(owner, const ['phone']).isNotEmpty)
                WorkspaceData.firstValue(owner, const ['phone']),
              if (WorkspaceData.firstValue(_data, const [
                'serviceDate',
              ]).isNotEmpty)
                'Ngày hẹn: ${WorkspaceData.firstValue(_data, const ['serviceDate'])}',
            ].join(' • '),
            trailing: MlStatusBadge(
              label: status == 'COMPLETED'
                  ? 'Hoàn tất'
                  : checkin == 'APPROVED'
                  ? 'Đã check-in'
                  : checkin == 'PENDING'
                  ? 'Chờ duyệt'
                  : 'Chưa check-in',
              kind: status == 'COMPLETED' || checkin == 'APPROVED'
                  ? MlStatusKind.success
                  : checkin == 'PENDING'
                  ? MlStatusKind.warning
                  : MlStatusKind.info,
            ),
          ),
          if (_notice != null) ...[
            const SizedBox(height: MlSpacing.md),
            MlBanner(
              message: _notice!,
              kind: _noticeIsError ? MlStatusKind.error : MlStatusKind.success,
            ),
          ],
          const SizedBox(height: MlSpacing.lg),
          if (active && checkin != 'APPROVED' && checkin != 'PENDING') ...[
            const MlSectionHeader('1. Check-in tại công trình'),
            MlCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MlTextField(
                    controller: _reason,
                    label: 'Ghi chú / lý do nếu GPS yếu',
                    minLines: 2,
                    maxLines: 3,
                  ),
                  const SizedBox(height: MlSpacing.md),
                  if (_checkinPhoto != null) ...[
                    ClipRRect(
                      borderRadius: MlShapes.cardRadius,
                      child: XFilePhotoPreview(
                        file: _checkinPhoto!,
                        height: 170,
                      ),
                    ),
                    const SizedBox(height: MlSpacing.sm),
                  ],
                  MlButton(
                    label: _checkinPhoto == null
                        ? 'Chụp ảnh check-in'
                        : 'Chụp lại ảnh check-in',
                    icon: Icons.photo_camera_outlined,
                    variant: MlButtonVariant.secondary,
                    onPressed: _saving ? null : _captureCheckinPhoto,
                  ),
                  const SizedBox(height: MlSpacing.md),
                  MlButton(
                    label: 'Check-in tại công trình',
                    icon: Icons.my_location_rounded,
                    isBusy: _saving,
                    onPressed: _checkIn,
                  ),
                  const SizedBox(height: MlSpacing.sm),
                  MlButton(
                    label: 'Đổi ngày hẹn và ghi lý do',
                    icon: Icons.event_repeat_rounded,
                    variant: MlButtonVariant.ghost,
                    onPressed: _saving ? null : _reschedule,
                  ),
                ],
              ),
            ),
          ],
          if (checkin == 'PENDING')
            const MlBanner(
              title: 'Đang chờ phê duyệt check-in',
              message:
                  'Check-in đang chờ Admin xác minh ảnh và lý do trước khi thực hiện phiếu BM-11.',
              kind: MlStatusKind.warning,
            ),
          if (checkin == 'APPROVED' && active) ...[
            if (items.isEmpty)
              const MlBanner(
                title: 'Chưa có mẫu BM-11 hiệu lực',
                message:
                    'Cần Trưởng phòng Kỹ thuật phê duyệt mẫu BM-11 cho loại thang này trước khi thực hiện.',
                kind: MlStatusKind.warning,
              )
            else ...[
              MlSectionHeader(
                'Checklist bảo trì',
                trailingText: '${_checked.length} / ${items.length} hạng mục',
              ),
              MlCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    MlStepProgressBar(
                      progress: _checked.length / items.length,
                      label: 'Tiến độ kiểm tra BM-11',
                      trailingLabel:
                          '${(_checked.length * 100 / items.length).round()}%',
                    ),
                    const SizedBox(height: MlSpacing.md),
                    for (final item in items)
                      MlChecklistTile(
                        title: item,
                        checked: _checked.contains(item),
                        enabled: !_saving,
                        onChanged: (value) => setState(() {
                          if (value) {
                            _checked.add(item);
                          } else {
                            _checked.remove(item);
                          }
                        }),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: MlSpacing.xl),
              MlSectionHeader(
                'Ảnh hiện trạng bắt buộc',
                trailingText: '${_photos.length} / ${_photoNames.length} ảnh',
              ),
              LayoutBuilder(
                builder: (context, constraints) {
                  final twoCol = constraints.maxWidth >= 320;
                  final tileWidth = twoCol
                      ? (constraints.maxWidth - MlSpacing.sm) / 2
                      : constraints.maxWidth;
                  return Wrap(
                    spacing: MlSpacing.sm,
                    runSpacing: MlSpacing.sm,
                    children: [
                      for (final entry in _photoNames.entries)
                        SizedBox(
                          width: tileWidth,
                          child: _MaintenancePhotoField(
                            label: entry.value,
                            photo: _photos[entry.key],
                            onCapture: _saving
                                ? null
                                : () => _captureMaintenancePhoto(entry.key),
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: MlSpacing.xl),
              const MlSectionHeader('Ghi chú & Xác nhận ký hai bên'),
              MlCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    MlTextField(
                      controller: _notes,
                      label: 'Phát sinh hoặc ghi chú bảo trì',
                      minLines: 2,
                      maxLines: 4,
                    ),
                    const SizedBox(height: MlSpacing.md),
                    MlTextField(
                      controller: _homeownerName,
                      label: 'Họ tên chủ nhà hoặc người đại diện ký *',
                    ),
                    const SizedBox(height: MlSpacing.lg),
                    _SignaturePad(
                      key: _homeownerPadKey,
                      title: 'Chủ nhà hoặc người đại diện ký',
                    ),
                    const SizedBox(height: MlSpacing.sm),
                    MlButton(
                      label: _homeownerSignaturePhoto == null
                          ? 'Chụp chữ ký giấy của chủ nhà'
                          : 'Chụp lại chữ ký của chủ nhà',
                      icon: Icons.photo_camera_outlined,
                      variant: MlButtonVariant.secondary,
                      size: MlButtonSize.compact,
                      onPressed: _saving
                          ? null
                          : () => _captureSignaturePhoto(homeowner: true),
                    ),
                    const SizedBox(height: MlSpacing.lg),
                    _SignaturePad(
                      key: _technicianPadKey,
                      title: 'Người bảo trì ký',
                    ),
                    const SizedBox(height: MlSpacing.sm),
                    MlButton(
                      label: _technicianSignaturePhoto == null
                          ? 'Chụp chữ ký giấy người bảo trì'
                          : 'Chụp lại chữ ký người bảo trì',
                      icon: Icons.photo_camera_outlined,
                      variant: MlButtonVariant.secondary,
                      size: MlButtonSize.compact,
                      onPressed: _saving
                          ? null
                          : () => _captureSignaturePhoto(homeowner: false),
                    ),
                  ],
                ),
              ),
            ],
          ],
          if (status == 'COMPLETED')
            const MlBanner(
              title: 'Đã hoàn tất bảo trì',
              message:
                  'Phiếu BM-11 đã được lưu và lịch bảo trì định kỳ tiếp theo đã được hệ thống tạo tự động.',
              kind: MlStatusKind.success,
              icon: Icons.check_circle_outline_rounded,
            ),
        ],
      ],
    );
  }

  String _extension(String path) => path.contains('.')
      ? path.substring(path.lastIndexOf('.')).toLowerCase()
      : '.jpg';

  String _dateOnly(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
}

class _MaintenancePhotoField extends StatelessWidget {
  const _MaintenancePhotoField({
    required this.label,
    required this.photo,
    required this.onCapture,
  });

  final String label;
  final XFile? photo;
  final VoidCallback? onCapture;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    return MlCard(
      padding: const EdgeInsets.all(10),
      onTap: onCapture,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.footnoteEmphasized.copyWith(
                    color: colors.label,
                  ),
                ),
              ),
              Icon(
                photo != null
                    ? Icons.check_circle_rounded
                    : Icons.photo_camera_outlined,
                size: 16,
                color: photo != null ? colors.success : colors.accent,
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (photo != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: XFilePhotoPreview(file: photo!, height: 105),
            )
          else
            Container(
              height: 105,
              decoration: BoxDecoration(
                color: colors.surfaceSecondary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.add_a_photo_outlined,
                    size: 24,
                    color: colors.secondaryLabel,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Chụp ảnh',
                    style: theme.typography.caption2.copyWith(
                      color: colors.secondaryLabel,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Đọc ảnh đã chọn bằng bytes để preview hoạt động trên Web và mobile.
class XFilePhotoPreview extends StatelessWidget {
  XFilePhotoPreview({required XFile file, required this.height, super.key})
    : _bytes = file.readAsBytes();

  final Future<Uint8List> _bytes;
  final double height;

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List>(
    future: _bytes,
    builder: (context, snapshot) {
      if (!snapshot.hasData) {
        return SizedBox(
          height: height,
          child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
        );
      }
      return Image.memory(
        snapshot.data!,
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
      );
    },
  );
}

class _SignaturePad extends StatefulWidget {
  const _SignaturePad({required this.title, super.key});

  final String title;

  @override
  State<_SignaturePad> createState() => _SignaturePadState();
}

class _SignaturePadState extends State<_SignaturePad> {
  final _boundaryKey = GlobalKey();
  final _points = <Offset?>[];

  Future<Uint8List?> exportPng() async {
    if (_points.whereType<Offset>().isEmpty) return null;
    final render = _boundaryKey.currentContext?.findRenderObject();
    if (render is! RenderRepaintBoundary) return null;
    final image = await render.toImage(pixelRatio: 2);
    try {
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      return bytes?.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  void clear() => setState(_points.clear);

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.title,
                style: theme.typography.footnoteEmphasized.copyWith(
                  color: colors.label,
                ),
              ),
            ),
            MlButton(
              label: 'Xóa chữ ký',
              variant: MlButtonVariant.ghost,
              size: MlButtonSize.compact,
              onPressed: clear,
            ),
          ],
        ),
        const SizedBox(height: 6),
        RepaintBoundary(
          key: _boundaryKey,
          child: GestureDetector(
            onPanStart: (details) =>
                setState(() => _points.add(details.localPosition)),
            onPanUpdate: (details) =>
                setState(() => _points.add(details.localPosition)),
            onPanEnd: (_) => setState(() => _points.add(null)),
            child: Container(
              height: 150,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: colors.opaqueSeparator),
                borderRadius: MlShapes.cardRadius,
              ),
              child: CustomPaint(painter: _SignaturePainter(List.of(_points))),
            ),
          ),
        ),
      ],
    );
  }
}

class _SignaturePainter extends CustomPainter {
  const _SignaturePainter(this.points);

  final List<Offset?> points;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    for (var index = 0; index < points.length - 1; index++) {
      final start = points[index];
      final end = points[index + 1];
      if (start != null && end != null) canvas.drawLine(start, end, paint);
    }
  }

  @override
  bool shouldRepaint(_SignaturePainter oldDelegate) => true;
}

const _photoNames = <String, String>{
  'machineRoom': 'Phòng máy',
  'carTop': 'Nóc thang',
  'pit': 'Hố pit',
  'doors': 'Cửa tầng',
  'cabin': 'Cabin',
};
