import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/engineer/survey_checkin/controller.dart';
import 'package:metalift_mobile/modules/shared/role_workspace_controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:url_launcher/url_launcher.dart';

/// Màn Check-in GPS và ghi nhận số đo/hiện trạng công trình tối ưu hiện trường.
class EngineerSurveyCheckinScreen extends StatefulWidget {
  /// Tạo màn check-in cho một lịch khảo sát cụ thể.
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
  bool _noticeSuccess = false;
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
    setState(() => _loadingSchedule = true);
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
        } catch (_) {}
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
        } catch (_) {}
      }
      final condition = WorkspaceData.asMap(visit['condition']);
      final measurements = condition['measurements'];
      if (mounted) {
        setState(() {
          _scheduleData = data;
          final resolvedVisitId = WorkspaceData.firstValue(visit, const [
            'siteVisitId',
            'id',
          ]);
          if (resolvedVisitId.isNotEmpty) _siteVisitId = resolvedVisitId;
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
                    .where((m) => m.isNotEmpty)
                    .map(_MeasurementDraft.fromMap),
              );
          }
          _notesController.text = WorkspaceData.firstValue(condition, const [
            'conditionNotes',
          ]);
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _notice = error.toString();
          _noticeSuccess = false;
        });
      }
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
      showMlToast(
        context,
        'Không mở được ứng dụng bản đồ trên thiết bị.',
        kind: MlStatusKind.warning,
      );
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
          'Máy chủ chưa trả mã lượt khảo sát; chưa thể gửi vị trí.',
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
            _notice = 'Đã ghi nhận lượt khảo sát ban đầu. Hãy cập nhật tọa độ công trình từ GPS để chuẩn bị cho lịch hố PIT.';
            _noticeSuccess = true;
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
            unavailableReason = 'Chưa cấp quyền vị trí trên thiết bị.';
          } else {
            position = await Geolocator.getCurrentPosition();
            if (position.accuracy > 50) {
              unavailableReason = 'Độ chính xác GPS lớn hơn 50 mét.';
            }
          }
        }
      } catch (_) {
        unavailableReason = 'Thiết bị không lấy được tín hiệu GPS.';
      }

      if (unavailableReason != null) {
        if (!mounted) return;
        final confirmed = await showMlConfirmDialog(
          context: context,
          title: 'Gửi vị trí chờ xét duyệt?',
          message:
              '$unavailableReason Lượt khảo sát vẫn được ghi nhận nhưng vị trí sẽ chuyển Admin xét duyệt.',
          confirmLabel: 'Gửi xác nhận GPS thiếu',
          cancelLabel: 'Quay lại',
        );
        if (!confirmed) {
          if (mounted) {
            setState(() {
              _siteVisitId = visitId;
              _notice = 'Đã ghi nhận lượt ghé; chưa gửi xác minh vị trí.';
              _noticeSuccess = false;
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
              ? 'Đã gửi vị trí GPS để máy chủ xác minh khoảng cách.'
              : 'Đã gửi báo cáo thiếu GPS; chờ Admin xét duyệt.';
          _noticeSuccess = unavailableReason == null;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _notice = error.toString();
          _noticeSuccess = false;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _updateSiteLocationFromGps() async {
    final schedule = WorkspaceData.asMap(_scheduleData);
    final site = WorkspaceData.asMap(schedule['site']);
    final location = WorkspaceData.asMap(_siteLocation);
    final projectId = WorkspaceData.firstValue(schedule, const ['projectId']);
    final siteId =
        WorkspaceData.firstValue(site, const ['siteId', 'id']).isNotEmpty
        ? WorkspaceData.firstValue(site, const ['siteId', 'id'])
        : WorkspaceData.firstValue(schedule, const ['siteId']);
    if (projectId.isEmpty || siteId.isEmpty) {
      showMlToast(
        context,
        'Chưa có đủ thông tin công trình.',
        kind: MlStatusKind.warning,
      );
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
          setState(() {
            _notice = 'Dịch vụ vị trí đang tắt trên thiết bị.';
            _noticeSuccess = false;
          });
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
          setState(() {
            _notice = 'Chưa cấp quyền vị trí.';
            _noticeSuccess = false;
          });
        }
        return;
      }
      final position = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      final addressController = TextEditingController(text: initialAddress);
      final reasonController = TextEditingController(
        text: 'Xác minh tọa độ công trình tại thực địa',
      );
      final input = await showMlGlassSheet<({String address, String reason})>(
        context: context,
        title: 'Lưu tọa độ công trình',
        subtitle:
            '${position.latitude.toStringAsFixed(5)}, ${position.longitude.toStringAsFixed(5)} (±${position.accuracy.toStringAsFixed(0)} m)',
        builder: (sheetContext) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MlCard(
              padding: const EdgeInsets.all(MlSpacing.lg),
              child: Column(
                children: [
                  MlTextField(
                    controller: addressController,
                    label: 'Địa chỉ công trình',
                  ),
                  const SizedBox(height: MlSpacing.md),
                  MlTextField(
                    controller: reasonController,
                    label: 'Lý do cập nhật',
                    maxLines: 2,
                  ),
                ],
              ),
            ),
            const SizedBox(height: MlSpacing.md),
            MlButton(
              label: 'Lưu tọa độ',
              icon: Icons.location_on_rounded,
              expand: true,
              onPressed: () {
                final addr = addressController.text.trim();
                final rsn = reasonController.text.trim();
                if (addr.isEmpty || rsn.isEmpty) {
                  showMlToast(
                    sheetContext,
                    'Nhập đầy đủ địa chỉ và lý do.',
                    kind: MlStatusKind.warning,
                  );
                  return;
                }
                Navigator.of(sheetContext).pop((address: addr, reason: rsn));
              },
            ),
          ],
        ),
      );
      addressController.dispose();
      reasonController.dispose();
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
          _noticeSuccess = true;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _notice = error.toString();
          _noticeSuccess = false;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveCondition() async {
    final visitId = _siteVisitId;
    if (visitId == null) {
      showMlToast(
        context,
        'Hãy check-in GPS trước khi lưu hiện trạng.',
        kind: MlStatusKind.warning,
      );
      return;
    }
    final measurements = <Map<String, Object?>>[];
    var invalid = false;
    for (final draft in _measurements) {
      final name = draft.name.text.trim();
      final valueText = draft.value.text.trim();
      final unit = draft.unit.text.trim();
      if (name.isEmpty && valueText.isEmpty && unit.isEmpty) continue;
      final value = num.tryParse(valueText);
      if (name.isEmpty || unit.isEmpty || value == null) {
        invalid = true;
        break;
      }
      measurements.add({'name': name, 'value': value, 'unit': unit});
    }
    if (measurements.isEmpty ||
        invalid ||
        _notesController.text.trim().isEmpty) {
      setState(() {
        _notice = 'Thêm ít nhất 1 số đo hợp lệ (tên, giá trị số, đơn vị) và ghi chú hiện trạng.';
        _noticeSuccess = false;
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
      if (mounted) {
        setState(() {
          _notice = 'Hiện trạng và số đo đã được lưu thành công.';
          _noticeSuccess = true;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _notice = error.toString();
          _noticeSuccess = false;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.ml.colors;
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
    final address = WorkspaceData.firstValue(site, const ['address']).isNotEmpty
        ? WorkspaceData.firstValue(site, const ['address'])
        : WorkspaceData.firstValue(schedule, const ['siteAddress']);
    final scheduledAt = WorkspaceData.firstValue(schedule, const [
      'scheduledAt',
    ]);
    final siteLoc = WorkspaceData.asMap(_siteLocation);
    final lat = siteLoc['latitude'];
    final lng = siteLoc['longitude'];
    final hasCoords = lat is num && lng is num;

    return MlPageScaffold(
      title: 'Check-in & Khảo sát',
      subtitle: purpose.isEmpty
          ? 'Xác minh vị trí hiện trường và cập nhật số đo.'
          : WorkspaceData.humanizeValue(purpose),
      onRefresh: _loadSchedule,
      stickyBottom: MlButton(
        label: 'Lưu hiện trạng & số đo',
        icon: Icons.save_rounded,
        isBusy: _busy,
        expand: true,
        onPressed: _siteVisitId == null ? null : _saveCondition,
      ),
      children: [
        if (_loadingSchedule)
          const MlLoadingState(
            label: 'Đang tải thông tin lịch khảo sát…',
            skeletonCount: 2,
          )
        else ...[
          MlHeroCard(
            eyebrow: purpose.isEmpty
                ? 'Khảo sát công trình'
                : WorkspaceData.humanizeValue(purpose),
            title: address.isEmpty ? 'Công trình khảo sát' : address,
            subtitle: scheduledAt.isEmpty
                ? null
                : 'Lịch hẹn: ${WorkspaceData.humanizeValue(scheduledAt)}',
            trailing: reviewStatus.isEmpty
                ? null
                : MlStatusBadge(
                    label: distance.isEmpty
                        ? WorkspaceData.humanizeValue(reviewStatus)
                        : '${WorkspaceData.humanizeValue(reviewStatus)} • $distance m',
                    kind: mlStatusKindFrom(reviewStatus),
                  ),
            bottom: address.isEmpty
                ? null
                : MlButton(
                    label: 'Chỉ đường Google Maps',
                    icon: Icons.directions_rounded,
                    variant: MlButtonVariant.secondary,
                    size: MlButtonSize.compact,
                    expand: true,
                    onPressed: () => _openDirections(address),
                  ),
          ),
          const SizedBox(height: MlSpacing.xl),
          const MlSectionHeader('1. Xác minh vị trí GPS'),
          MlCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MlKeyValueRow(
                  label: 'Tọa độ công trình',
                  value: hasCoords
                      ? '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}'
                      : 'Chưa gắn tọa độ',
                  tabular: true,
                ),
                if (_position != null)
                  MlKeyValueRow(
                    label: 'Vị trí hiện tại',
                    value:
                        '${_position!.latitude.toStringAsFixed(5)}, ${_position!.longitude.toStringAsFixed(5)} (±${_position!.accuracy.toStringAsFixed(0)} m)',
                    tabular: true,
                    valueColor: colors.success,
                  ),
                const SizedBox(height: MlSpacing.md),
                MlButton(
                  label: _siteVisitId == null
                      ? 'Check-in GPS ngay'
                      : 'Gửi lại xác minh GPS',
                  icon: Icons.my_location_rounded,
                  isBusy: _busy,
                  expand: true,
                  onPressed: _checkIn,
                ),
                const SizedBox(height: MlSpacing.sm),
                MlButton(
                  label: 'Cập nhật tọa độ công trình từ GPS',
                  icon: Icons.edit_location_alt_outlined,
                  variant: MlButtonVariant.tonal,
                  size: MlButtonSize.compact,
                  expand: true,
                  onPressed: _busy ? null : _updateSiteLocationFromGps,
                ),
              ],
            ),
          ),
          if (_notice != null) ...[
            const SizedBox(height: MlSpacing.md),
            MlBanner(
              message: _notice!,
              kind: _noticeSuccess
                  ? MlStatusKind.success
                  : MlStatusKind.warning,
            ),
          ],
          const SizedBox(height: MlSpacing.xl),
          MlSectionHeader(
            '2. Số đo & Hiện trạng',
            trailing: MlButton(
              label: 'Thêm số đo',
              icon: Icons.add_rounded,
              variant: MlButtonVariant.tonal,
              size: MlButtonSize.compact,
              onPressed: _busy
                  ? null
                  : () =>
                        setState(() => _measurements.add(_MeasurementDraft())),
            ),
          ),
          if (_measurements.isEmpty)
            MlEmptyState(
              title: 'Chưa có thông số đo',
              message: 'Nhấn “Thêm số đo” để ghi lại kích thước hố thang / pit / OH.',
              icon: Icons.straighten_rounded,
              actionLabel: 'Thêm số đo đầu tiên',
              onAction: () =>
                  setState(() => _measurements.add(_MeasurementDraft())),
            )
          else
            for (var index = 0; index < _measurements.length; index++) ...[
              _MeasurementCard(
                draft: _measurements[index],
                index: index,
                onRemove: () =>
                    setState(() => _measurements.removeAt(index).dispose()),
              ),
              const SizedBox(height: MlSpacing.sm),
            ],
          const SizedBox(height: MlSpacing.md),
          MlCard(
            child: MlTextField(
              controller: _notesController,
              label: 'Ghi chú hiện trạng công trình',
              hint: 'Mô tả tình trạng hố pit, đường điện, mặt bằng hoặc lưu ý cho chủ nhà…',
              maxLines: 4,
              minLines: 3,
            ),
          ),
          if (_siteVisitId != null) ...[
            const SizedBox(height: MlSpacing.xl),
            const MlSectionHeader('3. Bước tiếp theo'),
            MlInsetGroup(
              children: [
                MlListRow(
                  title: 'Báo cáo hoàn thiện điểm gác máy (OH)',
                  subtitle: 'Chốt hoàn thành phần xây dựng cho công trình này',
                  icon: Icons.assignment_turned_in_rounded,
                  iconColor: colors.systemGreen,
                  iconBackground: colors.successSoft,
                  onTap: () => widget.onOpenReport(_siteVisitId!),
                ),
              ],
            ),
          ],
        ],
      ],
    );
  }
}

class _MeasurementDraft {
  _MeasurementDraft({String name = '', String value = '', String unit = 'mm'})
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

class _MeasurementCard extends StatelessWidget {
  const _MeasurementCard({
    required this.draft,
    required this.index,
    required this.onRemove,
  });

  final _MeasurementDraft draft;
  final int index;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    return MlCard(
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 14),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Thông số ${index + 1}',
                  style: theme.typography.footnoteEmphasized.copyWith(
                    color: colors.secondaryLabel,
                  ),
                ),
              ),
              MlIconChip(
                icon: Icons.delete_outline_rounded,
                tooltip: 'Xóa số đo',
                useGlass: false,
                iconColor: colors.error,
                onPressed: onRemove,
              ),
            ],
          ),
          const SizedBox(height: 6),
          MlTextField(
            controller: draft.name,
            label: 'Hạng mục đo',
            hint: 'VD: Chiều sâu hố PIT, Rộng thông thủy…',
          ),
          const SizedBox(height: MlSpacing.sm),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: MlTextField(
                  controller: draft.value,
                  label: 'Giá trị',
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
              ),
              const SizedBox(width: MlSpacing.sm),
              Expanded(
                flex: 2,
                child: MlTextField(controller: draft.unit, label: 'Đơn vị'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
