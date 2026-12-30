import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:metalift_mobile/modules/engineer/maintenance_execution/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';

/// Thực hiện check-in, hoàn tất checklist BM-11 đã được TP Kỹ thuật duyệt.
class EngineerMaintenanceExecutionScreen extends StatefulWidget {
  /// Tạo màn thao tác cho một lịch bảo trì đã phân công.
  const EngineerMaintenanceExecutionScreen({
    required this.controller,
    required this.scheduleId,
    super.key,
  });

  /// Controller chỉ cho phép các lệnh bảo trì và tải minh chứng cần thiết.
  final EngineerMaintenanceExecutionController controller;

  /// ID của lịch bảo trì đang thao tác.
  final String scheduleId;

  @override
  State<EngineerMaintenanceExecutionScreen> createState() =>
      _EngineerMaintenanceExecutionScreenState();
}

/// Quản lý trạng thái check-in, checklist, chữ ký và ảnh của BM-11.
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
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _notes.dispose();
    _reason.dispose();
    _homeownerName.dispose();
    super.dispose();
  }

  /// Tải thông tin lịch cùng mẫu BM-11 đang hiệu lực theo loại thang.
  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final response = await widget.controller.read(
        'engineer.service.schedule.detail',
        pathParameters: {'serviceScheduleId': widget.scheduleId},
      );
      if (mounted) setState(() => _data = WorkspaceData.asMap(response));
    } catch (error) {
      if (mounted) setState(() => _notice = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Lấy vị trí hiện tại, hoặc trả null để check-in bằng ảnh và lý do.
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

  /// Chụp một ảnh làm căn cứ check-in khi GPS không đủ điều kiện.
  Future<void> _captureCheckinPhoto() async {
    try {
      final image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 78,
        maxWidth: 1600,
      );
      if (mounted && image != null) setState(() => _checkinPhoto = image);
    } catch (error) {
      if (mounted) setState(() => _notice = 'Không mở được camera: $error');
    }
  }

  /// Chụp ảnh đúng vị trí được yêu cầu trong BM-11.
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
      if (mounted) setState(() => _notice = 'Không mở được camera: $error');
    }
  }

  /// Chụp chữ ký trên phiếu giấy khi người ký không ký trực tiếp trên màn hình.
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
      if (mounted) setState(() => _notice = 'Không mở được camera: $error');
    }
  }

  /// Gửi check-in và giữ nguyên yêu cầu duyệt khi không xác nhận được GPS.
  Future<void> _checkIn() async {
    setState(() {
      _saving = true;
      _notice = null;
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
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _notice = _checkinPhoto == null
              ? '$error\nNếu GPS không đạt yêu cầu, chụp ảnh công trình và nhập lý do rồi gửi lại.'
              : error.toString();
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Tải một file riêng vào kho evidence và nhận mediaRef từ backend.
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

  /// Tải đủ năm ảnh và hai chữ ký trước khi gửi phiếu BM-11.
  Future<void> _complete() async {
    final template = WorkspaceData.asMap(_data['maintenanceTemplate']);
    final templateId = WorkspaceData.firstValue(template, const ['templateId']);
    final items = template['items'] is List
        ? (template['items'] as List).whereType<String>().toList()
        : const <String>[];
    if (templateId.isEmpty || items.isEmpty) {
      setState(
        () => _notice = 'Chưa có mẫu BM-11 đang hiệu lực cho loại thang này.',
      );
      return;
    }
    if (_checked.length != items.length ||
        _homeownerName.text.trim().isEmpty ||
        _photos.length != _photoNames.length) {
      setState(
        () => _notice = 'Hoàn thành đủ checklist, nhập tên người đại diện và chụp đủ năm ảnh.',
      );
      return;
    }
    final homeownerSignature = await _homeownerPadKey.currentState?.exportPng();
    final technicianSignature = await _technicianPadKey.currentState
        ?.exportPng();
    if ((homeownerSignature == null && _homeownerSignaturePhoto == null) ||
        (technicianSignature == null && _technicianSignaturePhoto == null)) {
      setState(
        () => _notice =
            'Mỗi người cần ký trên màn hình hoặc chụp chữ ký trên phiếu giấy.',
      );
      return;
    }
    setState(() {
      _saving = true;
      _notice = null;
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
          'performedAt': DateTime.now().toUtc().toIso8601String(),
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
        });
      }
    } catch (error) {
      if (mounted) setState(() => _notice = error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Đổi lịch trước check-in và lưu lý do cùng lịch sử trên backend.
  Future<void> _reschedule() async {
    final tomorrow = DateUtils.dateOnly(DateTime.now())
        .add(const Duration(days: 1));
    final selected = await showDatePicker(
      context: context,
      initialDate: tomorrow,
      firstDate: tomorrow,
      lastDate: DateTime.now().add(const Duration(days: 730)),
      helpText: 'Chọn ngày bảo trì mới',
    );
    if (selected == null || !mounted) return;
    final reasonController = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Lý do đổi lịch'),
        content: TextField(
          controller: reasonController,
          minLines: 2,
          maxLines: 4,
          decoration: const InputDecoration(
            hintText: 'Nhập lý do để lưu cùng lịch sử thay đổi',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, reasonController.text.trim()),
            child: const Text('Lưu lịch mới'),
          ),
        ],
      ),
    );
    reasonController.dispose();
    if (!mounted || reason == null) return;
    if (reason.length < 10) {
      setState(() => _notice = 'Lý do đổi lịch cần ít nhất 10 ký tự.');
      return;
    }
    setState(() {
      _saving = true;
      _notice = null;
    });
    try {
      await widget.controller.submit(
        'engineer.service.reschedule',
        pathParameters: {'serviceScheduleId': widget.scheduleId},
        data: {'scheduledAt': _dateOnly(selected), 'reason': reason},
      );
      await _load();
      if (mounted) {
        setState(() => _notice = 'Đã lưu ngày hẹn mới và lý do đổi lịch.');
      }
    } catch (error) {
      if (mounted) setState(() => _notice = error.toString());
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
    return Scaffold(
      appBar: AppBar(title: const Text('Thực hiện bảo trì · BM-11')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          WorkspaceData.firstValue(_data, const [
                            'siteAddress',
                          ]),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Khách: ${WorkspaceData.firstValue(owner, const ['displayName'])}',
                        ),
                        Text(
                          'Số điện thoại: ${WorkspaceData.firstValue(owner, const ['phone'])}',
                        ),
                        Text(
                          'Ngày hẹn: ${WorkspaceData.firstValue(_data, const ['serviceDate'])}',
                        ),
                        Text(
                          'Trạng thái: $status · Check-in: ${checkin.isEmpty ? 'Chưa có' : checkin}',
                        ),
                        if (templateId.isNotEmpty)
                          Text(
                            'Mẫu BM-11 v${WorkspaceData.firstValue(template, const ['version'])}',
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (active &&
                    checkin != 'APPROVED' &&
                    checkin != 'PENDING') ...[
                  TextField(
                    controller: _reason,
                    minLines: 2,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Lý do nếu GPS không xác nhận được',
                    ),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _saving ? null : _captureCheckinPhoto,
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: Text(
                      _checkinPhoto == null
                          ? 'Chụp ảnh check-in'
                          : 'Chụp lại ảnh check-in',
                    ),
                  ),
                  if (_checkinPhoto != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: XFilePhotoPreview(
                        file: _checkinPhoto!,
                        height: 180,
                      ),
                    ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: _saving ? null : _checkIn,
                    icon: const Icon(Icons.my_location),
                    label: Text(
                      _saving ? 'Đang gửi…' : 'Check-in tại công trình',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: _saving ? null : _reschedule,
                    icon: const Icon(Icons.event_repeat),
                    label: const Text('Đổi ngày hẹn và ghi lý do'),
                  ),
                ],
                if (checkin == 'PENDING')
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(14),
                      child: Text(
                        'Check-in đang chờ Admin duyệt ảnh và lý do.',
                      ),
                    ),
                  ),
                if (checkin == 'APPROVED' && active) ...[
                  if (items.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(14),
                        child: Text(
                          'Chưa có BM-11 được Trưởng phòng Kỹ thuật duyệt cho loại thang này.',
                        ),
                      ),
                    )
                  else ...[
                    Text(
                      'Checklist bảo trì',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      'Mẫu v${WorkspaceData.firstValue(template, const ['version'])} · ${items.length} hạng mục',
                    ),
                    for (final item in items)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _checked.contains(item),
                        onChanged: _saving
                            ? null
                            : (value) => setState(() {
                                if (value == true) {
                                  _checked.add(item);
                                } else {
                                  _checked.remove(item);
                                }
                              }),
                        title: Text(item),
                      ),
                    Text(
                      'Ảnh hiện trạng',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    for (final entry in _photoNames.entries)
                      _MaintenancePhotoField(
                        label: entry.value,
                        photo: _photos[entry.key],
                        onCapture: _saving
                            ? null
                            : () => _captureMaintenancePhoto(entry.key),
                      ),
                    TextField(
                      controller: _notes,
                      minLines: 2,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Phát sinh hoặc ghi chú bảo trì',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _homeownerName,
                      decoration: const InputDecoration(
                        labelText: 'Họ tên chủ nhà hoặc người đại diện ký',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _SignaturePad(
                      key: _homeownerPadKey,
                      title: 'Chủ nhà hoặc người đại diện ký',
                    ),
                    OutlinedButton.icon(
                      onPressed: _saving
                          ? null
                          : () => _captureSignaturePhoto(homeowner: true),
                      icon: const Icon(Icons.photo_camera_outlined),
                      label: Text(
                        _homeownerSignaturePhoto == null
                            ? 'Chụp chữ ký giấy của chủ nhà'
                            : 'Chụp lại chữ ký của chủ nhà',
                      ),
                    ),
                    const SizedBox(height: 12),
                    _SignaturePad(
                      key: _technicianPadKey,
                      title: 'Người bảo trì ký',
                    ),
                    OutlinedButton.icon(
                      onPressed: _saving
                          ? null
                          : () => _captureSignaturePhoto(homeowner: false),
                      icon: const Icon(Icons.photo_camera_outlined),
                      label: Text(
                        _technicianSignaturePhoto == null
                            ? 'Chụp chữ ký giấy người bảo trì'
                            : 'Chụp lại chữ ký người bảo trì',
                      ),
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: _saving ? null : _complete,
                      icon: const Icon(Icons.task_alt),
                      label: Text(
                        _saving
                            ? 'Đang lưu BM-11…'
                            : 'Lưu phiếu và tạo lịch tiếp theo',
                      ),
                    ),
                  ],
                ],
                if (status == 'COMPLETED')
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(14),
                      child: Text(
                        'BM-11 đã được lưu. Lịch bảo trì định kỳ tiếp theo đã được tạo.',
                      ),
                    ),
                  ),
                if (_notice != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _notice!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ],
              ],
            ),
    );
  }

  /// Trả tên tệp an toàn theo phần mở rộng đã chọn từ camera.
  String _extension(String path) => path.contains('.')
      ? path.substring(path.lastIndexOf('.')).toLowerCase()
      : '.jpg';

  /// Định dạng ngày không kèm giờ để gửi đúng kiểu PostgreSQL DATE.
  String _dateOnly(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
}

/// Nhãn và ảnh xem trước cho một vị trí bắt buộc của BM-11.
class _MaintenancePhotoField extends StatelessWidget {
  /// Tạo một trường ảnh có thể chụp lại.
  const _MaintenancePhotoField({
    required this.label,
    required this.photo,
    required this.onCapture,
  });

  final String label;
  final XFile? photo;
  final VoidCallback? onCapture;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          if (photo != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: XFilePhotoPreview(file: photo!, height: 150),
            ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: onCapture,
              icon: const Icon(Icons.photo_camera_outlined),
              label: Text(photo == null ? 'Chụp ảnh' : 'Chụp lại'),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Đọc ảnh đã chọn bằng bytes để preview hoạt động trên Web và mobile.
class XFilePhotoPreview extends StatelessWidget {
  /// Tạo preview ảnh từ file do image_picker trả về.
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
          child: const Center(child: CircularProgressIndicator()),
        );
      }
      return Image.memory(snapshot.data!, height: height, fit: BoxFit.cover);
    },
  );
}

/// Thu chữ ký trực tiếp bằng bút hoặc ngón tay trên màn hình.
class _SignaturePad extends StatefulWidget {
  /// Tạo ô ký và nhãn người ký.
  const _SignaturePad({required this.title, super.key});

  final String title;

  @override
  State<_SignaturePad> createState() => _SignaturePadState();
}

/// Giữ các nét ký và xuất ảnh PNG để lưu cùng BM-11.
class _SignaturePadState extends State<_SignaturePad> {
  final _boundaryKey = GlobalKey();
  final _points = <Offset?>[];

  /// Chụp chữ ký thành PNG; trả null nếu ô ký chưa có nét.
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

  /// Xóa toàn bộ nét để người ký thực hiện lại.
  void clear() => setState(_points.clear);

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              widget.title,
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          TextButton(onPressed: clear, child: const Text('Xóa chữ ký')),
        ],
      ),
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
              border: Border.all(color: Theme.of(context).dividerColor),
              borderRadius: BorderRadius.circular(10),
            ),
            child: CustomPaint(painter: _SignaturePainter(List.of(_points))),
          ),
        ),
      ),
    ],
  );
}

/// Vẽ các nét ký liền mạch trên nền trắng để lưu thành ảnh.
class _SignaturePainter extends CustomPainter {
  /// Tạo painter từ các điểm ngón tay đã ghi.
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

/// Các vị trí ảnh bắt buộc trong biểu mẫu BM-11 của tài liệu QT-KT-01.
const _photoNames = <String, String>{
  'machineRoom': 'Phòng máy',
  'carTop': 'Nóc thang',
  'pit': 'Pit',
  'doors': 'Cửa',
  'cabin': 'Cabin',
};
