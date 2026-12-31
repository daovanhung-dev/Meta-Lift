import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/shared/role_feature_controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_navigation_selection_scope.dart';

/// Định nghĩa field cho một form tạo/cập nhật được backend hỗ trợ.
class WorkspaceFormField {
  /// Tạo cấu hình một field và các quy tắc nhập liệu/hiển thị tương ứng.
  const WorkspaceFormField({
    required this.keyName,
    required this.label,
    this.hint,
    this.required = false,
    this.multiline = false,
    this.keyboardType,
    this.initialValue,
    this.obscure = false,
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.section,
    this.options,
    this.dateOnly = false,
    this.dateTime = false,
  });

  final String keyName;
  final String label;
  final String? hint;
  final bool required;
  final bool multiline;
  final TextInputType? keyboardType;
  final String? initialValue;
  final bool obscure;
  final bool autocorrect;
  final bool enableSuggestions;
  final String? section;
  final List<(String, String)>? options;
  final bool dateOnly;
  final bool dateTime;
}

/// Định nghĩa hành động form cho endpoint đã đăng ký.
class WorkspaceFormAction {
  /// Tạo cấu hình submit; endpoint phải nằm trong write allowlist controller.
  const WorkspaceFormAction({
    required this.label,
    required this.endpointKey,
    required this.fields,
    this.pathParameters = const {},
    this.dataOverrides = const {},
    this.pathParameterFields = const {},
    this.mapValues,
    this.icon = Icons.arrow_forward_rounded,
    this.notice,
  });

  final String label;
  final String endpointKey;
  final List<WorkspaceFormField> fields;
  final Map<String, String> pathParameters;
  final Map<String, Object?> dataOverrides;
  final Map<String, String> pathParameterFields;
  final Map<String, Object?> Function(Map<String, Object?> values)? mapValues;
  final IconData icon;
  final String? notice;
}

/// Trang API-backed dùng chung chuẩn Apple Liquid Glass cho danh sách, chi tiết và biểu mẫu.
class RoleFeatureScreen extends StatefulWidget {
  /// Tạo màn dùng chung với controller, route data và callback điều hướng.
  const RoleFeatureScreen({
    required this.controller,
    required this.title,
    required this.screenId,
    this.subtitle,
    this.endpointKey,
    this.pathParameters = const {},
    this.queryParameters,
    this.emptyTitle = 'Chưa có dữ liệu',
    this.emptyMessage = 'Dữ liệu sẽ xuất hiện tại đây khi có bản ghi phù hợp.',
    this.unavailableMessage,
    this.action,
    this.headerWidgets = const [],
    this.onOpenRecord,
    this.onSecondaryRecord,
    this.secondaryRecordLabel,
    this.footerWidgets = const [],
    this.stickyFooter,
    this.stickyAction = false,
    this.refreshRevision = 0,
    this.onActionCompleted,
    this.searchEnabled = false,
    this.onLogout,
    super.key,
  });

  final RoleFeatureController controller;
  final String title;
  final String screenId;
  final String? subtitle;
  final String? endpointKey;
  final Map<String, String> pathParameters;
  final Map<String, Object?>? queryParameters;
  final String emptyTitle;
  final String emptyMessage;
  final String? unavailableMessage;
  final WorkspaceFormAction? action;
  final List<Widget> headerWidgets;
  final ValueChanged<Map<String, Object?>>? onOpenRecord;
  final ValueChanged<Map<String, Object?>>? onSecondaryRecord;
  final String? secondaryRecordLabel;
  final List<Widget> footerWidgets;
  final Widget? stickyFooter;
  final bool stickyAction;
  final int refreshRevision;
  final FutureOr<void> Function()? onActionCompleted;
  final bool searchEnabled;
  final VoidCallback? onLogout;

  @override
  State<RoleFeatureScreen> createState() => _RoleFeatureScreenState();
}

class _RoleFeatureScreenState extends State<RoleFeatureScreen> {
  final TextEditingController _searchController = TextEditingController();
  Object? _data;
  List<Map<String, Object?>> _records = const [];
  Object? _error;
  bool _loading = true;
  bool _submitting = false;
  String _query = '';
  String _selectedStatus = 'Tất cả';
  String _selectedLeadAssignment = 'Tất cả';
  String _selectedLeadPotential = 'Tất cả';
  String _selectedLeadSource = 'Tất cả';
  int? _lastSelectedBranch;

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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final selectedBranch =
        WorkspaceNavigationSelectionScope.maybeSelectedBranchOf(context);
    final previousBranch = _lastSelectedBranch;
    _lastSelectedBranch = selectedBranch;
    if (previousBranch != null &&
        previousBranch != selectedBranch &&
        selectedBranch == 0 &&
        const {'S01', 'E01', 'G01'}.contains(widget.screenId)) {
      unawaited(_load());
    }
  }

  @override
  void didUpdateWidget(covariant RoleFeatureScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.endpointKey != widget.endpointKey ||
        !mapEquals(oldWidget.pathParameters, widget.pathParameters) ||
        !mapEquals(
          oldWidget.queryParameters ?? const {},
          widget.queryParameters ?? const {},
        ) ||
        oldWidget.refreshRevision != widget.refreshRevision) {
      unawaited(_load());
    }
  }

  Future<void> _load() async {
    if (widget.endpointKey == null) {
      if (mounted) {
        setState(() {
          _loading = false;
          _data = null;
          _records = const [];
          _error = null;
        });
      }
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final state = await widget.controller.loadFeature(
        widget.endpointKey!,
        pathParameters: widget.pathParameters,
        queryParameters: widget.queryParameters,
      );
      if (mounted) {
        setState(() {
          _data = state.data;
          _records = state.records;
          _error = state.error;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _runAction() async {
    final action = widget.action;
    if (action == null || _submitting) return;
    final result = await Navigator.of(context).push<Map<String, Object?>>(
      MaterialPageRoute(
        builder: (context) => _WorkspaceActionPage(action: action),
      ),
    );
    if (result == null) return;
    setState(() => _submitting = true);
    try {
      final pathParameters = <String, String>{...action.pathParameters};
      final bodyValues = Map<String, Object?>.of(result);
      for (final entry in action.pathParameterFields.entries) {
        final value = bodyValues.remove(entry.value);
        if (value != null) pathParameters[entry.key] = value.toString();
      }
      final mappedData = action.mapValues?.call(bodyValues) ?? bodyValues;
      await widget.controller.submit(
        action.endpointKey,
        pathParameters: pathParameters,
        data: {...action.dataOverrides, ...mappedData},
      );
      if (mounted) {
        showMlToast(
          context,
          '${action.label} đã được máy chủ tiếp nhận.',
          kind: MlStatusKind.success,
        );
      }
      await _load();
      await widget.onActionCompleted?.call();
    } catch (error) {
      if (mounted) {
        showMlToast(context, error.toString(), kind: MlStatusKind.error);
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final rows = _records;
    final statusValues = _statusValues(rows);
    final potentialValues = _facetValues(rows, const [
      'potential',
      'potentialLevel',
    ]);
    final sourceValues = _facetValues(rows, const ['source', 'sourceName']);
    final filteredRows = rows
        .where((row) {
          final matchesQuery =
              _query.trim().isEmpty ||
              row.values
                  .join(' ')
                  .toLowerCase()
                  .contains(_query.trim().toLowerCase());
          final status = WorkspaceData.firstValue(row, _statusKeys);
          final matchesStatus =
              _selectedStatus == 'Tất cả' ||
              WorkspaceData.humanizeValue(status) == _selectedStatus;
          final assignedSale = WorkspaceData.firstValue(row, const [
            'saleId',
            'saleDisplayName',
          ]).isNotEmpty;
          final matchesAssignment =
              widget.screenId != 'A09' ||
              _selectedLeadAssignment == 'Tất cả' ||
              (_selectedLeadAssignment == 'Đang chăm sóc' && assignedSale) ||
              (_selectedLeadAssignment == 'Chưa phân công' && !assignedSale);
          final potential = WorkspaceData.firstValue(row, const [
            'potential',
            'potentialLevel',
          ]);
          final matchesPotential =
              widget.screenId != 'A09' ||
              _selectedLeadPotential == 'Tất cả' ||
              WorkspaceData.humanizeValue(potential) == _selectedLeadPotential;
          final source = WorkspaceData.firstValue(row, const [
            'source',
            'sourceName',
          ]);
          final matchesSource =
              widget.screenId != 'A09' ||
              _selectedLeadSource == 'Tất cả' ||
              WorkspaceData.humanizeValue(source) == _selectedLeadSource;
          return matchesQuery &&
              matchesStatus &&
              matchesAssignment &&
              matchesPotential &&
              matchesSource;
        })
        .toList(growable: false);

    return MlPageScaffold(
      title: widget.title,
      subtitle: widget.subtitle,
      onRefresh: widget.endpointKey == null ? null : _load,
      actions: [
        if (widget.endpointKey != null)
          MlIconChip(
            icon: Icons.refresh_rounded,
            tooltip: 'Làm mới',
            onPressed: _loading ? null : _load,
          ),
      ],
      stickyBottom:
          widget.stickyFooter ??
          (widget.stickyAction && widget.action != null
              ? MlGlassSurface(
                  variant: MlGlassVariant.text,
                  borderRadius: MlShapes.pillRadius,
                  padding: const EdgeInsets.all(6),
                  child: MlButton(
                    label: widget.action!.label,
                    icon: widget.action!.icon,
                    isBusy: _submitting,
                    expand: true,
                    onPressed: _runAction,
                  ),
                )
              : null),
      children: [
        ...widget.headerWidgets,
        if (widget.unavailableMessage != null) ...[
          WorkspaceUnavailableCard(message: widget.unavailableMessage!),
          const SizedBox(height: MlSpacing.md),
        ],
        if (widget.searchEnabled) ...[
          MlSearchField(
            controller: _searchController,
            hintText: _searchHint,
            onChanged: (value) => setState(() => _query = value),
            onClear: () => setState(() => _query = ''),
          ),
          const SizedBox(height: MlSpacing.md),
        ],
        if (statusValues.length > 1) ...[
          MlFilterBar<String>(
            options: [
              for (final v in statusValues) MlSegmentOption(value: v, label: v),
            ],
            selected: _selectedStatus,
            onChanged: (v) => setState(() => _selectedStatus = v),
          ),
          const SizedBox(height: MlSpacing.md),
        ],
        if (widget.screenId == 'A09') ...[
          _ChoiceFilterRow(
            label: 'Phân công',
            values: const ['Tất cả', 'Chưa phân công', 'Đang chăm sóc'],
            selected: _selectedLeadAssignment,
            onSelected: (value) =>
                setState(() => _selectedLeadAssignment = value),
          ),
          if (potentialValues.length > 1) ...[
            const SizedBox(height: MlSpacing.sm),
            _ChoiceFilterRow(
              label: 'Tiềm năng',
              values: ['Tất cả', ...potentialValues],
              selected: _selectedLeadPotential,
              onSelected: (value) =>
                  setState(() => _selectedLeadPotential = value),
            ),
          ],
          if (sourceValues.length > 1) ...[
            const SizedBox(height: MlSpacing.sm),
            _ChoiceFilterRow(
              label: 'Nguồn',
              values: ['Tất cả', ...sourceValues],
              selected: _selectedLeadSource,
              onSelected: (value) =>
                  setState(() => _selectedLeadSource = value),
            ),
          ],
          const SizedBox(height: MlSpacing.md),
        ],
        if (_loading)
          const MlLoadingState()
        else if (_error != null)
          MlErrorState(message: _error.toString(), onRetry: _load)
        else if (widget.endpointKey == null && widget.action != null)
          ..._renderForm(const <String, Object?>{})
        else if (widget.endpointKey == null)
          MlEmptyState(
            title: widget.emptyTitle,
            message: widget.emptyMessage,
            icon: Icons.info_outline_rounded,
          )
        else if (rows.isNotEmpty ||
            (_data is Map && _scalarFields(_data).isNotEmpty))
          ..._renderData(rows, filteredRows)
        else
          MlEmptyState(title: widget.emptyTitle, message: widget.emptyMessage),
        if (widget.action != null &&
            !widget.stickyAction &&
            !const {'G04', 'S07', 'E07'}.contains(widget.screenId)) ...[
          const SizedBox(height: MlSpacing.lg),
          if (widget.action!.notice != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                widget.action!.notice!,
                style: theme.typography.footnote.copyWith(
                  color: colors.secondaryLabel,
                ),
              ),
            ),
          MlButton(
            label: widget.action!.label,
            icon: widget.action!.icon,
            isBusy: _submitting,
            expand: true,
            onPressed: _runAction,
          ),
        ],
        ...widget.footerWidgets,
        if (widget.onLogout != null) ...[
          const SizedBox(height: MlSpacing.lg),
          MlButton(
            label: 'Đăng xuất',
            icon: Icons.logout_rounded,
            variant: MlButtonVariant.destructive,
            expand: true,
            onPressed: widget.onLogout,
          ),
        ],
      ],
    );
  }

  List<Widget> _renderData(
    List<Map<String, Object?>> rows,
    List<Map<String, Object?>> filteredRows,
  ) {
    final data = _data;
    final hasList = rows.length > 1 || _isListResponse(data);
    final detail = data is Map
        ? WorkspaceData.asMap(data)
        : rows.length == 1
        ? rows.single
        : const <String, Object?>{};
    if (const {'S01', 'A08', 'E01', 'G01', 'S04'}.contains(widget.screenId)) {
      return _renderDashboard(detail, filteredRows);
    }
    if (const {'G02', 'E03', 'E08'}.contains(widget.screenId)) {
      return hasList
          ? _renderTimelineList(filteredRows)
          : _renderTimelineDetail(detail);
    }
    if (widget.screenId == 'G04') return _renderFeedback(detail);
    if (hasList) return _renderList(filteredRows);
    if (widget.screenId == 'G03') return _renderContactDetail(detail);
    if (detail.isEmpty) return const [];
    return switch (widget.screenId) {
      'G05' || 'E09' => _renderReadOnly(detail),
      'S07' || 'E07' => _renderForm(detail),
      _ => _renderDetail(detail),
    };
  }

  List<Widget> _renderTimelineList(List<Map<String, Object?>> rows) {
    if (rows.isEmpty) {
      return const [
        MlEmptyState(
          title: 'Chưa có mốc cập nhật',
          message: 'Các mốc sẽ xuất hiện khi hệ thống ghi nhận hoạt động.',
          icon: Icons.timeline_outlined,
        ),
      ];
    }
    return [
      WorkspaceHeroCard(
        eyebrow: _detailEyebrow,
        title: _timelineTitle,
        message: 'Tiến độ chi tiết được đồng bộ trực tiếp từ hệ thống.',
      ),
      const SizedBox(height: MlSpacing.lg),
      WorkspaceTimeline(items: rows, onTap: widget.onOpenRecord),
    ];
  }

  List<Widget> _renderList(List<Map<String, Object?>> rows) {
    if (rows.isEmpty) {
      return const [
        MlEmptyState(
          title: 'Không có kết quả phù hợp',
          message: 'Hãy đổi từ khóa hoặc bộ lọc rồi thử lại.',
        ),
      ];
    }
    final title = switch (widget.screenId) {
      'A09' => 'Phân phối data',
      'S02' => 'Khách hàng được giao',
      'S03' => 'Hợp đồng và yêu cầu ký',
      'S06' => 'Tiến độ bàn giao',
      'E02' => 'Công trình được giao',
      'E06' || 'G05' || 'E09' => 'Lịch bảo trì',
      'S08' => 'Nhật ký khách hàng',
      _ => '${rows.length} kết quả',
    };
    return [
      MlSectionHeader(title),
      for (final row in rows)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: WorkspaceRecordCard(
            data: row,
            screenId: widget.screenId,
            onTap: widget.onOpenRecord == null
                ? null
                : () => widget.onOpenRecord!(row),
            onSecondaryTap: widget.onSecondaryRecord == null
                ? null
                : () => widget.onSecondaryRecord!(row),
            secondaryActionLabel: widget.secondaryRecordLabel,
          ),
        ),
    ];
  }

  List<Widget> _renderDashboard(
    Map<String, Object?> detail,
    List<Map<String, Object?>> rows,
  ) {
    final headline = WorkspaceData.firstValue(detail, const [
      'displayName',
      'projectName',
      'customerName',
      'title',
      'name',
    ]);
    final metrics = _numericFields(detail);
    final nested = _nestedFields(detail);
    return [
      WorkspaceHeroCard(
        eyebrow: _dashboardEyebrow,
        title: headline.isNotEmpty ? headline : widget.title,
        message: rows.isNotEmpty
            ? 'Có ${rows.length} mục cần theo dõi trong dữ liệu hiện tại.'
            : _dashboardMessage,
        status: WorkspaceData.firstValue(detail, const ['status', 'stage']),
      ),
      if (metrics.isNotEmpty) ...[
        const SizedBox(height: MlSpacing.md),
        WorkspaceMetricGrid(fields: metrics.take(4).toList()),
      ],
      if (rows.isNotEmpty) ...[
        const SizedBox(height: MlSpacing.lg),
        MlSectionHeader(_dashboardListTitle),
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: WorkspaceRecordCard(
              data: row,
              screenId: widget.screenId,
              onTap: widget.onOpenRecord == null
                  ? null
                  : () => widget.onOpenRecord!(row),
              onSecondaryTap: widget.onSecondaryRecord == null
                  ? null
                  : () => widget.onSecondaryRecord!(row),
              secondaryActionLabel: widget.secondaryRecordLabel,
            ),
          ),
      ] else if (nested.isNotEmpty) ...[
        const SizedBox(height: MlSpacing.lg),
        MlSectionHeader(_dashboardListTitle),
        for (final row in nested)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: WorkspaceRecordCard(
              data: row,
              screenId: widget.screenId,
              onTap: widget.onOpenRecord == null
                  ? null
                  : () => widget.onOpenRecord!(row),
            ),
          ),
      ],
      if (metrics.isEmpty && rows.isEmpty && nested.isEmpty) ...[
        const SizedBox(height: MlSpacing.md),
        WorkspaceSummaryCard(fields: _scalarFields(detail)),
      ],
    ];
  }

  List<Widget> _renderFeedback(Map<String, Object?> detail) {
    final fields = _scalarFields(detail);
    final nested = _nestedFields(detail);
    final visitTitle = WorkspaceData.firstValue(detail, const [
      'purpose',
      'visitType',
      'projectName',
      'siteName',
      'title',
    ]);
    final feedback = nested
        .where(
          (item) => item.containsKey('rating') || item.containsKey('comment'),
        )
        .toList();
    return [
      WorkspaceHeroCard(
        eyebrow: 'Trải nghiệm khách hàng',
        title: visitTitle.ifEmpty('Đánh giá dịch vụ'),
        message: WorkspaceData.firstValue(detail, const [
          'address',
          'scheduledAt',
          'visitedAt',
        ]),
        status: WorkspaceData.firstValue(detail, const ['status']),
      ),
      if (fields.isNotEmpty) ...[
        const SizedBox(height: MlSpacing.md),
        const MlSectionHeader('Buổi làm việc'),
        WorkspaceSummaryCard(fields: fields),
      ],
      if (feedback.isNotEmpty) ...[
        const SizedBox(height: MlSpacing.lg),
        const MlSectionHeader('Đánh giá đã gửi'),
        for (final item in feedback) ...[
          _WorkspaceFeedbackCard(data: item),
          const SizedBox(height: 8),
        ],
      ],
      if (widget.action != null && !widget.stickyAction) ...[
        const SizedBox(height: MlSpacing.lg),
        WorkspaceFormLaunchCard(
          action: widget.action!,
          onPressed: _runAction,
          isBusy: _submitting,
        ),
      ],
    ];
  }

  List<Widget> _renderDetail(Map<String, Object?> detail) {
    final fields = _scalarFields(detail);
    final nested = _nestedFields(detail);
    return [
      WorkspaceHeroCard(
        eyebrow: _detailEyebrow,
        title: WorkspaceData.firstValue(detail, const [
          'displayName',
          'projectName',
          'customerName',
          'leadName',
          'name',
          'title',
          'code',
        ]).ifEmpty(widget.title),
        message: WorkspaceData.firstValue(detail, const [
          'address',
          'objective',
          'description',
        ]),
        status: WorkspaceData.firstValue(detail, const ['status', 'stage']),
      ),
      if (fields.isNotEmpty) ...[
        const SizedBox(height: MlSpacing.lg),
        MlSectionHeader(_detailSectionTitle),
        WorkspaceSummaryCard(fields: fields),
      ],
      if (nested.isNotEmpty) ...[
        const SizedBox(height: MlSpacing.lg),
        MlSectionHeader(_timelineTitle),
        WorkspaceTimeline(items: nested, onTap: widget.onOpenRecord),
      ],
    ];
  }

  List<Widget> _renderTimelineDetail(Map<String, Object?> detail) {
    final timeline = _nestedFields(detail);
    final fields = _scalarFields(detail);
    final message = WorkspaceData.firstValue(detail, const [
      'stage',
      'status',
      'description',
    ]);
    return [
      WorkspaceHeroCard(
        eyebrow: _detailEyebrow,
        title: WorkspaceData.firstValue(detail, const [
          'projectName',
          'customerName',
          'name',
          'title',
          'code',
        ]).ifEmpty(widget.title),
        message: WorkspaceData.humanizeValue(message),
        status: WorkspaceData.firstValue(detail, const ['status', 'stage']),
        progress: _progressValue(detail),
      ),
      if (fields.isNotEmpty) ...[
        const SizedBox(height: MlSpacing.md),
        WorkspaceSummaryCard(fields: fields),
      ],
      const SizedBox(height: MlSpacing.lg),
      MlSectionHeader(_timelineTitle),
      if (timeline.isEmpty)
        const MlEmptyState(
          title: 'Chưa có mốc cập nhật',
          message: 'Các mốc sẽ xuất hiện khi công trình có cập nhật mới.',
          icon: Icons.timeline_outlined,
        )
      else
        WorkspaceTimeline(items: timeline, onTap: widget.onOpenRecord),
    ];
  }

  List<Widget> _renderContactDetail(Map<String, Object?> detail) {
    final fields = _scalarFields(detail);
    final contact = WorkspaceData.firstValue(detail, const [
      'technicianName',
      'displayName',
      'fullName',
      'name',
    ]);
    return [
      WorkspaceHeroCard(
        eyebrow: 'Đội ngũ phụ trách',
        title: contact.ifEmpty('Kỹ thuật viên'),
        message: WorkspaceData.firstValue(detail, const [
          'phone',
          'serviceName',
          'projectName',
        ]),
        status: 'ACTIVE',
      ),
      if (fields.isNotEmpty) ...[
        const SizedBox(height: MlSpacing.lg),
        const MlSectionHeader('Thông tin liên hệ'),
        WorkspaceSummaryCard(fields: fields),
      ],
    ];
  }

  List<Widget> _renderReadOnly(Map<String, Object?> detail) {
    final fields = _scalarFields(detail);
    final nested = _nestedFields(detail);
    return [
      WorkspaceHeroCard(
        eyebrow: 'Thông tin hồ sơ',
        title: WorkspaceData.firstValue(detail, const [
          'projectName',
          'serviceName',
          'name',
          'title',
          'code',
        ]).ifEmpty(widget.title),
        message: WorkspaceData.firstValue(detail, const [
          'description',
          'address',
          'stage',
        ]),
        status: WorkspaceData.firstValue(detail, const ['status', 'stage']),
      ),
      if (fields.isNotEmpty) ...[
        const SizedBox(height: MlSpacing.lg),
        const MlSectionHeader('Thông tin hiện có'),
        WorkspaceSummaryCard(fields: fields),
      ],
      if (nested.isNotEmpty) ...[
        const SizedBox(height: MlSpacing.lg),
        WorkspaceTimeline(items: nested, onTap: widget.onOpenRecord),
      ],
    ];
  }

  List<Widget> _renderForm(Map<String, Object?> detail) {
    final fields = _scalarFields(detail);
    return [
      WorkspaceHeroCard(
        eyebrow: widget.screenId == 'E07'
            ? 'Khảo sát công trình'
            : 'Tiếp nhận khách hàng',
        title: widget.title,
        message: widget.subtitle ?? '',
        status: WorkspaceData.firstValue(detail, const ['status']),
      ),
      if (fields.isNotEmpty) ...[
        const SizedBox(height: MlSpacing.md),
        WorkspaceSummaryCard(fields: fields),
      ],
      if (widget.action != null && !widget.stickyAction) ...[
        const SizedBox(height: MlSpacing.lg),
        WorkspaceFormLaunchCard(
          action: widget.action!,
          onPressed: _runAction,
          isBusy: _submitting,
        ),
      ],
    ];
  }

  List<MapEntry<String, Object?>> _numericFields(Map<String, Object?> value) =>
      value.entries
          .where((entry) => entry.value is num)
          .toList(growable: false);

  List<String> _statusValues(List<Map<String, Object?>> rows) {
    final values = <String>{'Tất cả'};
    for (final row in rows) {
      final status = WorkspaceData.firstValue(row, _statusKeys);
      if (status.isNotEmpty) values.add(WorkspaceData.humanizeValue(status));
    }
    return values.toList(growable: false);
  }

  List<String> get _statusKeys => switch (widget.screenId) {
    'A09' => const ['status'],
    'S02' => const [
      'latestPotential',
      'potential',
      'potentialLevel',
      'initialPotential',
    ],
    'E02' => const ['stage'],
    'E06' || 'E09' || 'G05' => const ['status'],
    'S03' || 'S06' || 'S08' => const ['status', 'stage'],
    _ => const ['status', 'stage'],
  };

  List<String> _facetValues(
    List<Map<String, Object?>> rows,
    List<String> keys,
  ) {
    final values = <String>{};
    for (final row in rows) {
      final value = WorkspaceData.firstValue(row, keys);
      if (value.isNotEmpty) values.add(WorkspaceData.humanizeValue(value));
    }
    return values.toList(growable: false)..sort();
  }

  double? _progressValue(Map<String, Object?> detail) {
    final value =
        detail['progressPercent'] ??
        detail['progress'] ??
        detail['completionRate'];
    if (value is num) return value.toDouble().clamp(0, 100);
    return null;
  }

  String get _searchHint => switch (widget.screenId) {
    'A09' || 'S02' || 'S08' => 'Tìm khách hàng',
    'S03' || 'S06' => 'Tìm hợp đồng hoặc yêu cầu',
    'E02' => 'Tìm công trình',
    'E06' || 'E09' || 'G05' => 'Tìm lịch bảo trì',
    _ => 'Tìm kiếm',
  };

  String get _dashboardEyebrow => switch (widget.screenId) {
    'S01' => 'Hiệu quả chăm sóc khách hàng',
    'S04' => 'Hiệu suất cá nhân',
    'E01' => 'Công việc kỹ thuật',
    'G01' => 'Dự án đang theo dõi',
    _ => 'Tổng quan vận hành',
  };

  String get _dashboardMessage => switch (widget.screenId) {
    'S01' => 'Lịch chăm sóc, khách hàng và hợp đồng trong phạm vi tài khoản.',
    'S04' => 'Các chỉ số được lấy từ dữ liệu Sale hiện có.',
    'E01' => 'Lịch khảo sát, công trình và bảo trì được giao.',
    'G01' => 'Tiến độ và lịch hẹn của dự án đã liên kết.',
    _ => 'Số liệu tổng hợp mới nhất.',
  };

  String get _dashboardListTitle => switch (widget.screenId) {
    'S01' => 'Lịch chăm sóc hôm nay',
    'S04' => 'Bằng chứng và đánh giá',
    'E01' => 'Việc cần xử lý',
    'G01' => 'Dự án của bạn',
    _ => 'Dữ liệu gần đây',
  };

  String get _detailEyebrow => switch (widget.screenId) {
    'S08' => 'Hồ sơ khách hàng',
    'S06' => 'Bàn giao dự án',
    'S03' => 'Hợp đồng',
    _ => 'Thông tin chi tiết',
  };

  String get _detailSectionTitle => switch (widget.screenId) {
    'S08' => 'Thông tin khách hàng',
    'S06' => 'Thông tin bàn giao',
    'S03' => 'Thông tin hợp đồng',
    _ => 'Chi tiết',
  };

  String get _timelineTitle => switch (widget.screenId) {
    'G02' => 'Tiến độ thi công',
    'E03' => 'Nhật ký công trình',
    'E08' => 'Các hạng mục báo cáo',
    _ => 'Lịch sử cập nhật',
  };

  bool _isListResponse(Object? data) => WorkspaceData.hasRecordList(data);

  Map<String, Object?> _scalarFields(Object? value) {
    if (value is! Map) return const {};
    const hidden = {
      'id',
      'userId',
      'employeeId',
      'adminId',
      'technicianId',
      'saleId',
      'projectId',
      'leadId',
      'siteId',
      'requestId',
      'recordId',
      'communicationId',
      'conversationId',
      'evaluationId',
      'findingId',
      'insightId',
      'scheduleId',
      'installationPlanId',
      'milestoneId',
      'itemId',
      'createdAt',
      'updatedAt',
      'asOf',
    };
    return {
      for (final entry in value.entries)
        if (!hidden.contains(entry.key) &&
            entry.value != null &&
            entry.value is! Map &&
            entry.value is! List)
          entry.key.toString(): entry.value,
    };
  }

  List<Map<String, Object?>> _nestedFields(Map<String, Object?> value) {
    final result = <Map<String, Object?>>[];
    for (final entry in value.entries) {
      if (entry.value is Map) {
        result.add(Map<String, Object?>.from(entry.value as Map));
      } else if (entry.value is List) {
        for (final item in entry.value as List) {
          if (item is Map) result.add(Map<String, Object?>.from(item));
        }
      }
    }
    return result;
  }
}

class _ChoiceFilterRow extends StatelessWidget {
  const _ChoiceFilterRow({
    required this.label,
    required this.values,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final List<String> values;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.typography.caption1Emphasized.copyWith(
            color: theme.colors.secondaryLabel,
          ),
        ),
        const SizedBox(height: 6),
        MlFilterBar<String>(
          options: [
            for (final v in values) MlSegmentOption(value: v, label: v),
          ],
          selected: selected,
          onChanged: onSelected,
        ),
      ],
    );
  }
}

/// Dialog form chuẩn Apple Liquid Glass dùng controller cục bộ.
class WorkspaceActionDialog extends StatefulWidget {
  const WorkspaceActionDialog({required this.action, super.key});

  final WorkspaceFormAction action;

  @override
  State<WorkspaceActionDialog> createState() => _WorkspaceActionDialogState();
}

class _WorkspaceActionDialogState extends State<WorkspaceActionDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _controllers = {};

  @override
  void initState() {
    super.initState();
    for (final field in widget.action.fields) {
      _controllers[field.keyName] = TextEditingController(
        text: field.initialValue,
      );
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MlAlertDialog(
    title: widget.action.label,
    content: Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final field in widget.action.fields) ...[
            MlTextField(
              controller: _controllers[field.keyName]!,
              label: field.label,
              hint: field.hint,
              keyboardType: field.keyboardType,
              maxLines: field.multiline ? 3 : 1,
              obscureText: field.obscure,
              autocorrect: field.autocorrect,
              enableSuggestions: field.enableSuggestions,
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isEmpty) {
                  return field.required
                      ? 'Trường này không được để trống.'
                      : null;
                }
                if (field.keyName == 'nationalId' &&
                    !RegExp(r'^(\d{9}|\d{12})$').hasMatch(text)) {
                  return 'CCCD phải gồm 9 hoặc 12 chữ số.';
                }
                if (field.keyboardType == TextInputType.number &&
                    field.keyName != 'nationalId' &&
                    int.tryParse(text) == null) {
                  return 'Nhập một số nguyên hợp lệ.';
                }
                return null;
              },
            ),
            const SizedBox(height: MlSpacing.sm),
          ],
        ],
      ),
    ),
    actions: [
      MlButton(
        label: 'Đóng',
        variant: MlButtonVariant.ghost,
        onPressed: () => Navigator.pop(context),
      ),
      MlButton(
        label: 'Gửi',
        onPressed: () {
          if (!_formKey.currentState!.validate()) return;
          Navigator.pop(context, {
            for (final field in widget.action.fields)
              if (_controllers[field.keyName]!.text.trim().isNotEmpty)
                field.keyName: _parseFieldValue(
                  field,
                  _controllers[field.keyName]!.text.trim(),
                ),
          });
        },
      ),
    ],
  );

  Object _parseFieldValue(WorkspaceFormField field, String value) =>
      field.keyboardType == TextInputType.number &&
          field.keyName != 'nationalId'
      ? int.parse(value)
      : value;
}

class _WorkspaceActionPage extends StatefulWidget {
  const _WorkspaceActionPage({required this.action});

  final WorkspaceFormAction action;

  @override
  State<_WorkspaceActionPage> createState() => _WorkspaceActionPageState();
}

class _WorkspaceActionPageState extends State<_WorkspaceActionPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, String?> _selections = {};
  final Map<String, DateTime?> _dateValues = {};
  int? _rating;
  String? _ratingError;

  @override
  void initState() {
    super.initState();
    for (final field in widget.action.fields) {
      _controllers[field.keyName] = TextEditingController(
        text: field.initialValue,
      );
      if (field.dateOnly || field.dateTime) {
        final date = DateTime.tryParse(field.initialValue ?? '');
        _dateValues[field.keyName] = date;
        _controllers[field.keyName]!.text = date == null
            ? ''
            : _displayDate(date, includeTime: field.dateTime);
      }
      if (field.options != null) {
        _selections[field.keyName] = field.initialValue;
      }
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.ml.colors;
    return MlPageScaffold(
      title: widget.action.label,
      subtitle:
          widget.action.notice ?? 'Kiểm tra thông tin trước khi gửi yêu cầu.',
      maxWidth: 620,
      stickyBottom: MlGlassSurface(
        variant: MlGlassVariant.text,
        borderRadius: MlShapes.pillRadius,
        padding: const EdgeInsets.all(6),
        child: Row(
          children: [
            Expanded(
              child: MlButton(
                label: 'Hủy',
                variant: MlButtonVariant.secondary,
                onPressed: () => Navigator.pop(context),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: MlButton(
                label: 'Gửi yêu cầu',
                icon: widget.action.icon,
                onPressed: _submit,
              ),
            ),
          ],
        ),
      ),
      children: [
        Form(
          key: _formKey,
          child: MlCard(
            radius: MlShapes.radiusPanel,
            padding: const EdgeInsets.all(MlSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final entry in widget.action.fields.asMap().entries) ...[
                  if (entry.value.section != null &&
                      (entry.key == 0 ||
                          widget.action.fields[entry.key - 1].section !=
                              entry.value.section)) ...[
                    if (entry.key > 0) const SizedBox(height: MlSpacing.sm),
                    MlSectionHeader(entry.value.section!),
                  ],
                  if (entry.value.options != null)
                    DropdownButtonFormField<String>(
                      initialValue: _selections[entry.value.keyName],
                      dropdownColor: colors.surface,
                      decoration: InputDecoration(
                        labelText: entry.value.required
                            ? '${entry.value.label} *'
                            : entry.value.label,
                      ),
                      items: [
                        for (final option in entry.value.options!)
                          DropdownMenuItem<String>(
                            value: option.$1,
                            child: Text(option.$2),
                          ),
                      ],
                      onChanged: (value) => setState(
                        () => _selections[entry.value.keyName] = value,
                      ),
                      validator: (value) =>
                          entry.value.required && value == null
                          ? 'Vui lòng chọn ${entry.value.label.toLowerCase()}.'
                          : null,
                    )
                  else if (entry.value.keyName == 'rating')
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.value.label,
                          style: context.ml.typography.subheadEmphasized
                              .copyWith(color: colors.label),
                        ),
                        const SizedBox(height: 8),
                        MlStarRatingInput(
                          rating: _rating ?? 0,
                          onChanged: (value) => setState(() {
                            _rating = value;
                            _ratingError = null;
                          }),
                        ),
                        if (_ratingError != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            _ratingError!,
                            style: context.ml.typography.caption1.copyWith(
                              color: colors.error,
                            ),
                          ),
                        ],
                      ],
                    )
                  else
                    MlTextField(
                      controller: _controllers[entry.value.keyName]!,
                      label: entry.value.required
                          ? '${entry.value.label} *'
                          : entry.value.label,
                      hint: entry.value.hint,
                      readOnly: entry.value.dateOnly || entry.value.dateTime,
                      onTap: entry.value.dateOnly
                          ? () => _chooseDate(entry.value.keyName)
                          : entry.value.dateTime
                          ? () => _chooseDateTime(entry.value.keyName)
                          : null,
                      keyboardType: entry.value.keyboardType,
                      maxLines: entry.value.multiline ? 4 : 1,
                      minLines: entry.value.multiline ? 3 : 1,
                      obscureText: entry.value.obscure,
                      autocorrect: entry.value.autocorrect,
                      enableSuggestions: entry.value.enableSuggestions,
                      textInputAction: entry.value.multiline
                          ? TextInputAction.newline
                          : TextInputAction.next,
                      suffixIcon: entry.value.dateOnly || entry.value.dateTime
                          ? Icon(
                              Icons.calendar_month_outlined,
                              color: colors.secondaryLabel,
                            )
                          : null,
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.isEmpty && entry.value.required) {
                          return 'Vui lòng nhập ${entry.value.label.toLowerCase()}.';
                        }
                        if (text.isEmpty) return null;
                        if (entry.value.keyName == 'nationalId' &&
                            !RegExp(r'^(\d{9}|\d{12})$').hasMatch(text)) {
                          return 'CCCD phải gồm 9 hoặc 12 chữ số.';
                        }
                        if (entry.value.keyboardType == TextInputType.number &&
                            entry.value.keyName != 'nationalId' &&
                            int.tryParse(text) == null) {
                          return 'Nhập một số nguyên hợp lệ.';
                        }
                        return null;
                      },
                    ),
                  const SizedBox(height: MlSpacing.md),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (widget.action.fields.any((field) => field.keyName == 'rating') &&
        _rating == null) {
      setState(() => _ratingError = 'Chọn số sao trước khi gửi.');
      return;
    }
    Navigator.pop(context, {
      for (final field in widget.action.fields)
        if (field.keyName == 'rating' && _rating != null)
          field.keyName: _rating
        else if (field.options != null && _selections[field.keyName] != null)
          field.keyName: _selections[field.keyName]
        else if (field.dateOnly && _dateValues[field.keyName] != null)
          field.keyName: _dateOnlyValue(_dateValues[field.keyName]!)
        else if (field.dateTime && _dateValues[field.keyName] != null)
          field.keyName: _dateTimeValue(_dateValues[field.keyName]!)
        else if (_controllers[field.keyName]!.text.trim().isNotEmpty)
          field.keyName: _parseFieldValue(
            field,
            _controllers[field.keyName]!.text.trim(),
          ),
    });
  }

  Object _parseFieldValue(WorkspaceFormField field, String value) =>
      field.keyboardType == TextInputType.number &&
          field.keyName != 'nationalId'
      ? int.parse(value)
      : value;

  Future<void> _chooseDate(String key) async {
    final controller = _controllers[key];
    if (controller == null) return;
    final current = _dateValues[key];
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? today,
      firstDate: DateTime(today.year - 5),
      lastDate: DateTime(today.year + 10),
    );
    if (picked == null) return;
    _dateValues[key] = DateTime(picked.year, picked.month, picked.day);
    controller.text = _displayDate(_dateValues[key]!);
  }

  Future<void> _chooseDateTime(String key) async {
    final controller = _controllers[key];
    if (controller == null) return;
    final current = _dateValues[key];
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: current ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 10),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: current == null
          ? TimeOfDay.fromDateTime(now)
          : TimeOfDay.fromDateTime(current),
    );
    if (time == null) return;
    final value = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    _dateValues[key] = value;
    controller.text = _displayDate(value, includeTime: true);
  }

  String _displayDate(DateTime value, {bool includeTime = false}) {
    final date =
        '${value.day.toString().padLeft(2, '0')}/'
        '${value.month.toString().padLeft(2, '0')}/'
        '${value.year.toString().padLeft(4, '0')}';
    if (!includeTime) return date;
    return '$date • ${value.hour.toString().padLeft(2, '0')}:'
        '${value.minute.toString().padLeft(2, '0')}';
  }

  String _dateOnlyValue(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';

  String _dateTimeValue(DateTime value) {
    final offset = value.timeZoneOffset;
    final sign = offset.isNegative ? '-' : '+';
    final totalMinutes = offset.inMinutes.abs();
    final hours = (totalMinutes ~/ 60).toString().padLeft(2, '0');
    final minutes = (totalMinutes % 60).toString().padLeft(2, '0');
    return '${value.toIso8601String()}$sign$hours:$minutes';
  }
}

/// Thẻ hero bọc sang `MlHeroCard` chuẩn Apple Liquid Glass.
class WorkspaceHeroCard extends StatelessWidget {
  const WorkspaceHeroCard({
    required this.eyebrow,
    required this.title,
    this.message = '',
    this.status,
    this.progress,
    super.key,
  });

  final String eyebrow;
  final String title;
  final String message;
  final String? status;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final colors = context.ml.colors;
    return MlHeroCard(
      eyebrow: eyebrow,
      title: title,
      subtitle: message.isEmpty ? null : message,
      trailing: status != null && status!.isNotEmpty
          ? MlStatusBadge(
              label: WorkspaceData.humanizeValue(status),
              kind: mlStatusKindFrom(status),
            )
          : null,
      bottom: progress == null
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: MlShapes.pillRadius,
                  child: LinearProgressIndicator(
                    value: (progress! / 100).clamp(0, 1),
                    minHeight: 7,
                    backgroundColor: colors.onElevatedHero.withValues(
                      alpha: 0.16,
                    ),
                    valueColor: AlwaysStoppedAnimation<Color>(colors.gold),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${progress!.round()}% hoàn thành',
                  style: context.ml.typography.caption1Emphasized.copyWith(
                    color: colors.gold,
                  ),
                ),
              ],
            ),
    );
  }
}

/// Lưới metric dùng `MlMetricGrid`.
class WorkspaceMetricGrid extends StatelessWidget {
  const WorkspaceMetricGrid({required this.fields, super.key});

  final List<MapEntry<String, Object?>> fields;

  @override
  Widget build(BuildContext context) => MlMetricGrid(
    items: [
      for (final field in fields)
        MlMetricData(
          label: WorkspaceData.labelFor(field.key),
          value: WorkspaceData.humanizeValue(field.value),
        ),
    ],
  );
}

/// Banner thông tin cho giới hạn quyền/trạng thái.
class WorkspaceUnavailableCard extends StatelessWidget {
  const WorkspaceUnavailableCard({
    required this.message,
    this.title = 'Thông báo hệ thống',
    super.key,
  });

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => MlBanner(
    title: title,
    message: message,
    icon: Icons.info_outline_rounded,
    kind: MlStatusKind.warning,
  );
}

/// Dòng timeline dùng `MlTimeline`.
class WorkspaceTimeline extends StatelessWidget {
  const WorkspaceTimeline({required this.items, this.onTap, super.key});

  final List<Map<String, Object?>> items;
  final ValueChanged<Map<String, Object?>>? onTap;

  @override
  Widget build(BuildContext context) => MlTimeline(
    entries: [
      for (final item in items)
        MlTimelineEntry(
          title: WorkspaceData.humanizeValue(
            WorkspaceData.firstValue(item, const [
              'title',
              'name',
              'stage',
              'eventType',
              'status',
              'milestoneName',
            ]),
          ).ifEmpty('Mốc cập nhật'),
          timestamp: _nullable(
            WorkspaceData.humanizeValue(
              WorkspaceData.firstValue(item, const [
                'occurredAt',
                'completedAt',
                'scheduledAt',
                'createdAt',
                'date',
              ]),
            ),
          ),
          subtitle: _nullable(
            WorkspaceData.humanizeValue(
              WorkspaceData.firstValue(item, const [
                'description',
                'notes',
                'result',
                'address',
              ]),
            ),
          ),
          actor: _nullable(
            WorkspaceData.humanizeValue(
              WorkspaceData.firstValue(item, const [
                'actorName',
                'saleDisplayName',
                'technicianName',
                'createdByName',
              ]),
            ),
          ),
          statusLabel: _nullable(
            WorkspaceData.humanizeValue(
              WorkspaceData.firstValue(item, const ['status', 'stage']),
            ),
          ),
          statusKind: mlStatusKindFrom(
            WorkspaceData.firstValue(item, const ['status', 'stage']),
          ),
          onTap:
              onTap == null ||
                  WorkspaceData.firstValue(item, const ['siteVisitId']).isEmpty
              ? null
              : () => onTap!(item),
        ),
    ],
  );

  String? _nullable(String value) => value.trim().isEmpty ? null : value.trim();
}

/// CTA mở form hành động.
class WorkspaceFormLaunchCard extends StatelessWidget {
  const WorkspaceFormLaunchCard({
    required this.action,
    required this.onPressed,
    this.isBusy = false,
    super.key,
  });

  final WorkspaceFormAction action;
  final VoidCallback onPressed;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    return MlCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            action.label,
            style: theme.typography.headline.copyWith(
              color: theme.colors.label,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            action.notice ??
                'Nhập thông tin theo yêu cầu rồi gửi lên hệ thống.',
            style: theme.typography.footnote.copyWith(
              color: theme.colors.secondaryLabel,
            ),
          ),
          const SizedBox(height: MlSpacing.md),
          MlButton(
            label: action.label,
            icon: action.icon,
            isBusy: isBusy,
            expand: true,
            onPressed: onPressed,
          ),
        ],
      ),
    );
  }
}

class _WorkspaceFeedbackCard extends StatelessWidget {
  const _WorkspaceFeedbackCard({required this.data});

  final Map<String, Object?> data;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final rating = data['rating'];
    final comment = WorkspaceData.firstValue(data, const ['comment', 'notes']);
    final date = WorkspaceData.firstValue(data, const [
      'submittedAt',
      'createdAt',
    ]);
    return MlCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (rating is num) ...[
                for (var index = 1; index <= 5; index++)
                  Icon(
                    index <= rating
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    color: colors.gold,
                    size: 19,
                  ),
                const SizedBox(width: 7),
                Text(
                  '$rating / 5',
                  style: theme.typography.footnoteEmphasized.copyWith(
                    color: colors.label,
                  ),
                ),
              ] else
                Text(
                  'Đánh giá dịch vụ',
                  style: theme.typography.headline.copyWith(
                    color: colors.label,
                  ),
                ),
              const Spacer(),
              if (date.isNotEmpty)
                Text(
                  WorkspaceData.humanizeValue(date),
                  style: theme.typography.caption2.copyWith(
                    color: colors.secondaryLabel,
                  ),
                ),
            ],
          ),
          if (comment.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              comment,
              style: theme.typography.footnote.copyWith(color: colors.label),
            ),
          ],
        ],
      ),
    );
  }
}

/// Thẻ tóm tắt trường scalar theo cấu trúc inset-grouped chuẩn Apple.
class WorkspaceSummaryCard extends StatelessWidget {
  const WorkspaceSummaryCard({required this.fields, super.key});

  final Map<String, Object?> fields;

  @override
  Widget build(BuildContext context) => MlInsetGroup(
    children: [
      for (final entry in fields.entries)
        MlKeyValueRow(
          label: WorkspaceData.labelFor(entry.key),
          value: WorkspaceData.humanizeValue(entry.value),
        ),
    ],
  );
}

/// Thẻ danh sách ưu tiên tên, định danh và trạng thái từ payload thật.
class WorkspaceRecordCard extends StatelessWidget {
  const WorkspaceRecordCard({
    required this.data,
    this.screenId = '',
    this.onTap,
    this.onSecondaryTap,
    this.secondaryActionLabel,
    super.key,
  });

  final Map<String, Object?> data;
  final String screenId;
  final VoidCallback? onTap;
  final VoidCallback? onSecondaryTap;
  final String? secondaryActionLabel;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final title = WorkspaceData.firstValue(data, const [
      'displayName',
      'fullName',
      'projectName',
      'leadName',
      'customerName',
      'name',
      'title',
      'code',
      'projectId',
      'leadId',
      'id',
    ]);
    final subtitle = WorkspaceData.firstValue(data, const [
      'address',
      'objective',
      'serviceName',
      'stage',
      'potential',
      'scheduledAt',
      'nextFollowUpAt',
      'nextVisitAt',
      'createdAt',
    ]);
    final status = WorkspaceData.firstValue(data, const [
      'status',
      'stage',
      'potential',
      'latestPotential',
      'initialPotential',
      'followUpState',
    ]);
    final progress =
        data['progressPercent'] ?? data['progress'] ?? data['completionRate'];
    final potentialScore = data['potentialScore'];
    final careScore = data['latestCareScore'];
    final scalarFields = WorkspaceData.visibleScalarFields(data).entries
        .where(
          (entry) =>
              entry.key != 'displayName' &&
              entry.key != 'fullName' &&
              entry.key != 'leadName' &&
              entry.key != 'customerName' &&
              entry.key != 'projectName' &&
              entry.key != 'name' &&
              entry.key != 'title' &&
              entry.key != 'status' &&
              entry.key != 'stage' &&
              entry.key != 'progressPercent' &&
              entry.key != 'progress' &&
              entry.key != 'completionRate' &&
              entry.value != null &&
              entry.value is! Map &&
              entry.value is! List,
        )
        .take(4)
        .toList(growable: false);

    return MlCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  title.isEmpty ? 'Bản ghi Meta Lift' : title,
                  style: theme.typography.headline.copyWith(
                    color: colors.label,
                  ),
                ),
              ),
              if (status.isNotEmpty) ...[
                const SizedBox(width: 8),
                MlStatusBadge(
                  label: WorkspaceData.humanizeValue(status),
                  kind: mlStatusKindFrom(status),
                ),
              ],
            ],
          ),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              WorkspaceData.humanizeValue(subtitle),
              style: theme.typography.footnote.copyWith(
                color: colors.secondaryLabel,
              ),
            ),
          ],
          if (potentialScore is num) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.auto_awesome_outlined, color: colors.gold, size: 16),
                const SizedBox(width: 5),
                Text(
                  'Tiềm năng ${potentialScore.round()} / 100',
                  style: theme.typography.caption1Emphasized.copyWith(
                    color: colors.label,
                  ),
                ),
              ],
            ),
          ],
          if (careScore is num) ...[
            const SizedBox(height: 5),
            Text(
              'Chăm sóc gần nhất: ${careScore.toStringAsFixed(careScore % 1 == 0 ? 0 : 1)} điểm',
              style: theme.typography.caption1.copyWith(
                color: colors.secondaryLabel,
              ),
            ),
          ],
          if (progress is num) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: MlShapes.pillRadius,
              child: LinearProgressIndicator(
                value: (progress.toDouble() / 100).clamp(0, 1),
                minHeight: 6,
                backgroundColor: colors.fill,
                valueColor: AlwaysStoppedAnimation<Color>(colors.accent),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${progress.round()}% hoàn thành',
              style: theme.typography.caption1Emphasized.copyWith(
                color: colors.secondaryLabel,
              ),
            ),
          ],
          if (scalarFields.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final field in scalarFields)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '${WorkspaceData.labelFor(field.key)}: ${WorkspaceData.humanizeValue(field.value)}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.caption1.copyWith(
                    color: colors.secondaryLabel,
                  ),
                ),
              ),
          ],
          if (onTap != null) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  _openLabel,
                  style: theme.typography.caption1Emphasized.copyWith(
                    color: colors.accent,
                  ),
                ),
                const SizedBox(width: 2),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 17,
                  color: colors.accent,
                ),
              ],
            ),
          ],
          if (onSecondaryTap != null) ...[
            const SizedBox(height: 8),
            MlButton(
              label: secondaryActionLabel ?? 'Hành động tiếp theo',
              icon: Icons.support_agent_outlined,
              variant: MlButtonVariant.tonal,
              size: MlButtonSize.compact,
              expand: true,
              onPressed: onSecondaryTap,
            ),
          ],
        ],
      ),
    );
  }

  String get _openLabel => switch (screenId) {
    'S02' || 'S08' => 'Mở hồ sơ khách hàng',
    'E02' || 'G01' => 'Xem công trình',
    'S03' => 'Xem hợp đồng',
    _ => 'Xem chi tiết',
  };
}

/// Nhãn Screen ID tối giản (chỉ dùng nội bộ khi cần).
class WorkspaceScreenIdBadge extends StatelessWidget {
  const WorkspaceScreenIdBadge({required this.screenId, super.key});

  final String screenId;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: MlStatusBadge(label: screenId, showIcon: false),
  );
}

extension on String {
  String ifEmpty(String fallback) => trim().isEmpty ? fallback : this;
}
