import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:metalift_mobile/modules/engineer/maintenance_execution/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';

/// Thực hiện check-in tại công trình, ghi checklist và hoàn tất bảo trì.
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
  static const _checklist = {
    'door': 'Kiểm tra cửa và khóa liên động',
    'drive': 'Kiểm tra truyền động',
    'safety': 'Kiểm tra thiết bị an toàn',
    'test': 'Chạy thử và bàn giao',
  };

  final _notes = TextEditingController();
  final _reason = TextEditingController(text: 'Có mặt tại công trình');
  final _picker = ImagePicker();
  final _checked = <String>{};
  Map<String, Object?> _data = const {};
  Position? _position;
  XFile? _photo;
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
      if (mounted) setState(() => _notice = error.toString());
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

  Future<void> _capturePhoto() async {
    try {
      final image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 78,
        maxWidth: 1600,
      );
      if (mounted && image != null) setState(() => _photo = image);
    } catch (error) {
      if (mounted) setState(() => _notice = 'Không mở được camera: $error');
    }
  }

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
      if (_photo case final photo?) {
        form['photo'] = await MultipartFile.fromFile(
          photo.path,
          filename: 'maintenance-checkin${_extension(photo.path)}',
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
          _notice = _photo == null
              ? '$error\nNếu GPS không đạt yêu cầu, chụp ảnh công trình và nhập lý do rồi gửi lại.'
              : error.toString();
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _complete() async {
    if (_notes.text.trim().isEmpty) {
      setState(() => _notice = 'Nhập kết quả bảo trì trước khi hoàn tất.');
      return;
    }
    setState(() {
      _saving = true;
      _notice = null;
    });
    try {
      await widget.controller.submit(
        'engineer.service.complete',
        pathParameters: {'serviceScheduleId': widget.scheduleId},
        data: {'notes': _notes.text.trim(), 'checklist': _checked.toList()},
      );
      if (mounted) {
        setState(() {
          _data = {..._data, 'status': 'COMPLETED'};
          _notice = 'Đã ghi kết quả. Lịch bảo trì tiếp theo đã được tạo.';
        });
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
    return Scaffold(
      appBar: AppBar(title: const Text('Thực hiện bảo trì')),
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
                          'Ngày bảo trì: ${WorkspaceData.firstValue(_data, const ['serviceDate'])}',
                        ),
                        Text('Trạng thái: $status · Check-in: $checkin'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (checkin != 'APPROVED' &&
                    checkin != 'PENDING' &&
                    status != 'COMPLETED') ...[
                  TextField(
                    controller: _reason,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Lý do nếu GPS không xác nhận được',
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _saving ? null : _capturePhoto,
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: Text(
                      _photo == null ? 'Chụp ảnh công trình' : 'Chụp lại ảnh',
                    ),
                  ),
                  if (_photo != null) ...[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(
                        File(_photo!.path),
                        height: 180,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: _saving ? null : _checkIn,
                    icon: const Icon(Icons.my_location),
                    label: Text(
                      _saving ? 'Đang gửi…' : 'Check-in tại công trình',
                    ),
                  ),
                ],
                if (checkin == 'PENDING')
                  const Text('Check-in đang chờ Admin duyệt ảnh và lý do.'),
                if (checkin == 'APPROVED' && status != 'COMPLETED') ...[
                  const Text('Checklist bảo trì'),
                  for (final item in _checklist.entries)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _checked.contains(item.key),
                      onChanged: _saving
                          ? null
                          : (value) => setState(() {
                              if (value == true) {
                                _checked.add(item.key);
                              } else {
                                _checked.remove(item.key);
                              }
                            }),
                      title: Text(item.value),
                    ),
                  TextField(
                    controller: _notes,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Kết quả và ghi chú bảo trì',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _saving || _checked.length != _checklist.length
                        ? null
                        : _complete,
                    icon: const Icon(Icons.task_alt),
                    label: Text(_saving ? 'Đang lưu…' : 'Hoàn tất bảo trì'),
                  ),
                ],
                if (_notice != null) ...[
                  const SizedBox(height: 12),
                  Text(_notice!),
                ],
              ],
            ),
    );
  }

  String _extension(String path) => path.contains('.')
      ? path.substring(path.lastIndexOf('.')).toLowerCase()
      : '.jpg';
}
