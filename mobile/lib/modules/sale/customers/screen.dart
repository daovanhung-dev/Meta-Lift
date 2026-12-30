import 'dart:async';

import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/sale/customers/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';

/// Danh sách khách hàng (Lead) được giao cho nhân viên Sale hiện tại.
class SaleCustomerListScreen extends StatefulWidget {
  /// Tạo màn danh sách khách hàng Sale.
  const SaleCustomerListScreen({
    required this.controller,
    required this.onCreateLead,
    required this.onOpenLead,
    super.key,
  });

  final SaleCustomersController controller;
  final Future<bool?> Function() onCreateLead;
  final ValueChanged<String> onOpenLead;

  @override
  State<SaleCustomerListScreen> createState() => _SaleCustomerListScreenState();
}

class _SaleCustomerListScreenState extends State<SaleCustomerListScreen> {
  final _searchController = TextEditingController();
  List<Map<String, Object?>> _records = const [];
  String _query = '';
  String _selectedPotential = 'Tất cả';
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final state = await widget.controller.loadFeature(
        'sale.leads',
        queryParameters: const {'page': 1, 'pageSize': 100},
      );
      if (mounted) {
        setState(() {
          _records = state.records;
          _error = state.error;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createLead() async {
    final created = await widget.onCreateLead();
    if (created == true && mounted) {
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final potentials = <String>{'Tất cả'};
    for (final row in _records) {
      final p = WorkspaceData.firstValue(row, const [
        'latestPotential',
        'potential',
        'potentialLevel',
        'initialPotential',
      ]);
      if (p.isNotEmpty) potentials.add(WorkspaceData.humanizeValue(p));
    }
    final filtered = _records
        .where((row) {
          final q = _query.trim().toLowerCase();
          final matchesQuery =
              q.isEmpty || row.values.join(' ').toLowerCase().contains(q);
          final p = WorkspaceData.firstValue(row, const [
            'latestPotential',
            'potential',
            'potentialLevel',
            'initialPotential',
          ]);
          final matchesPotential =
              _selectedPotential == 'Tất cả' ||
              WorkspaceData.humanizeValue(p) == _selectedPotential;
          return matchesQuery && matchesPotential;
        })
        .toList(growable: false);

    return MlPageScaffold(
      title: 'Khách hàng',
      subtitle: 'Danh sách khách hàng tiềm năng và lịch chăm sóc được giao.',
      showBackButton: false,
      onRefresh: _load,
      actions: [
        MlIconChip(
          icon: Icons.person_add_alt_1_rounded,
          tooltip: 'Tiếp nhận khách hàng mới',
          tinted: true,
          onPressed: _createLead,
        ),
        MlIconChip(
          icon: Icons.refresh_rounded,
          tooltip: 'Làm mới',
          onPressed: _loading ? null : _load,
        ),
      ],
      children: [
        MlSearchField(
          controller: _searchController,
          hintText: 'Tìm tên, số điện thoại hoặc địa chỉ',
          onChanged: (value) => setState(() => _query = value),
          onClear: () => setState(() => _query = ''),
        ),
        if (potentials.length > 1) ...[
          const SizedBox(height: MlSpacing.md),
          MlFilterBar<String>(
            options: [
              for (final p in potentials) MlSegmentOption(value: p, label: p),
            ],
            selected: _selectedPotential,
            onChanged: (value) => setState(() => _selectedPotential = value),
          ),
        ],
        const SizedBox(height: MlSpacing.md),
        MlButton(
          label: 'Tiếp nhận khách hàng mới',
          icon: Icons.person_add_alt_1_rounded,
          variant: MlButtonVariant.tonal,
          expand: true,
          onPressed: _createLead,
        ),
        const SizedBox(height: MlSpacing.lg),
        if (_loading && _records.isEmpty)
          const MlLoadingState(label: 'Đang tải danh sách khách hàng…')
        else if (_error != null && _records.isEmpty)
          MlErrorState(message: _error!, onRetry: _load)
        else if (filtered.isEmpty)
          const MlEmptyState(
            title: 'Chưa có khách hàng phù hợp',
            message: 'Tiếp nhận khách mới hoặc thay đổi từ khóa tìm kiếm.',
            icon: Icons.people_outline_rounded,
          )
        else ...[
          MlSectionHeader(
            'Khách hàng được giao',
            trailingText: '${filtered.length} hồ sơ',
          ),
          for (final row in filtered) ...[
            _LeadCard(
              row: row,
              onTap: () {
                final id = WorkspaceData.idFrom(row, 'leadId');
                if (id.isNotEmpty) widget.onOpenLead(id);
              },
            ),
            const SizedBox(height: MlSpacing.sm),
          ],
        ],
        if (_error != null && _records.isNotEmpty) ...[
          const SizedBox(height: MlSpacing.md),
          MlBanner(message: _error!, kind: MlStatusKind.error),
        ],
        if (filtered.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: MlSpacing.xs),
            child: Text(
              'Chạm vào từng khách hàng để mở hồ sơ chăm sóc CRM, cuộc gọi và báo giá.',
              textAlign: TextAlign.center,
              style: theme.typography.caption1.copyWith(
                color: colors.tertiaryLabel,
              ),
            ),
          ),
      ],
    );
  }
}

class _LeadCard extends StatelessWidget {
  const _LeadCard({required this.row, required this.onTap});

  final Map<String, Object?> row;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final name = WorkspaceData.firstValue(row, const [
      'fullName',
      'customerName',
      'displayName',
      'name',
    ]);
    final phone = WorkspaceData.firstValue(row, const ['phone', 'phoneMasked']);
    final address = WorkspaceData.firstValue(row, const [
      'address',
      'objective',
    ]);
    final potential = WorkspaceData.firstValue(row, const [
      'latestPotential',
      'potential',
      'potentialLevel',
      'initialPotential',
      'status',
    ]);
    final nextFollowUp = WorkspaceData.firstValue(row, const [
      'nextFollowUpAt',
      'nextVisitAt',
    ]);
    final displayName = name.isEmpty ? 'Khách hàng' : name;

    return MlCard(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MlAvatar(initials: MlAvatar.initialsFrom(displayName), size: 42),
          const SizedBox(width: MlSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.typography.headline.copyWith(
                          color: colors.label,
                        ),
                      ),
                    ),
                    if (potential.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      MlStatusBadge(
                        label: WorkspaceData.humanizeValue(potential),
                        kind: mlStatusKindFrom(potential),
                      ),
                    ],
                  ],
                ),
                if (phone.isNotEmpty || address.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    [
                      if (phone.isNotEmpty) phone,
                      if (address.isNotEmpty) address,
                    ].join(' • '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.typography.footnote.copyWith(
                      color: colors.secondaryLabel,
                    ),
                  ),
                ],
                if (nextFollowUp.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        Icons.schedule_rounded,
                        size: 14,
                        color: colors.accent,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'Hẹn chăm sóc: ${WorkspaceData.humanizeValue(nextFollowUp)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.caption1Emphasized.tabular
                              .copyWith(color: colors.accent),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 4),
          Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: colors.tertiaryLabel,
          ),
        ],
      ),
    );
  }
}
