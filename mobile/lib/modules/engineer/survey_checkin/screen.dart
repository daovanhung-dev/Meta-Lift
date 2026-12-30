import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:metalift_mobile/modules/engineer/survey_checkin/controller.dart';
import 'package:metalift_mobile/modules/shared/meta_lift_components.dart';
import 'package:metalift_mobile/modules/shared/role_workspace_controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';
import 'package:url_launcher/url_launcher.dart';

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
  final List<_MeasurementDraft> _measurements = [];
  bool _busy = false;
  bool _loadingSchedule = true;
  String? _siteVisitId;
  Position? _position;
  Object? _scheduleData;
  Object? _locationResult;
  String? _notice;
  Object? _siteLocation;

  @override
  void initState() {
    super.initState();
    unawaited(_loadSchedule());
  }

  @override
  void dispose() {
    _notesController.dispose();
    for (final measurement in _measurements) {
      measurement.dispose();
    }
    super.dispose();
  }

  Future<void> _loadSchedule() async {
    try {
      final data = await widget.controller.read(
        'engineer.visit.schedule.detail',
        pathParameters: {'scheduleId': widget.scheduleId},
      );
      final schedule = WorkspaceData.asMap(data);
      final site = WorkspaceData.asMap(schedule['site']);
      final projectId = WorkspaceData.firstValue(schedule, const ['projectId']);
      final siteId =
          WorkspaceData.firstValue(site, const ['siteId', 'id']).isNotEmpty
          ? WorkspaceData.firstValue(site, const ['siteId', 'id'])
          : WorkspaceData.firstValue(schedule, const ['siteId']);
      if (projectId.isNotEmpty && siteId.isNotEmpty) {
        try {
          _siteLocation = await widget.controller.read(
            'engineer.site.location.read',
            pathParameters: {'projectId': projectId, 'siteId': siteId},
          );
        } catch (_) {
          // Keep schedule details visible if the location endpoint is unavailable.
        }
      }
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
            for (final draft in _measurements) {
              draft.dispose();
            }
            _measurements
              ..clear()
              ..addAll(
                measurements
                    .map(WorkspaceData.asMap)
                    .where((measurement) => measurement.isNotEmpty)
                    .map(_MeasurementDraft.fromMap),
              );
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

  Future<void> _openDirections(String address) async {
    final location = WorkspaceData.asMap(_siteLocation);
    final latitude = location['latitude'];
    final longitude = location['longitude'];
    final destination = latitude is num && longitude is num
        ? '$latitude,$longitude'
        : address;
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${Uri.encodeComponent(destination)}',
    );
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
        mounted) {
      setState(() => _notice = 'Không mở được ứng dụng bản đồ trên thiết bị.');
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
      final schedule = WorkspaceData.asMap(_scheduleData);
      final purpose = WorkspaceData.firstValue(schedule, const [
        'purpose',
      ]).toUpperCase();
      if (purpose == 'INITIAL_SURVEY') {
        if (mounted) {
          setState(() {
            _siteVisitId = visitId;
            _notice =
                'Đã ghi nhận lượt khảo sát ban đầu. Cập nhật tọa độ công trình từ GPS để có thể lên lịch hố PIT.';
          });
        }
        return;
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

  /// Lấy vị trí GPS thực tế và lưu tọa độ đích cho công trình.
  Future<void> _updateSiteLocationFromGps() async {
    final schedule = WorkspaceData.asMap(_scheduleData);
    final site = WorkspaceData.asMap(schedule['site']);
    final location = WorkspaceData.asMap(_siteLocation);
    final projectId = WorkspaceData.firstValue(schedule, const ['projectId']);
    final siteId = WorkspaceData.firstValue(site, const ['siteId', 'id']).isNotEmpty
        ? WorkspaceData.firstValue(site, const ['siteId', 'id'])
        : WorkspaceData.firstValue(schedule, const ['siteId']);
    if (projectId.isEmpty || siteId.isEmpty) {
      setState(() => _notice = 'Chưa có thông tin dự án hoặc công trình.');
      return;
    }
    final initialAddress =
        WorkspaceData.firstValue(location, const ['address']).isNotEmpty
        ? WorkspaceData.firstValue(location, const ['address'])
        : (WorkspaceData.firstValue(site, const ['address']).isNotEmpty
              ? WorkspaceData.firstValue(site, const ['address'])
              : WorkspaceData.firstValue(schedule, const ['siteAddress']));
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        if (mounted) {
          setState(() => _notice = 'Dịch vụ vị trí đang tắt trên thiết bị.');
        }
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() => _notice = 'Người dùng chưa cấp quyền vị trí.');
        }
        return;
      }
      final position = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      final input = await showDialog<({String address, String reason})>(
        context: context,
        builder: (context) => _SiteLocationUpdateDialog(
          initialAddress: initialAddress,
          latitude: position.latitude,
          longitude: position.longitude,
          accuracyMeters: position.accuracy,
        ),
      );
      if (input == null) return;
      final updated = await widget.controller.submit(
        'engineer.site.location.update',
        pathParameters: {'projectId': projectId, 'siteId': siteId},
        data: {
          'address': input.address,
          'latitude': position.latitude,
          'longitude': position.longitude,
          'reason': input.reason,
        },
      );
      if (mounted) {
        setState(() {
          _position = position;
          _siteLocation = updated;
          _notice = 'Đã cập nhật tọa độ công trình từ GPS thiết bị.';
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
    for (final draft in _measurements) {
      final name = draft.name.text.trim();
      final valueText = draft.value.text.trim();
      final unit = draft.unit.text.trim();
      if (name.isEmpty && valueText.isEmpty && unit.isEmpty) continue;
      final value = num.tryParse(valueText);
      if (name.isEmpty || unit.isEmpty || value == null) {
        invalidMeasurement = true;
        break;
      }
      measurements.add({'name': name, 'value': value, 'unit': unit});
    }
    if (measurements.isEmpty ||
        invalidMeasurement ||
        _notesController.text.trim().isEmpty) {
      setState(() {
        _notice = 'Thêm ít nhất một số đo và điền tên, giá trị, đơn vị cùng hiện trạng.';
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
    final nestedSiteTitle = WorkspaceData.firstValue(site, const [
      'address',
      'siteName',
    ]);
    final siteTitle = nestedSiteTitle.isNotEmpty
        ? nestedSiteTitle
        : WorkspaceData.firstValue(schedule, const ['siteAddress']);
    return MetaLiftPage(
      title: 'Check-in và khảo sát',
      subtitle: purpose.isEmpty
          ? 'Lịch ${widget.scheduleId}'
          : '${WorkspaceData.humanizeValue(purpose)} • ${widget.scheduleId}',
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
          child: MetaLiftPrimaryButton(
            label: 'Lưu hiện trạng',
            icon: Icons.save_outlined,
            isBusy: _busy,
            onPressed: _siteVisitId == null ? null : _saveCondition,
          ),
        ),
      ),
      children: [
        if (_loadingSchedule)
          const MetaLiftLoadingState(label: 'Đang tải lịch…'),
        WorkspaceHeroCard(
          eyebrow: 'Khảo sát công trình',
          title: siteTitle.isEmpty ? 'Thông tin khảo sát' : siteTitle,
          message: purpose.isEmpty
              ? 'Lịch ${widget.scheduleId}'
              : WorkspaceData.humanizeValue(purpose),
          status: reviewStatus.isEmpty ? null : reviewStatus,
        ),
        const SizedBox(height: 14),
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
                if (WorkspaceData.firstValue(site, const ['address']).isEmpty &&
                    WorkspaceData.firstValue(schedule, const [
                      'siteAddress',
                    ]).isNotEmpty)
                  Text(
                    'Địa chỉ: ${WorkspaceData.firstValue(schedule, const ['siteAddress'])}',
                  ),
                if (WorkspaceData.firstValue(schedule, const [
                  'scheduledAt',
                ]).isNotEmpty)
                  Text(
                    'Lịch: ${WorkspaceData.humanizeValue(WorkspaceData.firstValue(schedule, const ['scheduledAt']))}',
                  ),
                Builder(
                  builder: (context) {
                    final siteLoc = WorkspaceData.asMap(_siteLocation);
                    final lat = siteLoc['latitude'];
                    final lng = siteLoc['longitude'];
                    final hasCoords = lat is num && lng is num;
                    return Text(
                      hasCoords
                          ? 'Tọa độ đích: ${lat.toStringAsFixed(6)}, ${lng.toStringAsFixed(6)}'
                          : 'Tọa độ đích: Chưa cập nhật',
                    );
                  },
                ),
                if (siteTitle.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () => _openDirections(siteTitle),
                    icon: const Icon(Icons.directions_outlined),
                    label: const Text('Chỉ đường tới công trình'),
                  ),
                ],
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
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _busy || _loadingSchedule
                    ? null
                    : _updateSiteLocationFromGps,
                icon: const Icon(Icons.edit_location_alt_outlined),
                label: const Text('Cập nhật tọa độ công trình'),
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
        const SizedBox(height: 8),
        if (_measurements.isEmpty)
          const MetaLiftCard(
            child: Text(
              'Chưa có số đo. Thêm từng hạng mục theo yêu cầu khảo sát.',
              style: TextStyle(color: Color(0xFF68686D), fontSize: 12),
            ),
          )
        else
          for (var index = 0; index < _measurements.length; index++) ...[
            _MeasurementFields(
              draft: _measurements[index],
              index: index,
              onRemove: () => setState(() {
                _measurements.removeAt(index).dispose();
              }),
            ),
            const SizedBox(height: 8),
          ],
        OutlinedButton.icon(
          onPressed: _loadingSchedule || _busy
              ? null
              : () => setState(() => _measurements.add(_MeasurementDraft())),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Thêm số đo'),
        ),
        const SizedBox(height: 10),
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
        if (_notice != null) ...[
          const SizedBox(height: 12),
          MetaLiftNotice(
            title: 'Trạng thái',
            message: _notice!,
            kind:
                _notice!.contains('máy chủ lưu') ||
                    _notice!.contains('gửi vị trí') ||
                    _notice!.contains('Đã cập nhật tọa độ') ||
                    _notice!.contains('Đã ghi nhận lượt khảo sát')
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

/// Hộp thoại xác nhận địa chỉ và lý do khi cập nhật tọa độ công trình.
class _SiteLocationUpdateDialog extends StatefulWidget {
  const _SiteLocationUpdateDialog({
    required this.initialAddress,
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
  });

  final String initialAddress;
  final double latitude;
  final double longitude;
  final double accuracyMeters;

  @override
  State<_SiteLocationUpdateDialog> createState() =>
      _SiteLocationUpdateDialogState();
}

class _SiteLocationUpdateDialogState extends State<_SiteLocationUpdateDialog> {
  late final TextEditingController _addressController;
  late final TextEditingController _reasonController;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    _addressController = TextEditingController(text: widget.initialAddress);
    _reasonController = TextEditingController(
      text: 'Xác minh tọa độ công trình tại thực địa',
    );
  }

  @override
  void dispose() {
    _addressController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  void _confirm() {
    final address = _addressController.text.trim();
    final reason = _reasonController.text.trim();
    if (address.isEmpty || reason.isEmpty) {
      setState(() {
        _validationError = 'Vui lòng nhập đầy đủ địa chỉ và lý do cập nhật.';
      });
      return;
    }
    Navigator.pop(context, (address: address, reason: reason));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Lưu tọa độ công trình'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Vĩ độ: ${widget.latitude.toStringAsFixed(6)}\n'
            'Kinh độ: ${widget.longitude.toStringAsFixed(6)}\n'
            'Độ chính xác: ${widget.accuracyMeters.toStringAsFixed(1)} m',
          ),
          const SizedBox(height: 12),
          MetaLiftTextField(controller: _addressController, label: 'Địa chỉ'),
          const SizedBox(height: 8),
          MetaLiftTextField(
            controller: _reasonController,
            label: 'Lý do cập nhật',
            maxLines: 2,
          ),
          if (_validationError != null) ...[
            const SizedBox(height: 8),
            Text(
              _validationError!,
              style: const TextStyle(color: Color(0xFFB3261E), fontSize: 12),
            ),
          ],
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Hủy'),
      ),
      FilledButton(onPressed: _confirm, child: const Text('Lưu tọa độ')),
    ],
  );
}

class _MeasurementDraft {
  _MeasurementDraft({String name = '', String value = '', String unit = ''})
    : name = TextEditingController(text: name),
      value = TextEditingController(text: value),
      unit = TextEditingController(text: unit);

  factory _MeasurementDraft.fromMap(Map<String, Object?> value) =>
      _MeasurementDraft(
        name: WorkspaceData.firstValue(value, const ['name']),
        value: WorkspaceData.firstValue(value, const ['value']),
        unit: WorkspaceData.firstValue(value, const ['unit']),
      );

  final TextEditingController name;
  final TextEditingController value;
  final TextEditingController unit;

  void dispose() {
    name.dispose();
    value.dispose();
    unit.dispose();
  }
}

class _MeasurementFields extends StatelessWidget {
  const _MeasurementFields({
    required this.draft,
    required this.index,
    required this.onRemove,
  });

  final _MeasurementDraft draft;
  final int index;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => MetaLiftCard(
    padding: const EdgeInsets.fromLTRB(12, 8, 8, 12),
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Số đo ${index + 1}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            IconButton(
              tooltip: 'Xóa số đo',
              onPressed: onRemove,
              icon: const Icon(Icons.close_rounded),
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
        MetaLiftTextField(controller: draft.name, label: 'Hạng mục'),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              flex: 2,
              child: MetaLiftTextField(
                controller: draft.value,
                label: 'Giá trị',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: MetaLiftTextField(controller: draft.unit, label: 'Đơn vị'),
            ),
          ],
        ),
      ],
    ),
  );
}

/// Kế hoạch, thỏa thuận, checklist và milestone lắp đặt theo API Engineer.
