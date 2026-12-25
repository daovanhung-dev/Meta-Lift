import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:metalift_mobile/modules/engineer/survey_checkin/controller.dart';
import 'package:metalift_mobile/modules/shared/meta_lift_components.dart';
import 'package:metalift_mobile/modules/shared/role_workspace_controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// Check-in theo lịch khảo sát và xác minh GPS từ vị trí thiết bị.
class EngineerSurveyCheckinScreen extends StatefulWidget {
  const EngineerSurveyCheckinScreen({
    required this.controller,
    required this.scheduleId,
    required this.onOpenReport,
    super.key,
  });
  final EngineerSurveyCheckinController controller;
  final String scheduleId;
  final ValueChanged<String> onOpenReport;

  @override
  State<EngineerSurveyCheckinScreen> createState() =>
      _EngineerSurveyCheckinScreenState();
}

class _EngineerSurveyCheckinScreenState
    extends State<EngineerSurveyCheckinScreen> {
  final _notesController = TextEditingController();
  final _measurementsController = TextEditingController();
  bool _busy = false;
  bool _loadingSchedule = true;
  String? _siteVisitId;
  Position? _position;
  Object? _scheduleData;
  Object? _locationResult;
  String? _notice;

  @override
  void initState() {
    super.initState();
    unawaited(_loadSchedule());
  }

  @override
  void dispose() {
    _notesController.dispose();
    _measurementsController.dispose();
    super.dispose();
  }

  Future<void> _loadSchedule() async {
    try {
      final data = await widget.controller.read(
        'engineer.visit.schedule.detail',
        pathParameters: {'scheduleId': widget.scheduleId},
      );
      final schedule = WorkspaceData.asMap(data);
      var visit = WorkspaceData.asMap(schedule['siteVisit']);
      final visitId = WorkspaceData.firstValue(visit, const [
        'siteVisitId',
        'id',
      ]);
      if (visitId.isNotEmpty) {
        try {
          visit = WorkspaceData.asMap(
            await widget.controller.read(
              'engineer.site.visit.detail',
              pathParameters: {'siteVisitId': visitId},
            ),
          );
        } catch (_) {
          // Schedule detail still carries enough information to retry check-in.
        }
      }
      final condition = WorkspaceData.asMap(visit['condition']);
      final measurements = condition['measurements'];
      if (mounted) {
        setState(() {
          _scheduleData = data;
          final visitId = WorkspaceData.firstValue(visit, const [
            'siteVisitId',
            'id',
          ]);
          if (visitId.isNotEmpty) _siteVisitId = visitId;
          final latestLocation = visit['latestLocationCheck'];
          if (latestLocation is Map) _locationResult = latestLocation;
          if (measurements is List) {
            _measurementsController.text = measurements
                .map(WorkspaceData.asMap)
                .where((measurement) => measurement.isNotEmpty)
                .map(
                  (measurement) =>
                      '${measurement['name'] ?? ''} | '
                      '${measurement['value'] ?? ''} | '
                      '${measurement['unit'] ?? ''}',
                )
                .join('\n');
          }
          _notesController.text = WorkspaceData.firstValue(condition, const [
            'conditionNotes',
          ]);
        });
      }
    } catch (error) {
      if (mounted) setState(() => _notice = error.toString());
    } finally {
      if (mounted) setState(() => _loadingSchedule = false);
    }
  }

  Future<void> _checkIn() async {
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      var visitId = _siteVisitId;
      if (visitId == null) {
        final visit = await widget.controller.submit(
          'engineer.site.visit.create',
          pathParameters: {'scheduleId': widget.scheduleId},
          data: {'visitedAt': DateTime.now().toUtc().toIso8601String()},
        );
        final visitMap = WorkspaceData.asMap(visit);
        visitId = WorkspaceData.firstValue(visitMap, const [
          'siteVisitId',
          'id',
        ]);
      }
      if (visitId.isEmpty) {
        throw const WorkspaceApiException(
          'Máy chủ chưa trả SiteVisit ID; chưa thể gửi vị trí.',
        );
      }

      Position? position;
      String? unavailableReason;
      try {
        if (!await Geolocator.isLocationServiceEnabled()) {
          unavailableReason = 'Dịch vụ vị trí đang tắt trên thiết bị.';
        } else {
          var permission = await Geolocator.checkPermission();
          if (permission == LocationPermission.denied) {
            permission = await Geolocator.requestPermission();
          }
          if (permission == LocationPermission.denied ||
              permission == LocationPermission.deniedForever) {
            unavailableReason = 'Người dùng chưa cấp quyền vị trí.';
          } else {
            position = await Geolocator.getCurrentPosition();
            if (position.accuracy > 50) {
              unavailableReason = 'Độ chính xác GPS lớn hơn 50 mét.';
            }
          }
        }
      } catch (_) {
        unavailableReason = 'Thiết bị không lấy được vị trí GPS.';
      }

      if (unavailableReason != null) {
        if (!mounted) return;
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Gửi vị trí chờ xét duyệt?'),
            content: Text(
              '$unavailableReason SiteVisit sẽ được ghi nhận nhưng vị trí ở trạng thái chờ Admin xem xét.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Quay lại'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Gửi xác nhận GPS thiếu'),
              ),
            ],
          ),
        );
        if (confirmed != true) {
          if (mounted) {
            setState(() {
              _siteVisitId = visitId;
              _notice = 'SiteVisit đã tạo; chưa gửi xác minh vị trí.';
            });
          }
          return;
        }
      }

      final locationResult = await widget.controller.submit(
        'engineer.location.check.create',
        pathParameters: {'siteVisitId': visitId},
        data: {
          'capturedAt': position == null
              ? null
              : DateTime.now().toUtc().toIso8601String(),
          'latitude': position?.latitude,
          'longitude': position?.longitude,
          'accuracyMeters': position?.accuracy,
          'gpsUnavailableReason': unavailableReason,
          'technicianConfirmedUnavailable': unavailableReason != null,
        },
      );
      if (mounted) {
        setState(() {
          _siteVisitId = visitId;
          _position = position;
          _locationResult = locationResult;
          _notice = unavailableReason == null
              ? 'Đã gửi vị trí để máy chủ xác minh khoảng cách.'
              : 'Đã gửi vị trí thiếu hoặc kém chính xác; chờ Admin xem xét.';
        });
      }
    } catch (error) {
      if (mounted) setState(() => _notice = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveCondition() async {
    final visitId = _siteVisitId;
    if (visitId == null) {
      setState(() => _notice = 'Check-in GPS trước khi gửi hiện trạng.');
      return;
    }
    final measurements = <Map<String, Object?>>[];
    var invalidMeasurement = false;
    for (final line in _measurementsController.text.split('\n')) {
      if (line.trim().isEmpty) continue;
      final parts = line.split('|').map((part) => part.trim()).toList();
      final value = parts.length == 3 ? num.tryParse(parts[1]) : null;
      if (parts.length != 3 ||
          parts[0].isEmpty ||
          parts[2].isEmpty ||
          value == null) {
        invalidMeasurement = true;
        break;
      }
      measurements.add({'name': parts[0], 'value': value, 'unit': parts[2]});
    }
    if (measurements.isEmpty ||
        invalidMeasurement ||
        _notesController.text.trim().isEmpty) {
      setState(() {
        _notice = 'Nhập từng thông số theo dòng: Tên | Giá trị | Đơn vị, cùng hiện trạng.';
      });
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.controller.submit(
        'engineer.site.condition.update',
        pathParameters: {'siteVisitId': visitId},
        data: {
          'measurements': measurements,
          'conditionNotes': _notesController.text.trim(),
        },
      );
      if (mounted) setState(() => _notice = 'Hiện trạng đã được máy chủ lưu.');
    } catch (error) {
      if (mounted) setState(() => _notice = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final schedule = WorkspaceData.asMap(_scheduleData);
    final site = WorkspaceData.asMap(schedule['site']);
    final purpose = WorkspaceData.firstValue(schedule, const ['purpose']);
    final location = WorkspaceData.asMap(_locationResult);
    final reviewStatus = WorkspaceData.firstValue(location, const [
      'reviewStatus',
    ]);
    final distance = WorkspaceData.firstValue(location, const [
      'distanceMeters',
    ]);
    return MetaLiftPage(
      title: 'Check-in và khảo sát',
      subtitle: purpose.isEmpty
          ? 'Lịch ${widget.scheduleId}'
          : '${WorkspaceData.humanizeValue(purpose)} • ${widget.scheduleId}',
      children: [
        if (_loadingSchedule)
          const MetaLiftLoadingState(label: 'Đang tải lịch…'),
        const WorkspaceScreenIdBadge(screenId: 'E04'),
        const SizedBox(height: 12),
        if (schedule.isNotEmpty)
          MetaLiftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const MetaLiftSectionTitle('Thông tin công trình'),
                if (WorkspaceData.firstValue(site, const ['siteId']).isNotEmpty)
                  Text(
                    'Site: ${WorkspaceData.firstValue(site, const ['siteId'])}',
                  ),
                if (WorkspaceData.firstValue(site, const [
                  'address',
                ]).isNotEmpty)
                  Text(
                    'Địa chỉ: ${WorkspaceData.firstValue(site, const ['address'])}',
                  ),
                if (WorkspaceData.firstValue(schedule, const [
                  'siteAddress',
                ]).isNotEmpty)
                  Text(
                    'Địa chỉ: ${WorkspaceData.firstValue(schedule, const ['siteAddress'])}',
                  ),
                if (WorkspaceData.firstValue(schedule, const [
                  'scheduledAt',
                ]).isNotEmpty)
                  Text(
                    'Lịch: ${WorkspaceData.firstValue(schedule, const ['scheduledAt'])}',
                  ),
              ],
            ),
          ),
        if (schedule.isNotEmpty) const SizedBox(height: 12),
        MetaLiftCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const MetaLiftSectionTitle('Check-in GPS'),
              if (_position != null) ...[
                Text('Vĩ độ: ${_position!.latitude.toStringAsFixed(6)}'),
                Text('Kinh độ: ${_position!.longitude.toStringAsFixed(6)}'),
                Text(
                  'Độ chính xác: ${_position!.accuracy.toStringAsFixed(1)} m',
                ),
                const SizedBox(height: 12),
              ],
              MetaLiftPrimaryButton(
                label: _siteVisitId == null
                    ? 'Check-in GPS'
                    : 'Gửi lại xác minh GPS',
                icon: Icons.my_location_rounded,
                isBusy: _busy || _loadingSchedule,
                onPressed: _checkIn,
              ),
              if (reviewStatus.isNotEmpty) ...[
                const SizedBox(height: 10),
                MetaLiftStatusBadge(
                  label: distance.isEmpty
                      ? WorkspaceData.humanizeValue(reviewStatus)
                      : '${WorkspaceData.humanizeValue(reviewStatus)} • $distance m',
                  kind: reviewStatus.toUpperCase() == 'APPROVED'
                      ? MetaLiftStatusKind.success
                      : MetaLiftStatusKind.warning,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        const MetaLiftSectionTitle('Số đo và hiện trạng'),
        MetaLiftTextField(
          controller: _measurementsController,
          label: 'Số đo',
          hint: 'Mỗi dòng: Tên | Giá trị | Đơn vị (ví dụ: Hố pit | 1400 | mm)',
          maxLines: 3,
        ),
        const SizedBox(height: 10),
        MetaLiftTextField(
          controller: _notesController,
          label: 'Hiện trạng công trình',
          maxLines: 4,
        ),
        const SizedBox(height: 12),
        const MetaLiftNotice(
          title: 'Ảnh công trình',
          message: 'Backend hiện chưa đăng ký API upload ảnh khảo sát. Form không gắn ảnh cục bộ vào hồ sơ.',
          kind: MetaLiftStatusKind.warning,
          icon: Icons.photo_camera_outlined,
        ),
        const SizedBox(height: 12),
        MetaLiftPrimaryButton(
          label: 'Lưu hiện trạng',
          icon: Icons.save_outlined,
          isBusy: _busy,
          onPressed: _saveCondition,
        ),
        if (_notice != null) ...[
          const SizedBox(height: 12),
          MetaLiftNotice(
            title: 'Trạng thái',
            message: _notice!,
            kind:
                _notice!.contains('máy chủ lưu') ||
                    _notice!.contains('gửi vị trí')
                ? MetaLiftStatusKind.success
                : MetaLiftStatusKind.warning,
          ),
        ],
        if (_siteVisitId != null) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => widget.onOpenReport(_siteVisitId!),
            icon: const Icon(Icons.assignment_outlined),
            label: const Text('Mở báo cáo hoàn thiện OH'),
          ),
        ],
      ],
    );
  }
}

/// Kế hoạch, thỏa thuận, checklist và milestone lắp đặt theo API Engineer.
