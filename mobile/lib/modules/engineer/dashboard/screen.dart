import 'dart:async';

import 'package:flutter/material.dart';
import 'package:metalift_mobile/core/constants/meta_lift_design_tokens.dart';
import 'package:metalift_mobile/modules/engineer/dashboard/controller.dart';
import 'package:metalift_mobile/modules/engineer/maintenance_list/controller.dart';
import 'package:metalift_mobile/modules/shared/meta_lift_components.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:url_launcher/url_launcher.dart';

/// Dashboard lịch trình kỹ thuật dùng dữ liệu overview và lịch dịch vụ từ API.
class EngineerDashboardScreen extends StatefulWidget {
  const EngineerDashboardScreen({
    required this.controller,
    required this.maintenanceController,
    this.onOpenVisit,
    this.onCheckIn,
    this.onOpenProjects,
    super.key,
  });

  final EngineerDashboardController controller;
  final EngineerMaintenanceListController maintenanceController;
  final ValueChanged<String>? onOpenVisit;
  final ValueChanged<String>? onCheckIn;
  final VoidCallback? onOpenProjects;

  @override
  State<EngineerDashboardScreen> createState() =>
      _EngineerDashboardScreenState();
}

class _EngineerDashboardScreenState extends State<EngineerDashboardScreen> {
  Map<String, Object?> _overview = const {};
  List<Map<String, Object?>> _visits = const [];
  List<Map<String, Object?>> _serviceSchedules = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void didUpdateWidget(covariant EngineerDashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller ||
        oldWidget.maintenanceController != widget.maintenanceController) {
      unawaited(_load());
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final results = await Future.wait([
      widget.controller.loadFeature('engineer.overview'),
      widget.maintenanceController.loadFeature(
        'engineer.service.schedules',
        queryParameters: const {'page': 1, 'pageSize': 100},
      ),
    ]);
    if (!mounted) return;

    final overviewState = results[0];
    final serviceState = results[1];
    setState(() {
      _overview = WorkspaceData.asMap(overviewState.data);
      _visits = overviewState.records;
      _serviceSchedules = serviceState.records;
      _error = overviewState.error ?? serviceState.error;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final nextVisit = _visits.isEmpty ? null : _visits.first;
    final visitCount = _visits.length;
    final incompleteMilestones = _intValue(_overview['incompleteMilestones']);
    final upcomingServices = _serviceSchedules.where(_isUpcomingService).length;
    final installAndMaintenanceCount = incompleteMilestones + upcomingServices;
    final projectCounts = WorkspaceData.asMap(_overview['projectCounts']);
    final assignedProjectCount = projectCounts.values.fold<int>(
      0,
      (total, count) => total + _intValue(count),
    );

    return MetaLiftPage(
      title: 'Lịch trình',
      children: [
        if (_error != null) ...[
          _LoadError(message: _error!, onRetry: _load),
          const SizedBox(height: 16),
        ],
        if (_loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 60),
            child: Center(child: CircularProgressIndicator()),
          )
        else ...[
          if (nextVisit != null)
            _NextVisitCard(
              visit: nextVisit,
              onCheckIn: () {
                final id = WorkspaceData.idFrom(nextVisit, 'scheduleId');
                if (id.isNotEmpty) widget.onCheckIn?.call(id);
              },
              onOpen: () {
                final id = WorkspaceData.idFrom(nextVisit, 'scheduleId');
                if (id.isNotEmpty) widget.onOpenVisit?.call(id);
              },
            )
          else
            const _NoUpcomingVisitCard(),
          const SizedBox(height: 12),
          if (assignedProjectCount > 0) ...[
            _AssignedProjectCard(
              projectCount: assignedProjectCount,
              onTap: widget.onOpenProjects,
            ),
            const SizedBox(height: 24),
          ],
          _SectionTitle(title: 'Công việc theo hạng mục'),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _ScheduleCountCard(
                  label: 'Khảo sát / PIT / OH',
                  count: visitCount,
                  unit: 'lịch',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ScheduleCountCard(
                  label: 'Lắp đặt & Bảo trì',
                  count: installAndMaintenanceCount,
                  unit: 'mục',
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (nextVisit == null)
            _EmptyScheduleCard(onRefresh: _load)
          else
            _UpcomingVisitList(
              visits: _visits,
              onOpenVisit: widget.onOpenVisit,
              onCheckIn: widget.onCheckIn,
            ),
        ],
      ],
    );
  }

  bool _isUpcomingService(Map<String, Object?> row) {
    final status = WorkspaceData.firstValue(row, const ['status']);
    final dateText = WorkspaceData.firstValue(row, const [
      'serviceDate',
      'scheduledAt',
    ]);
    final date = DateTime.tryParse(dateText);
    if (date == null || status == 'COMPLETED' || status == 'CANCELLED') {
      return false;
    }
    final today = DateTime.now();
    return !date.isBefore(DateTime(today.year, today.month, today.day));
  }

  int _intValue(Object? value) => value is num ? value.toInt() : 0;
}

class _NextVisitCard extends StatelessWidget {
  const _NextVisitCard({
    required this.visit,
    required this.onCheckIn,
    required this.onOpen,
  });

  final Map<String, Object?> visit;
  final VoidCallback onCheckIn;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final date = DateTime.tryParse(
      WorkspaceData.firstValue(visit, const ['scheduledAt']),
    );
    final address = WorkspaceData.firstValue(visit, const [
      'siteAddress',
      'address',
    ]);
    final purpose = WorkspaceData.firstValue(visit, const ['purpose']);
    final reminder =
        date != null && date.difference(DateTime.now()).inHours <= 72;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: MetaLiftDesignTokens.obsidian,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x18000000),
            blurRadius: 16,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  reminder
                      ? 'LỊCH SẮP TỚI • ƯU TIÊN'
                      : 'LỊCH KHẢO SÁT TIẾP THEO',
                  style: const TextStyle(
                    color: MetaLiftDesignTokens.gold,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .35,
                  ),
                ),
              ),
              const Icon(
                Icons.event_available_outlined,
                color: MetaLiftDesignTokens.gold,
                size: 18,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            _purposeLabel(purpose),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${_dateLabel(date)}  •  ${address.isEmpty ? 'Chưa có địa chỉ' : address}',
            style: const TextStyle(
              color: Color(0xFFD1D1D6),
              fontSize: 13,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: onCheckIn,
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: MetaLiftDesignTokens.obsidian,
                    minimumSize: const Size.fromHeight(40),
                  ),
                  child: const Text('Check-in GPS'),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: address.isEmpty
                    ? null
                    : () => _openDirections(address),
                style: OutlinedButton.styleFrom(
                  foregroundColor: MetaLiftDesignTokens.gold,
                  side: const BorderSide(color: Color(0xFF515155)),
                  minimumSize: const Size(0, 40),
                ),
                icon: const Icon(Icons.directions_outlined, size: 17),
                label: const Text('Chỉ đường'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: onOpen,
              style: TextButton.styleFrom(foregroundColor: Colors.white70),
              child: const Text('Chi tiết lịch'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openDirections(String address) async {
    final uri = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': address,
    });
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  String _dateLabel(DateTime? date) {
    if (date == null) return 'Chưa có thời gian';
    final local = date.toLocal();
    final now = DateTime.now();
    final day =
        local.day == now.day &&
            local.month == now.month &&
            local.year == now.year
        ? 'Hôm nay'
        : '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}';
    return '$day • ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }

  String _purposeLabel(String purpose) => switch (purpose) {
    'INITIAL_SURVEY' => 'Khảo sát ban đầu',
    'PIT' => 'Kiểm tra hố PIT',
    'CONSTRUCTION_CHECK' => 'Kiểm tra thi công',
    _ => WorkspaceData.humanizeValue(purpose),
  };
}

class _NoUpcomingVisitCard extends StatelessWidget {
  const _NoUpcomingVisitCard();

  @override
  Widget build(BuildContext context) => const MetaLiftCard(
    padding: EdgeInsets.all(18),
    child: Row(
      children: [
        Icon(
          Icons.event_busy_outlined,
          color: MetaLiftDesignTokens.secondaryText,
        ),
        SizedBox(width: 12),
        Expanded(
          child: Text(
            'Chưa có lịch khảo sát sắp tới được phân công.',
            style: TextStyle(color: MetaLiftDesignTokens.secondaryText),
          ),
        ),
      ],
    ),
  );
}

class _AssignedProjectCard extends StatelessWidget {
  const _AssignedProjectCard({required this.projectCount, this.onTap});

  final int projectCount;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => MetaLiftCard(
    padding: const EdgeInsets.all(16),
    child: Row(
      children: [
        const Icon(Icons.apartment_rounded, color: MetaLiftDesignTokens.gold),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$projectCount công trình được giao',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 3),
              const Text(
                'Theo dõi tiến độ và lịch làm việc',
                style: TextStyle(
                  color: MetaLiftDesignTokens.secondaryText,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Xem công trình',
          onPressed: onTap,
          icon: const Icon(Icons.arrow_forward_rounded),
        ),
      ],
    ),
  );
}

class _ScheduleCountCard extends StatelessWidget {
  const _ScheduleCountCard({
    required this.label,
    required this.count,
    required this.unit,
  });

  final String label;
  final int count;
  final String unit;

  @override
  Widget build(BuildContext context) => MetaLiftCard(
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: MetaLiftDesignTokens.secondaryText,
            fontSize: 12,
            height: 1.3,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '$count $unit',
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Text(
    title,
    style: Theme.of(context).textTheme.titleLarge
        ?.copyWith(fontSize: 18, fontWeight: FontWeight.w700),
  );
}

class _UpcomingVisitList extends StatelessWidget {
  const _UpcomingVisitList({
    required this.visits,
    this.onOpenVisit,
    this.onCheckIn,
  });

  final List<Map<String, Object?>> visits;
  final ValueChanged<String>? onOpenVisit;
  final ValueChanged<String>? onCheckIn;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _SectionTitle(title: 'Lịch sắp tới'),
      const SizedBox(height: 8),
      for (final visit in visits)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: MetaLiftCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            onTap: () {
              final id = WorkspaceData.idFrom(visit, 'scheduleId');
              if (id.isNotEmpty) onOpenVisit?.call(id);
            },
            child: Row(
              children: [
                const Icon(Icons.calendar_today_outlined, size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        WorkspaceData.firstValue(visit, const ['siteAddress']),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        WorkspaceData.humanizeValue(visit['scheduledAt']),
                        style: const TextStyle(
                          color: MetaLiftDesignTokens.secondaryText,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Check-in GPS',
                  onPressed: () {
                    final id = WorkspaceData.idFrom(visit, 'scheduleId');
                    if (id.isNotEmpty) onCheckIn?.call(id);
                  },
                  icon: const Icon(Icons.my_location_outlined),
                ),
              ],
            ),
          ),
        ),
    ],
  );
}

class _EmptyScheduleCard extends StatelessWidget {
  const _EmptyScheduleCard({required this.onRefresh});

  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) => MetaLiftCard(
    padding: const EdgeInsets.all(18),
    child: Column(
      children: [
        const Icon(
          Icons.inbox_outlined,
          size: 30,
          color: MetaLiftDesignTokens.secondaryText,
        ),
        const SizedBox(height: 8),
        const Text(
          'Chưa có lịch khảo sát',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 3),
        const Text(
          'Lịch được phân công sẽ xuất hiện tại đây.',
          textAlign: TextAlign.center,
          style: TextStyle(color: MetaLiftDesignTokens.secondaryText),
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: onRefresh,
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: const Text('Tải lại'),
        ),
      ],
    ),
  );
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => MetaLiftCard(
    color: MetaLiftDesignTokens.errorContainer,
    child: Row(
      children: [
        Expanded(
          child: Text(message, maxLines: 3, overflow: TextOverflow.ellipsis),
        ),
        IconButton(onPressed: onRetry, icon: const Icon(Icons.refresh_rounded)),
      ],
    ),
  );
}
