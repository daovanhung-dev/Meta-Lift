import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:metalift_mobile/core/constants/meta_lift_design_tokens.dart';
import 'package:metalift_mobile/modules/shared/meta_lift_components.dart';
import 'package:metalift_mobile/modules/shared/role_feature_controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:url_launcher/url_launcher.dart';

/// Định nghĩa field cho một form tạo/cập nhật được backend hỗ trợ.
///
/// `keyName` phải trùng field payload; các cờ ngày, giờ và options quyết định UI.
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

  /// Tên field dùng làm key khi dựng payload gửi controller.
  final String keyName;

  /// Nhãn người dùng nhìn thấy trong form.
  final String label;

  /// Gợi ý tùy chọn về giá trị mong đợi.
  final String? hint;

  /// Bắt buộc có text hoặc selection trước khi submit.
  final bool required;

  /// Cờ cho biết field có hỗ trợ nhập nhiều dòng.
  final bool multiline;

  /// Kiểu bàn phím phù hợp với nội dung field.
  final TextInputType? keyboardType;

  /// Giá trị ban đầu trước khi người dùng chỉnh sửa.
  final String? initialValue;

  /// Cờ cho biết nội dung nhập có được che như mật khẩu.
  final bool obscure;

  /// Cờ cho biết bộ gõ có được tự sửa nội dung.
  final bool autocorrect;

  /// Cờ cho biết gợi ý từ bàn phím có được bật.
  final bool enableSuggestions;

  /// Tiêu đề nhóm; các field liên tiếp cùng section được gom về mặt trình bày.
  final String? section;

  /// Các cặp giá trị API và nhãn hiển thị cho dropdown.
  final List<(String, String)>? options;

  /// Chỉ chọn ngày và serialize thành YYYY-MM-DD.
  final bool dateOnly;

  /// Chọn cả ngày/giờ và serialize kèm timezone offset.
  final bool dateTime;
}

/// Định nghĩa hành động form cho endpoint đã đăng ký.
///
/// Có thể trộn dữ liệu cố định, field gửi trong path và mapper payload.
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

  /// Nhãn thao tác hiển thị trên CTA.
  final String label;

  /// Endpoint key đã đăng ký trong API contract.
  final String endpointKey;

  /// Các field tạo thành form nhập liệu.
  final List<WorkspaceFormField> fields;

  /// Path parameter tĩnh gửi kèm request.
  final Map<String, String> pathParameters;

  /// Giá trị cố định được trộn vào payload sau khi đọc form.
  final Map<String, Object?> dataOverrides;

  /// Chuyển field form thành path parameter rồi loại field đó khỏi body.
  final Map<String, String> pathParameterFields;

  /// Mapper tùy chọn để chuẩn hóa hoặc đổi shape body trước khi gửi.
  final Map<String, Object?> Function(Map<String, Object?> values)? mapValues;
  final IconData icon;
  final String? notice;
}

/// Trang API-backed dùng chung cho danh sách, dashboard và chi tiết.
///
/// Cách render được suy ra từ screenId, còn endpoint và thao tác được inject.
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
    this.searchEnabled = false,
    this.onLogout,
    super.key,
  });

  /// Controller giới hạn endpoint theo feature và gọi API workflow.
  final RoleFeatureController controller;

  /// Tiêu đề chính của màn hình.
  final String title;

  /// ID thiết kế dùng để chọn renderer và nội dung đặc thù.
  final String screenId;

  /// Mô tả ngắn tùy chọn bên dưới tiêu đề.
  final String? subtitle;

  /// Endpoint dùng để tải dữ liệu; null nếu màn chỉ dựng UI tĩnh.
  final String? endpointKey;

  /// Path parameter thay thế trong endpoint.
  final Map<String, String> pathParameters;

  /// Query parameter gửi cùng request đọc.
  final Map<String, Object?>? queryParameters;

  /// Tiêu đề hiển thị khi API trả danh sách rỗng.
  final String emptyTitle;

  /// Mô tả hiển thị khi API trả danh sách rỗng.
  final String emptyMessage;

  /// Giải thích khi thao tác hoặc endpoint chưa được backend hỗ trợ.
  final String? unavailableMessage;

  /// Cấu hình form action tùy chọn cho màn.
  final WorkspaceFormAction? action;

  /// Nội dung bổ sung nằm trước phần dữ liệu API.
  final List<Widget> headerWidgets;

  /// Callback nhận record khi người dùng mở chi tiết.
  final ValueChanged<Map<String, Object?>>? onOpenRecord;

  /// Callback nhận record khi người dùng chọn thao tác phụ.
  final ValueChanged<Map<String, Object?>>? onSecondaryRecord;

  /// Nhãn của thao tác phụ trên record card.
  final String? secondaryRecordLabel;

  /// Widget hiển thị sau nội dung chính trong vùng cuộn.
  final List<Widget> footerWidgets;

  /// Footer tùy chỉnh cố định; được ưu tiên khi màn cần hành động riêng.
  final Widget? stickyFooter;

  /// Hiển thị CTA cấu hình ở bottom bar thay vì trong phần nội dung.
  final bool stickyAction;

  /// Cờ cho biết renderer có cung cấp ô tìm kiếm cho danh sách.
  final bool searchEnabled;

  /// Callback đăng xuất tùy chọn trong header của một số màn.
  final VoidCallback? onLogout;

  /// Tạo state giữ dữ liệu API và filter cục bộ của màn.
  @override
  State<RoleFeatureScreen> createState() => _RoleFeatureScreenState();
}

/// Tải response, lọc record và dựng renderer dùng chung theo screen ID.
class _RoleFeatureScreenState extends State<RoleFeatureScreen> {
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
  String _selectedEngineerProjectFilter = 'Tất cả';
  String _selectedEngineerServiceFilter = 'Hôm nay';

  /// Tải endpoint đầu tiên sau khi state được gắn vào cây widget.
  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  /// Tải lại khi endpoint hoặc path/query params đổi giữa hai cấu hình route.
  @override
  void didUpdateWidget(covariant RoleFeatureScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.endpointKey != widget.endpointKey ||
        !mapEquals(oldWidget.pathParameters, widget.pathParameters) ||
        !mapEquals(
          oldWidget.queryParameters ?? const {},
          widget.queryParameters ?? const {},
        )) {
      unawaited(_load());
    }
  }

  /// Đọc endpoint nếu có và chép state chuẩn hóa vào state giao diện.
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

  /// Mở form, tách path fields, map body rồi submit và tải lại danh sách.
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${action.label} đã được máy chủ tiếp nhận.')),
        );
      }
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  /// Kết hợp loading/error/filter với renderer tương ứng screenId.
  @override
  Widget build(BuildContext context) {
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
          final matchesEngineerProject =
              widget.screenId != 'E02' ||
              _matchesEngineerProjectFilter(
                row,
                _selectedEngineerProjectFilter,
              );
          final matchesEngineerService =
              widget.screenId != 'E06' ||
              _matchesEngineerServiceFilter(
                row,
                _selectedEngineerServiceFilter,
              );
          return matchesQuery &&
              matchesStatus &&
              matchesAssignment &&
              matchesPotential &&
              matchesSource &&
              matchesEngineerProject &&
              matchesEngineerService;
        })
        .toList(growable: false);
    return MetaLiftPage(
      title: widget.title,
      subtitle: widget.subtitle,
      bottomNavigationBar:
          widget.stickyFooter ??
          (widget.stickyAction && widget.action != null
              ? SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                    child: MetaLiftPrimaryButton(
                      label: widget.action!.label,
                      icon: widget.action!.icon,
                      isBusy: _submitting,
                      onPressed: _runAction,
                    ),
                  ),
                )
              : null),
      children: [
        ...widget.headerWidgets,
        if (widget.screenId == 'A09') ...[
          const WorkspaceHeroCard(
            eyebrow: 'Quản trị Lead',
            title: 'Phân phối data khách hàng',
            message:
                'Theo dõi mức tiềm năng, Sale phụ trách và lịch chăm sóc từ dữ liệu Admin.',
          ),
          const SizedBox(height: 12),
          const WorkspaceUnavailableCard(
            title: 'Thêm data khách hàng',
            message:
                'Backend chưa có API tạo Lead Admin, phân phối hoặc chuyển Lead giữa Sale.',
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: null,
              icon: const Icon(Icons.lock_outline_rounded),
              label: const Text('Thêm data khách hàng'),
            ),
          ),
          const SizedBox(height: 18),
        ] else if (widget.unavailableMessage != null) ...[
          WorkspaceUnavailableCard(message: widget.unavailableMessage!),
          const SizedBox(height: 16),
        ],
        if (widget.searchEnabled) ...[
          TextField(
            onChanged: (value) => setState(() => _query = value),
            decoration: InputDecoration(
              hintText: _searchHint,
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: MetaLiftDesignTokens.border,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: MetaLiftDesignTokens.border,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
        ],
        if (widget.screenId == 'E02') ...[
          _engineerProjectFilters(rows),
          const SizedBox(height: 14),
        ] else if (widget.screenId == 'E06') ...[
          _engineerServiceFilters(rows),
          const SizedBox(height: 14),
        ] else if (statusValues.length > 1) ...[
          SizedBox(
            height: 42,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: statusValues.length,
              separatorBuilder: (context, index) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final value = statusValues[index];
                return ChoiceChip(
                  label: Text(value),
                  selected: _selectedStatus == value,
                  onSelected: (_) => setState(() => _selectedStatus = value),
                  selectedColor: MetaLiftDesignTokens.obsidian,
                  labelStyle: TextStyle(
                    color: _selectedStatus == value
                        ? Colors.white
                        : MetaLiftDesignTokens.text,
                    fontWeight: FontWeight.w600,
                  ),
                  side: const BorderSide(color: MetaLiftDesignTokens.border),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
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
            const SizedBox(height: 8),
            _ChoiceFilterRow(
              label: 'Tiềm năng',
              values: ['Tất cả', ...potentialValues],
              selected: _selectedLeadPotential,
              onSelected: (value) =>
                  setState(() => _selectedLeadPotential = value),
            ),
          ],
          if (sourceValues.length > 1) ...[
            const SizedBox(height: 8),
            _ChoiceFilterRow(
              label: 'Nguồn',
              values: ['Tất cả', ...sourceValues],
              selected: _selectedLeadSource,
              onSelected: (value) =>
                  setState(() => _selectedLeadSource = value),
            ),
          ],
          const SizedBox(height: 14),
        ],
        if (_loading)
          const MetaLiftLoadingState()
        else if (_error != null)
          MetaLiftNotice(
            title: 'Không tải được dữ liệu',
            message: _error.toString(),
            icon: Icons.error_outline_rounded,
            kind: MetaLiftStatusKind.error,
          )
        else if (widget.endpointKey == null && widget.action != null)
          ..._renderForm(const <String, Object?>{})
        else if (widget.endpointKey == null)
          MetaLiftEmptyState(
            title: widget.emptyTitle,
            message: widget.emptyMessage,
            icon: Icons.info_outline_rounded,
          )
        else if (rows.isNotEmpty ||
            (_data is Map && _scalarFields(_data).isNotEmpty))
          ..._renderData(rows, filteredRows)
        else
          MetaLiftEmptyState(
            title: widget.emptyTitle,
            message: widget.emptyMessage,
          ),
        if (widget.action != null &&
            !const {'G04', 'S07', 'E07'}.contains(widget.screenId)) ...[
          const SizedBox(height: 18),
          if (widget.action!.notice != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                widget.action!.notice!,
                style: const TextStyle(
                  color: MetaLiftDesignTokens.secondaryText,
                  height: 1.4,
                ),
              ),
            ),
          MetaLiftPrimaryButton(
            label: widget.action!.label,
            icon: widget.action!.icon,
            isBusy: _submitting,
            onPressed: _runAction,
          ),
        ],
        ...widget.footerWidgets,
        if (widget.onLogout != null) ...[
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Đăng xuất'),
          ),
        ],
      ],
    );
  }

  /// Chọn renderer theo screen ID và hình dạng data/list response.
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
    if (widget.screenId == 'E08') return _renderOhCompletionReport(detail);
    if (widget.screenId == 'E09') return _renderMaintenanceExecution(detail);
    if (widget.screenId == 'E06')
      return _renderEngineerMaintenanceList(filteredRows);
    if (const {'G02', 'E03', 'E08'}.contains(widget.screenId)) {
      return hasList
          ? _renderTimelineList(filteredRows)
          : _renderTimelineDetail(detail);
    }
    if (widget.screenId == 'G04') return _renderFeedback(detail);
    if (widget.screenId == 'C03') return _renderProfile(detail);
    if (hasList) return _renderList(filteredRows);
    if (widget.screenId == 'G03') return _renderContactDetail(detail);
    if (detail.isEmpty) return const [];
    return switch (widget.screenId) {
      'S01' ||
      'A08' ||
      'E01' ||
      'G01' ||
      'S04' => _renderDashboard(detail, rows),
      'G02' || 'E03' || 'E08' => _renderTimelineDetail(detail),
      'G05' || 'E09' => _renderReadOnly(detail),
      'S07' || 'E07' => _renderForm(detail),
      _ => _renderDetail(detail),
    };
  }

  /// Dựng danh sách timeline từ các row do controller chuẩn hóa.
  List<Widget> _renderTimelineList(List<Map<String, Object?>> rows) {
    if (rows.isEmpty) {
      return const [
        MetaLiftEmptyState(
          title: 'Chưa có mốc cập nhật',
          message: 'Các mốc sẽ xuất hiện khi backend ghi nhận hoạt động.',
          icon: Icons.timeline_outlined,
        ),
      ];
    }
    return [
      WorkspaceHeroCard(
        eyebrow: _detailEyebrow,
        title: _timelineTitle,
        message: 'Các mốc dưới đây được lấy từ hồ sơ API hiện tại.',
      ),
      const SizedBox(height: 20),
      WorkspaceTimeline(items: rows),
    ];
  }

  /// Dựng danh sách record và nối callback mở hành động chính/phụ.
  List<Widget> _renderList(List<Map<String, Object?>> rows) {
    if (rows.isEmpty) {
      return const [
        MetaLiftEmptyState(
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
      MetaLiftSectionTitle(title),
      const SizedBox(height: 10),
      for (final row in rows)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: widget.screenId == 'E02'
              ? _EngineerProjectCard(
                  data: row,
                  onTap: widget.onOpenRecord == null
                      ? null
                      : () => widget.onOpenRecord!(row),
                )
              : widget.screenId == 'E06'
              ? _EngineerServiceCard(
                  data: row,
                  onTap: widget.onOpenRecord == null
                      ? null
                      : () => widget.onOpenRecord!(row),
                )
              : WorkspaceRecordCard(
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

  Widget _engineerProjectFilters(List<Map<String, Object?>> rows) {
    const filters = ['Tất cả', 'Hố PIT & OH', 'Lắp đặt', 'Quá hạn'];
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: filters.length,
        separatorBuilder: (context, index) => const SizedBox(width: 7),
        itemBuilder: (context, index) {
          final filter = filters[index];
          final count = rows
              .where((row) => _matchesEngineerProjectFilter(row, filter))
              .length;
          final selected = _selectedEngineerProjectFilter == filter;
          return ChoiceChip(
            label: Text('$filter ($count)'),
            selected: selected,
            onSelected: (_) =>
                setState(() => _selectedEngineerProjectFilter = filter),
            selectedColor: MetaLiftDesignTokens.obsidian,
            labelStyle: TextStyle(
              color: selected ? Colors.white : MetaLiftDesignTokens.text,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
            side: const BorderSide(color: MetaLiftDesignTokens.border),
          );
        },
      ),
    );
  }

  bool _matchesEngineerProjectFilter(Map<String, Object?> row, String filter) {
    if (filter == 'Tất cả') return true;
    final stage = WorkspaceData.firstValue(row, const ['stage']).toUpperCase();
    if (filter == 'Hố PIT & OH') {
      return stage == 'HANDOVER' || stage == 'CONSTRUCTION_TO_OH';
    }
    if (filter == 'Lắp đặt') return stage == 'INSTALLATION';
    if (filter == 'Quá hạn') {
      final nextVisit = WorkspaceData.asMap(row['nextVisit']);
      final dueAt = WorkspaceData.firstValue(nextVisit, const [
        'scheduledAt',
        'dueAt',
      ]);
      final parsed = DateTime.tryParse(dueAt);
      return parsed != null && parsed.isBefore(DateTime.now());
    }
    return true;
  }

  Widget _engineerServiceFilters(List<Map<String, Object?>> rows) {
    const filters = ['Hôm nay', 'Sắp đến hạn', 'Quá hạn', 'Đã xong'];
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        for (final filter in filters)
          Builder(
            builder: (context) {
              final count = rows
                  .where((row) => _matchesEngineerServiceFilter(row, filter))
                  .length;
              final selected = _selectedEngineerServiceFilter == filter;
              return ChoiceChip(
                label: Text('$filter ($count)'),
                selected: selected,
                onSelected: (_) =>
                    setState(() => _selectedEngineerServiceFilter = filter),
                selectedColor: MetaLiftDesignTokens.obsidian,
                labelStyle: TextStyle(
                  color: selected ? Colors.white : MetaLiftDesignTokens.text,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
                side: const BorderSide(color: MetaLiftDesignTokens.border),
              );
            },
          ),
      ],
    );
  }

  bool _matchesEngineerServiceFilter(Map<String, Object?> row, String filter) {
    final status = WorkspaceData.firstValue(row, const [
      'status',
    ]).toUpperCase();
    final rawDate = WorkspaceData.firstValue(row, const ['serviceDate']);
    final date = DateTime.tryParse(rawDate);
    if (filter == 'Đã xong') return status == 'COMPLETED';
    if (date == null || status != 'SCHEDULED') return false;
    final today = DateTime.now();
    final day = DateTime(today.year, today.month, today.day);
    final serviceDay = DateTime(date.year, date.month, date.day);
    return switch (filter) {
      'Hôm nay' => serviceDay == day,
      'Sắp đến hạn' => serviceDay.isAfter(day),
      'Quá hạn' => serviceDay.isBefore(day),
      _ => true,
    };
  }

  /// Dựng hero, metrics và danh sách phụ từ overview payload thật.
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
    final widgets = <Widget>[
      WorkspaceHeroCard(
        eyebrow: _dashboardEyebrow,
        title: headline.isNotEmpty ? headline : widget.title,
        message: rows.isNotEmpty
            ? 'Có ${rows.length} mục cần theo dõi trong dữ liệu hiện tại.'
            : _dashboardMessage,
        status: WorkspaceData.firstValue(detail, const ['status', 'stage']),
      ),
      if (metrics.isNotEmpty) ...[
        const SizedBox(height: 16),
        WorkspaceMetricGrid(fields: metrics.take(4).toList()),
      ],
      if (rows.isNotEmpty) ...[
        const SizedBox(height: 22),
        MetaLiftSectionTitle(_dashboardListTitle),
        const SizedBox(height: 10),
        ...rows.map(
          (row) => Padding(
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
        ),
      ] else if (nested.isNotEmpty) ...[
        const SizedBox(height: 22),
        MetaLiftSectionTitle(_dashboardListTitle),
        const SizedBox(height: 10),
        ...nested.map(
          (row) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: WorkspaceRecordCard(data: row, screenId: widget.screenId),
          ),
        ),
      ],
      if (metrics.isEmpty && rows.isEmpty && nested.isEmpty) ...[
        const SizedBox(height: 16),
        WorkspaceSummaryCard(fields: _scalarFields(detail)),
      ],
    ];
    return widgets;
  }

  /// Dựng hồ sơ buổi làm việc cùng rating/comment đã lưu.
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
        const SizedBox(height: 16),
        const MetaLiftSectionTitle('Buổi làm việc'),
        const SizedBox(height: 8),
        WorkspaceSummaryCard(fields: fields),
      ],
      if (feedback.isNotEmpty) ...[
        const SizedBox(height: 20),
        const MetaLiftSectionTitle('Đánh giá đã gửi'),
        const SizedBox(height: 8),
        for (final item in feedback) ...[
          _WorkspaceFeedbackCard(data: item),
          const SizedBox(height: 8),
        ],
      ],
      if (widget.action != null && !widget.stickyAction) ...[
        const SizedBox(height: 18),
        WorkspaceFormLaunchCard(
          action: widget.action!,
          onPressed: _runAction,
          isBusy: _submitting,
        ),
      ],
    ];
  }

  List<Widget> _renderOhCompletionReport(Map<String, Object?> detail) {
    final condition = WorkspaceData.asMap(detail['condition']);
    final report = WorkspaceData.asMap(detail['constructionReport']);
    final rawMeasurements = condition['measurements'];
    final measurements = rawMeasurements is List
        ? rawMeasurements.map(WorkspaceData.asMap).toList(growable: false)
        : const <Map<String, Object?>>[];
    final site = WorkspaceData.asMap(detail['site']);
    final owner = WorkspaceData.asMap(detail['owner']);
    final reportStatus = WorkspaceData.firstValue(report, const ['status']);
    List<Map<String, Object?>> section(String key) => measurements
        .where((item) {
          final name = WorkspaceData.firstValue(item, const [
            'name',
          ]).toLowerCase();
          if (key == 'pit') {
            return name.contains('pit') || name.contains('hố');
          }
          if (key == 'floor') {
            return name.contains('tầng') || name.contains('floor');
          }
          if (key == 'oh') {
            return name.contains('oh') || name.contains('overhead');
          }
          return !name.contains('pit') &&
              !name.contains('hố') &&
              !name.contains('tầng') &&
              !name.contains('floor') &&
              !name.contains('oh') &&
              !name.contains('overhead');
        })
        .toList(growable: false);

    return [
      WorkspaceHeroCard(
        eyebrow: 'Báo cáo hoàn thiện xây dựng',
        title: report.isNotEmpty ? 'Báo cáo OH đã gửi' : 'Hoàn thiện OH',
        message: WorkspaceData.firstValue(
          condition,
          const ['conditionNotes'],
        ).ifEmpty('Đối chiếu số đo khảo sát trước khi gửi báo cáo hoàn thiện.'),
        status: report.isNotEmpty ? 'SUBMITTED' : detail['status']?.toString(),
      ),
      const SizedBox(height: 12),
      MetaLiftCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const MetaLiftSectionTitle('Công trình & khách hàng'),
            const SizedBox(height: 8),
            for (final value in [
              WorkspaceData.firstValue(detail, const [
                'projectName',
                'projectCode',
              ]),
              WorkspaceData.firstValue(owner, const [
                'displayName',
                'fullName',
              ]),
              WorkspaceData.firstValue(site, const ['address']).ifEmpty(
                WorkspaceData.firstValue(detail, const ['siteAddress']),
              ),
            ])
              if (value.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(value),
                ),
          ],
        ),
      ),
      if (reportStatus.isEmpty && measurements.isEmpty) ...[
        const SizedBox(height: 10),
        const WorkspaceUnavailableCard(
          title: 'Chưa có số đo để lập báo cáo',
          message:
              'Hãy hoàn tất check-in và nhập số đo khảo sát trước khi gửi báo cáo OH.',
        ),
      ],
      if (report.isEmpty && measurements.isNotEmpty) ...[
        const SizedBox(height: 10),
        const MetaLiftNotice(
          title: 'Kiểm tra trước khi gửi',
          message:
              'Đối chiếu các số đo PIT, tầng và OH với hiện trạng. Báo cáo chỉ gửi sau khi điền kết luận.',
          kind: MetaLiftStatusKind.warning,
          icon: Icons.report_problem_outlined,
        ),
      ],
      const SizedBox(height: 16),
      _ohMeasurementSection('A. Hố PIT (mm)', section('pit')),
      const SizedBox(height: 10),
      _ohMeasurementSection('B. Các tầng', section('floor')),
      const SizedBox(height: 10),
      _ohMeasurementSection('C. Điểm OH & kết luận', section('oh')),
      if (section('other').isNotEmpty) ...[
        const SizedBox(height: 10),
        _ohMeasurementSection('Số đo khảo sát khác', section('other')),
      ],
      if (report.isNotEmpty) ...[
        const SizedBox(height: 16),
        const MetaLiftSectionTitle('Báo cáo đã lưu'),
        const SizedBox(height: 8),
        WorkspaceSummaryCard(fields: _scalarFields(report)),
      ],
      if (report.isEmpty) ...[
        const SizedBox(height: 10),
        const WorkspaceUnavailableCard(
          title: 'Ảnh và xác nhận khắc phục',
          message:
              'API hiện chưa hỗ trợ đính kèm ảnh lỗi hoặc xác nhận từng mục khắc phục trong báo cáo OH.',
        ),
      ],
    ];
  }

  List<Widget> _renderEngineerMaintenanceList(
    List<Map<String, Object?>> rows,
  ) => [
    if (rows.isEmpty)
      const MetaLiftEmptyState(
        title: 'Chưa có lịch bảo trì',
        message: 'Lịch bảo trì được giao sẽ hiển thị ở đây.',
        icon: Icons.event_busy_outlined,
      )
    else ...[
      MetaLiftSectionTitle('Lịch bảo trì (${rows.length})'),
      const SizedBox(height: 8),
      for (final row in rows) ...[
        _EngineerMaintenanceCard(
          data: row,
          onTap: widget.onOpenRecord == null
              ? null
              : () => widget.onOpenRecord!(row),
        ),
        const SizedBox(height: 9),
      ],
    ],
  ];

  Widget _ohMeasurementSection(
    String title,
    List<Map<String, Object?>> measurements,
  ) => MetaLiftCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MetaLiftSectionTitle(title),
        const SizedBox(height: 7),
        if (measurements.isEmpty)
          const Text(
            'Chưa có số đo được ghi nhận.',
            style: TextStyle(
              color: MetaLiftDesignTokens.secondaryText,
              fontSize: 12,
            ),
          )
        else
          for (final item in measurements)
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Row(
                children: [
                  Expanded(
                    child: Text(WorkspaceData.firstValue(item, const ['name'])),
                  ),
                  Text(
                    '${WorkspaceData.firstValue(item, const ['value'])} ${WorkspaceData.firstValue(item, const ['unit'])}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
      ],
    ),
  );

  List<Widget> _renderMaintenanceExecution(Map<String, Object?> detail) {
    final owner = WorkspaceData.asMap(detail['owner']);
    final ownerName = WorkspaceData.firstValue(owner, const ['displayName']);
    final siteAddress = WorkspaceData.firstValue(detail, const ['siteAddress']);
    final status = WorkspaceData.firstValue(detail, const ['status']);
    final cycle = WorkspaceData.firstValue(detail, const [
      'serviceCycle',
      'cycleLabel',
      'frequency',
    ]);
    final nextService = WorkspaceData.firstValue(detail, const [
      'nextServiceDate',
      'nextServiceAt',
    ]);
    final rawItems = detail['checklistItems'] ?? detail['checklist'];
    final items = rawItems is List
        ? rawItems.map(WorkspaceData.asMap).toList(growable: false)
        : const <Map<String, Object?>>[];
    const defaultChecklist = [
      'Hệ thống cửa tầng và cảm biến',
      'Cabin và nút bấm gọi tầng',
      'Hệ thống điều khiển và ARD',
      'Ray dẫn hướng và bôi trơn',
      'Hố PIT và công tắc giới hạn',
      'Động cơ và cáp tải cơ khí',
      'Kiểm tra vận hành toàn trình',
    ];
    final completed = items.where((item) {
      final itemStatus = WorkspaceData.firstValue(item, const [
        'status',
        'result',
      ]).toUpperCase();
      return itemStatus == 'COMPLETED' ||
          itemStatus == 'PASSED' ||
          WorkspaceData.firstValue(item, const ['completedAt']).isNotEmpty;
    }).length;
    final gpsStatus = WorkspaceData.firstValue(detail, const [
      'locationStatus',
      'gpsStatus',
    ]);
    final projectName = WorkspaceData.firstValue(detail, const [
      'projectName',
      'siteName',
    ]);
    final serviceDate = WorkspaceData.firstValue(detail, const [
      'serviceDate',
      'scheduledAt',
    ]);
    bool checklistItemCompleted(int index) {
      if (items.isEmpty) return false;
      final item = items[index];
      final itemStatus = WorkspaceData.firstValue(item, const [
        'status',
        'result',
      ]).toUpperCase();
      return itemStatus == 'COMPLETED' ||
          itemStatus == 'PASSED' ||
          WorkspaceData.firstValue(item, const ['completedAt']).isNotEmpty;
    }

    return [
      WorkspaceHeroCard(
        eyebrow: 'Lịch bảo trì được giao',
        title: projectName.ifEmpty(ownerName).ifEmpty('Lịch bảo trì'),
        message: [
          if (ownerName.isNotEmpty && ownerName != projectName) ownerName,
          if (siteAddress.isNotEmpty) siteAddress,
          if (serviceDate.isNotEmpty) WorkspaceData.humanizeValue(serviceDate),
        ].join(' · '),
        status: status.isEmpty ? null : status,
      ),
      const SizedBox(height: 10),
      MetaLiftCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const MetaLiftSectionTitle('Thông tin lịch bảo trì'),
            if (ownerName.isNotEmpty) Text('Khách hàng: $ownerName'),
            if (siteAddress.isNotEmpty) Text('Địa chỉ: $siteAddress'),
            if (cycle.isNotEmpty)
              Text('Chu kỳ: ${WorkspaceData.humanizeValue(cycle)}'),
            if (nextService.isNotEmpty) Text('Kỳ tiếp theo: $nextService'),
            if (serviceDate.isNotEmpty)
              Text(
                'Ngày thực hiện: ${WorkspaceData.humanizeValue(serviceDate)}',
              ),
            if (gpsStatus.isNotEmpty) ...[
              const SizedBox(height: 6),
              MetaLiftStatusBadge(
                label: WorkspaceData.humanizeValue(gpsStatus),
                kind: gpsStatus.toUpperCase().contains('APPROVED')
                    ? MetaLiftStatusKind.success
                    : MetaLiftStatusKind.warning,
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 16),
      MetaLiftSectionTitle(
        items.isEmpty
            ? 'Hạng mục kiểm tra tham khảo'
            : 'Checklist bảo trì ($completed/${items.length})',
      ),
      if (items.isEmpty) ...[
        const SizedBox(height: 4),
        const Text(
          'Danh sách dưới đây chỉ minh họa bố cục. Lịch này chưa có checklist lưu trên máy chủ.',
          style: TextStyle(
            color: MetaLiftDesignTokens.secondaryText,
            fontSize: 12,
          ),
        ),
      ],
      const SizedBox(height: 8),
      for (
        var index = 0;
        index < (items.isEmpty ? defaultChecklist.length : items.length);
        index++
      )
        Padding(
          padding: const EdgeInsets.only(bottom: 7),
          child: MetaLiftCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Icon(
                  items.isEmpty
                      ? Icons.lock_outline_rounded
                      : checklistItemCompleted(index)
                      ? Icons.check_circle_outline_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 19,
                  color: checklistItemCompleted(index)
                      ? MetaLiftDesignTokens.success
                      : MetaLiftDesignTokens.secondaryText,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    '${index + 1}. ${items.isEmpty ? defaultChecklist[index] : WorkspaceData.firstValue(items[index], const ['name', 'title', 'description']).ifEmpty('Hạng mục ${index + 1}')}',
                  ),
                ),
                Text(
                  items.isEmpty
                      ? 'Mẫu · chỉ xem'
                      : (WorkspaceData.firstValue(items[index], const [
                              'status',
                              'result',
                            ]).isEmpty
                            ? 'Chưa cập nhật'
                            : WorkspaceData.humanizeValue(
                                WorkspaceData.firstValue(items[index], const [
                                  'status',
                                  'result',
                                ]),
                              )),
                  style: const TextStyle(
                    color: MetaLiftDesignTokens.secondaryText,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ),
      const SizedBox(height: 8),
      const WorkspaceUnavailableCard(
        title: 'Kết quả và lịch kế tiếp',
        message:
            'Máy chủ chưa có API lưu checklist, kết quả bảo trì hoặc lịch bảo trì tiếp theo.',
      ),
      const SizedBox(height: 10),
      const _DisabledScreenAction(
        label: 'Lưu tiến độ',
        reason:
            'Backend chưa có API cập nhật trạng thái từng hạng mục bảo trì.',
      ),
      const SizedBox(height: 8),
      const _DisabledScreenAction(
        label: 'Báo cáo sự cố',
        reason: 'Backend chưa có API tạo báo cáo sự cố bảo trì.',
      ),
    ];
  }

  /// Dựng chi tiết generic gồm scalar summary và object/list lồng.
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
        const SizedBox(height: 18),
        MetaLiftSectionTitle(_detailSectionTitle),
        const SizedBox(height: 10),
        WorkspaceSummaryCard(fields: fields),
      ],
      if (nested.isNotEmpty) ...[
        const SizedBox(height: 22),
        MetaLiftSectionTitle(_timelineTitle),
        const SizedBox(height: 10),
        WorkspaceTimeline(items: nested),
      ],
    ];
  }

  /// Dựng overview tiến độ và timeline từ nested payload của API.
  List<Widget> _renderTimelineDetail(Map<String, Object?> detail) {
    if (widget.screenId == 'E03') return _renderEngineerProjectDetail(detail);
    final timeline = _nestedFields(detail);
    final fields = _scalarFields(detail);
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
        message: WorkspaceData.firstValue(detail, const [
          'stage',
          'status',
          'description',
        ]),
        status: WorkspaceData.firstValue(detail, const ['status', 'stage']),
        progress: _progressValue(detail),
      ),
      if (fields.isNotEmpty) ...[
        const SizedBox(height: 16),
        WorkspaceSummaryCard(fields: fields),
      ],
      const SizedBox(height: 22),
      MetaLiftSectionTitle(_timelineTitle),
      const SizedBox(height: 10),
      if (timeline.isEmpty)
        const MetaLiftEmptyState(
          title: 'Chưa có mốc cập nhật',
          message: 'Các mốc sẽ xuất hiện khi API có dữ liệu công trình.',
          icon: Icons.timeline_outlined,
        )
      else
        WorkspaceTimeline(items: timeline),
    ];
  }

  List<Widget> _renderEngineerProjectDetail(Map<String, Object?> detail) {
    final owner = WorkspaceData.asMap(detail['owner']);
    final plan = WorkspaceData.asMap(detail['installationPlanSummary']);
    final sites = _mapList(detail['sites']);
    final visits = _mapList(detail['recentVisitSchedules']);
    final contacts = _mapList(detail['recentTechnicalContacts']);
    final completed = plan['completedMilestoneCount'];
    final required = plan['requiredMilestoneCount'];
    final progress = completed is num && required is num && required > 0
        ? completed.toDouble() / required.toDouble() * 100
        : null;
    final ownerName = WorkspaceData.firstValue(owner, const ['displayName']);
    final ownerPhone = WorkspaceData.firstValue(owner, const ['phone']);
    final address = WorkspaceData.firstValue(detail, const [
      'ownerAddress',
      'siteAddress',
    ]);
    final projectCode = WorkspaceData.firstValue(detail, const [
      'projectCode',
      'code',
    ]);
    final stage = WorkspaceData.firstValue(detail, const ['stage']);
    const stages = [
      ('HANDOVER', 'Tiếp nhận bàn giao'),
      ('INITIAL_SURVEY', 'Khảo sát ban đầu'),
      ('CONSTRUCTION_TO_OH', 'Hố PIT & OH'),
      ('INSTALLATION', 'Lắp đặt'),
      ('COMPLETED', 'Hoàn tất'),
    ];
    final currentStage = stage.toUpperCase();
    final currentStageIndex = stages.indexWhere(
      (item) => item.$1 == currentStage,
    );

    return [
      WorkspaceHeroCard(
        eyebrow: 'Công trình được giao',
        title: WorkspaceData.firstValue(detail, const [
          'projectName',
        ]).ifEmpty(widget.title),
        message: [
          if (projectCode.isNotEmpty) projectCode,
          if (address.isNotEmpty) address,
        ].join(' · '),
        status: WorkspaceData.firstValue(detail, const ['stage']),
        progress: progress,
      ),
      const SizedBox(height: 14),
      MetaLiftCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const MetaLiftSectionTitle('Tiến trình công trình'),
            const SizedBox(height: 12),
            for (var index = 0; index < stages.length; index++) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      Icon(
                        currentStageIndex >= 0 && index < currentStageIndex
                            ? Icons.check_circle
                            : index == currentStageIndex
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                        size: 20,
                        color:
                            currentStageIndex >= 0 && index <= currentStageIndex
                            ? MetaLiftDesignTokens.success
                            : MetaLiftDesignTokens.secondaryText,
                      ),
                      if (index < stages.length - 1)
                        Container(
                          width: 2,
                          height: 18,
                          color:
                              currentStageIndex >= 0 &&
                                  index < currentStageIndex
                              ? MetaLiftDesignTokens.success
                              : const Color(0xFFE6E4E1),
                        ),
                    ],
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        stages[index].$2,
                        style: TextStyle(
                          fontWeight: index == currentStageIndex
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color:
                              currentStageIndex >= 0 &&
                                  index <= currentStageIndex
                              ? MetaLiftDesignTokens.text
                              : MetaLiftDesignTokens.secondaryText,
                        ),
                      ),
                    ),
                  ),
                  if (index == currentStageIndex)
                    const MetaLiftStatusBadge(
                      label: 'Giai đoạn hiện tại',
                      kind: MetaLiftStatusKind.success,
                    ),
                ],
              ),
            ],
            if (currentStageIndex < 0)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'Backend chưa trả về giai đoạn để đánh dấu tiến trình.',
                  style: TextStyle(
                    color: MetaLiftDesignTokens.secondaryText,
                    fontSize: 12,
                  ),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      MetaLiftCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const MetaLiftSectionTitle('Thông tin chủ nhà'),
            const SizedBox(height: 8),
            if (ownerName.isNotEmpty) Text(ownerName),
            if (ownerPhone.isNotEmpty) Text('Điện thoại: $ownerPhone'),
            if (address.isNotEmpty) Text('Địa chỉ: $address'),
            if (ownerPhone.isNotEmpty || address.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (ownerPhone.isNotEmpty)
                    OutlinedButton.icon(
                      onPressed: () =>
                          launchUrl(Uri(scheme: 'tel', path: ownerPhone)),
                      icon: const Icon(Icons.call_outlined, size: 17),
                      label: const Text('Gọi chủ nhà'),
                    ),
                  if (address.isNotEmpty)
                    OutlinedButton.icon(
                      onPressed: () => launchUrl(
                        Uri.https('www.google.com', '/maps/search/', {
                          'api': '1',
                          'query': address,
                        }),
                        mode: LaunchMode.externalApplication,
                      ),
                      icon: const Icon(Icons.directions_outlined, size: 17),
                      label: const Text('Chỉ đường GPS'),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 14),
      MetaLiftSectionTitle('Khu vực công trình (${sites.length})'),
      const SizedBox(height: 8),
      if (sites.isEmpty)
        const MetaLiftEmptyState(
          title: 'Chưa có khu vực công trình',
          message: 'Các site sẽ hiển thị sau khi được tạo trong hồ sơ dự án.',
        )
      else
        for (final site in sites)
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: WorkspaceRecordCard(data: site),
          ),
      const SizedBox(height: 12),
      MetaLiftSectionTitle('Lịch check-in gần đây (${visits.length})'),
      const SizedBox(height: 8),
      if (visits.isEmpty)
        const MetaLiftEmptyState(
          title: 'Chưa có lịch check-in',
          message: 'Lịch khảo sát được tạo sẽ xuất hiện tại đây.',
          icon: Icons.event_note_outlined,
        )
      else
        for (final visit in visits)
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: WorkspaceRecordCard(data: visit),
          ),
      if (contacts.isNotEmpty) ...[
        const SizedBox(height: 12),
        MetaLiftSectionTitle('Nhật ký liên hệ (${contacts.length})'),
        const SizedBox(height: 8),
        for (final contact in contacts)
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: WorkspaceRecordCard(data: contact),
          ),
      ],
    ];
  }

  List<Map<String, Object?>> _mapList(Object? value) => value is List
      ? value.map(WorkspaceData.asMap).toList(growable: false)
      : const [];

  /// Dựng thông tin liên hệ kỹ thuật và các scalar field có sẵn.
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
        const SizedBox(height: 18),
        const MetaLiftSectionTitle('Thông tin liên hệ'),
        const SizedBox(height: 8),
        WorkspaceSummaryCard(fields: fields),
      ],
    ];
  }

  /// Dựng hồ sơ tài khoản và nêu rõ tùy chọn chưa có endpoint.
  List<Widget> _renderProfile(Map<String, Object?> detail) {
    final fields = _scalarFields(detail);
    final name = WorkspaceData.firstValue(detail, const [
      'displayName',
      'fullName',
      'name',
    ]);
    final role = WorkspaceData.firstValue(detail, const ['role', 'roleName']);
    return [
      WorkspaceHeroCard(
        eyebrow: 'Tài khoản Meta Lift',
        title: name.ifEmpty('Hồ sơ cá nhân'),
        message: role.isEmpty
            ? widget.subtitle ?? ''
            : WorkspaceData.humanizeValue(role),
      ),
      const SizedBox(height: 18),
      const MetaLiftSectionTitle('Thông tin tài khoản'),
      const SizedBox(height: 10),
      WorkspaceSummaryCard(fields: fields),
      const SizedBox(height: 18),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          OutlinedButton.icon(
            onPressed: null,
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Chỉnh sửa hồ sơ'),
          ),
          OutlinedButton.icon(
            onPressed: null,
            icon: const Icon(Icons.lock_reset_outlined),
            label: const Text('Đổi mật khẩu'),
          ),
          OutlinedButton.icon(
            onPressed: null,
            icon: const Icon(Icons.notifications_outlined),
            label: const Text('Thông báo'),
          ),
        ],
      ),
      const SizedBox(height: 12),
      WorkspaceUnavailableCard(
        message:
            widget.unavailableMessage ??
            'Chỉnh sửa hồ sơ, đổi mật khẩu và cài đặt thông báo chưa được API hỗ trợ.',
        title: 'Một số tuỳ chọn đang bị khóa',
      ),
    ];
  }

  /// Dựng màn chỉ đọc; không tạo affordance giả cho thao tác chưa hỗ trợ.
  List<Widget> _renderReadOnly(Map<String, Object?> detail) {
    final fields = _scalarFields(detail);
    final nested = _nestedFields(detail);
    return [
      WorkspaceHeroCard(
        eyebrow: 'Thông tin được backend xác nhận',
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
      const SizedBox(height: 14),
      WorkspaceUnavailableCard(
        message:
            widget.unavailableMessage ??
            'Backend hiện chỉ cung cấp dữ liệu đọc cho màn này.',
      ),
      if (fields.isNotEmpty) ...[
        const SizedBox(height: 18),
        const MetaLiftSectionTitle('Thông tin hiện có'),
        const SizedBox(height: 10),
        WorkspaceSummaryCard(fields: fields),
      ],
      if (nested.isNotEmpty) ...[
        const SizedBox(height: 18),
        WorkspaceTimeline(items: nested),
      ],
    ];
  }

  /// Dựng hero/context và lối vào form được cấu hình cho screen.
  List<Widget> _renderForm(Map<String, Object?> detail) {
    final fields = _scalarFields(detail);
    return [
      WorkspaceHeroCard(
        eyebrow: widget.screenId == 'E07'
            ? 'Khảo sát công trình'
            : 'Tiếp nhận khách',
        title: widget.title,
        message: widget.subtitle ?? '',
        status: WorkspaceData.firstValue(detail, const ['status']),
      ),
      if (fields.isNotEmpty) ...[
        const SizedBox(height: 16),
        WorkspaceSummaryCard(fields: fields),
      ],
      if (widget.action != null && !widget.stickyAction) ...[
        const SizedBox(height: 18),
        WorkspaceFormLaunchCard(
          action: widget.action!,
          onPressed: _runAction,
          isBusy: _submitting,
        ),
      ],
    ];
  }

  /// Lấy metrics numeric để dashboard chỉ hiển thị số thực từ payload.
  List<MapEntry<String, Object?>> _numericFields(Map<String, Object?> value) =>
      value.entries
          .where((entry) => entry.value is num)
          .toList(growable: false);

  /// Tạo lựa chọn filter status từ các row hiện có và thêm mục tất cả.
  List<String> _statusValues(List<Map<String, Object?>> rows) {
    final values = <String>{'Tất cả'};
    for (final row in rows) {
      final status = WorkspaceData.firstValue(row, _statusKeys);
      if (status.isNotEmpty) values.add(WorkspaceData.humanizeValue(status));
    }
    return values.toList(growable: false);
  }

  /// Chọn field status phù hợp với loại record của screen hiện hành.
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

  /// Lấy giá trị khác nhau cho facet như Sale phụ trách hoặc nguồn Lead.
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

  /// Chọn percent phù hợp và giới hạn giá trị hiển thị trong 0..100.
  double? _progressValue(Map<String, Object?> detail) {
    final value =
        detail['progressPercent'] ??
        detail['progress'] ??
        detail['completionRate'];
    if (value is num) return value.toDouble().clamp(0, 100);
    return null;
  }

  /// Gợi ý tìm kiếm theo nhóm dữ liệu đang hiển thị.
  String get _searchHint => switch (widget.screenId) {
    'A09' || 'S02' || 'S08' => 'Tìm khách hàng',
    'S03' || 'S06' => 'Tìm hợp đồng hoặc yêu cầu',
    'E02' => 'Tìm công trình',
    'E06' || 'E09' || 'G05' => 'Tìm lịch bảo trì',
    _ => 'Tìm kiếm',
  };

  /// Eyebrow dashboard theo ID, không suy ra dữ liệu mới.
  String get _dashboardEyebrow => switch (widget.screenId) {
    'S01' => 'Hiệu quả chăm sóc khách hàng',
    'S04' => 'Hiệu suất cá nhân',
    'E01' => 'Công việc kỹ thuật',
    'G01' => 'Dự án đang theo dõi',
    _ => 'Tổng quan vận hành',
  };

  /// Empty/list summary text theo nhóm dashboard.
  String get _dashboardMessage => switch (widget.screenId) {
    'S01' => 'Lịch chăm sóc, khách hàng và hợp đồng trong phạm vi tài khoản.',
    'S04' => 'Các chỉ số được lấy từ dữ liệu Sale hiện có.',
    'E01' => 'Lịch khảo sát, công trình và bảo trì được giao.',
    'G01' => 'Tiến độ và lịch hẹn của dự án đã liên kết.',
    _ => 'Số liệu tổng hợp từ API hiện có.',
  };

  /// Tiêu đề cho collection chính của dashboard.
  String get _dashboardListTitle => switch (widget.screenId) {
    'S01' => 'Lịch chăm sóc hôm nay',
    'S04' => 'Bằng chứng và đánh giá',
    'E01' => 'Việc cần xử lý',
    'G01' => 'Dự án của bạn',
    _ => 'Dữ liệu gần đây',
  };

  /// Eyebrow của detail theo screen ID.
  String get _detailEyebrow => switch (widget.screenId) {
    'S08' => 'Hồ sơ khách hàng',
    'S06' => 'Bàn giao dự án',
    'S03' => 'Hợp đồng',
    _ => 'Thông tin chi tiết',
  };

  /// Tiêu đề section scalar trong trang detail.
  String get _detailSectionTitle => switch (widget.screenId) {
    'S08' => 'Thông tin khách hàng',
    'S06' => 'Thông tin bàn giao',
    'S03' => 'Thông tin hợp đồng',
    _ => 'Chi tiết',
  };

  /// Tiêu đề timeline theo nghiệp vụ của screen.
  String get _timelineTitle => switch (widget.screenId) {
    'G02' => 'Tiến độ thi công',
    'E03' => 'Nhật ký công trình',
    'E08' => 'Các hạng mục báo cáo',
    _ => 'Lịch sử cập nhật',
  };

  /// Nhận biết collection ở cấp response, không nhầm list lồng trong detail.
  bool _isListResponse(Object? data) {
    if (data is List) return true;
    if (data is Map) {
      const collectionKeys = {
        'items',
        'records',
        'projects',
        'leads',
        'employees',
        'notifications',
        'schedules',
        'visitSchedules',
        'upcomingVisits',
        'siteVisits',
        'milestones',
        'requests',
        'signingRecords',
      };
      return data.entries.any(
        (entry) => collectionKeys.contains(entry.key) && entry.value is List,
      );
    }
    return false;
  }

  /// Giữ scalar để summary card, loại ID kỹ thuật và nested collection.
  Map<String, Object?> _scalarFields(Object? value) {
    if (value is! Map) return const {};
    final hidden = {
      'id',
      'userId',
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

  /// Gom map và map trong list thành row cho timeline/summary lồng.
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

/// Hàng filter cuộn ngang, giữ label mô tả nhóm chip.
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

  /// Dựng label và chip filter trong một hàng có thể cuộn.
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(
          color: MetaLiftDesignTokens.secondaryText,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 4),
      SizedBox(
        height: 38,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: values.length,
          separatorBuilder: (context, index) => const SizedBox(width: 6),
          itemBuilder: (context, index) {
            final value = values[index];
            return ChoiceChip(
              label: Text(value),
              selected: selected == value,
              onSelected: (_) => onSelected(value),
              selectedColor: MetaLiftDesignTokens.obsidian,
              labelStyle: TextStyle(
                color: selected == value
                    ? Colors.white
                    : MetaLiftDesignTokens.text,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
              side: const BorderSide(color: MetaLiftDesignTokens.border),
            );
          },
        ),
      ),
    ],
  );
}

/// Dialog form dùng controller do chính dialog sở hữu và dispose.
class WorkspaceActionDialog extends StatefulWidget {
  /// Tạo dialog nhập field ngắn theo [action].
  const WorkspaceActionDialog({required this.action, super.key});

  final WorkspaceFormAction action;

  /// Tạo state giữ controller của các field trong dialog.
  @override
  State<WorkspaceActionDialog> createState() => _WorkspaceActionDialogState();
}

/// Sở hữu và giải phóng input controllers của dialog form.
class _WorkspaceActionDialogState extends State<WorkspaceActionDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _controllers = {};

  /// Tạo controller khớp mỗi field trước khi dialog render.
  @override
  void initState() {
    super.initState();
    for (final field in widget.action.fields) {
      _controllers[field.keyName] = TextEditingController(
        text: field.initialValue,
      );
    }
  }

  /// Giải phóng controller do state này sở hữu.
  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  /// Hiển thị form trong dialog và trả map values khi hợp lệ.
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.action.label),
    content: Form(
      key: _formKey,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final field in widget.action.fields) ...[
              TextFormField(
                controller: _controllers[field.keyName],
                keyboardType: field.keyboardType,
                maxLines: field.multiline ? 3 : 1,
                obscureText: field.obscure,
                autocorrect: field.autocorrect,
                enableSuggestions: field.enableSuggestions,
                decoration: InputDecoration(
                  labelText: field.label,
                  hintText: field.hint,
                ),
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
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Đóng'),
      ),
      FilledButton(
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
        child: const Text('Gửi'),
      ),
    ],
  );

  /// Chuyển field số thành int, giữ CCCD và field khác ở dạng string.
  Object _parseFieldValue(WorkspaceFormField field, String value) =>
      field.keyboardType == TextInputType.number &&
          field.keyName != 'nationalId'
      ? int.parse(value)
      : value;
}

/// Form toàn màn hình cho thao tác có backend contract.
class _WorkspaceActionPage extends StatefulWidget {
  /// Tạo trang form nhận cấu hình action từ màn gọi.
  const _WorkspaceActionPage({required this.action});

  final WorkspaceFormAction action;

  /// Tạo state quản lý input, selection, rating và date picker.
  @override
  State<_WorkspaceActionPage> createState() => _WorkspaceActionPageState();
}

/// Quản lý giá trị form và serialize payload cho action endpoint.
class _WorkspaceActionPageState extends State<_WorkspaceActionPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, String?> _selections = {};
  final Map<String, DateTime?> _dateValues = {};
  int? _rating;
  String? _ratingError;

  /// Khởi tạo text controller và giá trị option/date mặc định.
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

  /// Giải phóng toàn bộ text controller do trang form tạo.
  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  /// Dựng form responsive cùng footer Hủy/Gửi cố định.
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: MetaLiftDesignTokens.background,
    appBar: AppBar(
      title: Text(widget.action.label),
      backgroundColor: MetaLiftDesignTokens.background,
      foregroundColor: MetaLiftDesignTokens.text,
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
              children: [
                WorkspaceHeroCard(
                  eyebrow: 'Biểu mẫu Meta Lift',
                  title: widget.action.label,
                  message:
                      widget.action.notice ??
                      'Kiểm tra thông tin trước khi gửi yêu cầu.',
                ),
                const SizedBox(height: 18),
                for (final entry in widget.action.fields.asMap().entries) ...[
                  if (entry.value.section != null &&
                      (entry.key == 0 ||
                          widget.action.fields[entry.key - 1].section !=
                              entry.value.section)) ...[
                    if (entry.key > 0) const SizedBox(height: 5),
                    MetaLiftSectionTitle(entry.value.section!),
                    const SizedBox(height: 9),
                  ],
                  if (entry.value.options != null)
                    DropdownButtonFormField<String>(
                      initialValue: _selections[entry.value.keyName],
                      decoration: InputDecoration(
                        labelText: entry.value.required
                            ? '${entry.value.label} *'
                            : entry.value.label,
                        filled: true,
                        fillColor: MetaLiftDesignTokens.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            MetaLiftDesignTokens.inputRadius,
                          ),
                          borderSide: const BorderSide(
                            color: MetaLiftDesignTokens.border,
                          ),
                        ),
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
                    _WorkspaceRatingInput(
                      label: entry.value.label,
                      selected: _rating,
                      error: _ratingError,
                      onSelected: (value) => setState(() {
                        _rating = value;
                        _ratingError = null;
                      }),
                    )
                  else
                    TextFormField(
                      controller: _controllers[entry.value.keyName],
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
                      decoration: InputDecoration(
                        labelText: entry.value.required
                            ? '${entry.value.label} *'
                            : entry.value.label,
                        hintText: entry.value.hint,
                        suffixIcon: entry.value.dateOnly || entry.value.dateTime
                            ? const Icon(Icons.calendar_month_outlined)
                            : null,
                        filled: true,
                        fillColor: MetaLiftDesignTokens.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            MetaLiftDesignTokens.inputRadius,
                          ),
                          borderSide: const BorderSide(
                            color: MetaLiftDesignTokens.border,
                          ),
                        ),
                      ),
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
                  const SizedBox(height: 14),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
    bottomNavigationBar: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Hủy'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _submit,
                    icon: Icon(widget.action.icon),
                    label: const Text('Gửi yêu cầu'),
                    style: FilledButton.styleFrom(
                      backgroundColor: MetaLiftDesignTokens.obsidian,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(48),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  /// Validate required fields rồi trả payload đã parse về màn gọi.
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

  /// Giữ CCCD dạng chuỗi, parse các field number còn lại thành int.
  Object _parseFieldValue(WorkspaceFormField field, String value) =>
      field.keyboardType == TextInputType.number &&
          field.keyName != 'nationalId'
      ? int.parse(value)
      : value;

  /// Chọn ngày không kèm giờ và cập nhật text hiển thị của field.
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

  /// Ghép ngày và giờ từ hai picker thành local DateTime.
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

  /// Format ngày cho người dùng; tùy chọn thêm giờ/phút.
  String _displayDate(DateTime value, {bool includeTime = false}) {
    final date =
        '${value.day.toString().padLeft(2, '0')}/'
        '${value.month.toString().padLeft(2, '0')}/'
        '${value.year.toString().padLeft(4, '0')}';
    if (!includeTime) return date;
    return '$date • ${value.hour.toString().padLeft(2, '0')}:'
        '${value.minute.toString().padLeft(2, '0')}';
  }

  /// Serialize lịch date-only theo định dạng ISO không có timezone.
  String _dateOnlyValue(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';

  /// Serialize local date-time kèm offset hiện hành của thiết bị.
  String _dateTimeValue(DateTime value) {
    final offset = value.timeZoneOffset;
    final sign = offset.isNegative ? '-' : '+';
    final totalMinutes = offset.inMinutes.abs();
    final hours = (totalMinutes ~/ 60).toString().padLeft(2, '0');
    final minutes = (totalMinutes % 60).toString().padLeft(2, '0');
    return '${value.toIso8601String()}$sign$hours:$minutes';
  }
}

/// Bộ chọn sao cho form đánh giá, đồng thời hiển thị lỗi required.
class _WorkspaceRatingInput extends StatelessWidget {
  /// Nhận rating hiện tại và callback khi người dùng chọn sao.
  const _WorkspaceRatingInput({
    required this.label,
    required this.selected,
    required this.error,
    required this.onSelected,
  });

  final String label;
  final int? selected;
  final String? error;
  final ValueChanged<int> onSelected;

  /// Dựng các nút sao có semantics và thông báo lỗi tùy chọn.
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (var value = 1; value <= 5; value++)
            IconButton(
              tooltip: '$value sao',
              onPressed: () => onSelected(value),
              iconSize: 31,
              visualDensity: VisualDensity.compact,
              icon: Icon(
                value <= (selected ?? 0)
                    ? Icons.star_rounded
                    : Icons.star_outline_rounded,
                color: value <= (selected ?? 0)
                    ? MetaLiftDesignTokens.gold
                    : MetaLiftDesignTokens.secondaryText,
              ),
            ),
        ],
      ),
      if (selected != null)
        Text(
          '$selected / 5',
          style: const TextStyle(
            color: MetaLiftDesignTokens.secondaryText,
            fontSize: 12,
          ),
        ),
      if (error != null)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            error!,
            style: TextStyle(
              color: Theme.of(context).colorScheme.error,
              fontSize: 12,
            ),
          ),
        ),
      const SizedBox(height: 8),
    ],
  );
}

/// Thẻ hero tối dùng cho dự án, công việc và tài khoản.
class WorkspaceHeroCard extends StatelessWidget {
  /// Tạo phần mở đầu có tiêu đề, trạng thái và progress tùy chọn.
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

  /// Chỉ dựng progress bar khi response có giá trị progress hợp lệ.
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: MetaLiftDesignTokens.obsidian,
      borderRadius: BorderRadius.circular(MetaLiftDesignTokens.heroRadius),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                eyebrow,
                style: const TextStyle(
                  color: MetaLiftDesignTokens.gold,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
            if (status != null && status!.isNotEmpty)
              MetaLiftStatusBadge(
                label: WorkspaceData.humanizeValue(status),
                kind: _statusKind(status),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 21,
            height: 1.25,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (message.isNotEmpty) ...[
          const SizedBox(height: 7),
          Text(
            message,
            style: const TextStyle(
              color: Color(0xFFD5D5D8),
              fontSize: 13,
              height: 1.45,
            ),
          ),
        ],
        if (progress != null) ...[
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: (progress! / 100).clamp(0, 1),
              minHeight: 7,
              backgroundColor: const Color(0xFF454549),
              valueColor: const AlwaysStoppedAnimation<Color>(
                MetaLiftDesignTokens.gold,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${progress!.round()}% hoàn thành',
            style: const TextStyle(
              color: MetaLiftDesignTokens.gold,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    ),
  );
}

/// Lưới metric chỉ hiển thị số liệu thật có trong response.
class WorkspaceMetricGrid extends StatelessWidget {
  /// Tạo lưới responsive từ cặp label/value đã được renderer chọn.
  const WorkspaceMetricGrid({required this.fields, super.key});

  final List<MapEntry<String, Object?>> fields;

  /// Chọn số cột theo chiều rộng khả dụng thay vì giả định kích thước thiết bị.
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = constraints.maxWidth >= 460 ? 4 : 2;
      final width = (constraints.maxWidth - (columns - 1) * 10) / columns;
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final field in fields)
            SizedBox(
              width: width,
              child: MetaLiftMetricCard(
                label: WorkspaceData.labelFor(field.key),
                value: WorkspaceData.humanizeValue(field.value),
              ),
            ),
        ],
      );
    },
  );
}

/// Trạng thái API chưa hỗ trợ được nêu ngay cạnh phần thao tác bị khóa.
class WorkspaceUnavailableCard extends StatelessWidget {
  /// Tạo card giải thích giới hạn backend cho thao tác chưa khả dụng.
  const WorkspaceUnavailableCard({
    required this.message,
    this.title = 'Tính năng chưa được hỗ trợ',
    super.key,
  });

  final String title;
  final String message;

  /// Trình bày lý do khóa cùng biểu tượng trạng thái trung tính.
  @override
  Widget build(BuildContext context) => MetaLiftCard(
    color: MetaLiftDesignTokens.warningContainer,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.lock_outline_rounded,
          color: MetaLiftDesignTokens.warning,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(message, style: const TextStyle(height: 1.4, fontSize: 13)),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Dòng timeline theo dữ liệu mốc do backend trả về.
class WorkspaceTimeline extends StatelessWidget {
  /// Tạo timeline từ các map đã được controller chuẩn hóa.
  const WorkspaceTimeline({required this.items, super.key});

  final List<Map<String, Object?>> items;

  /// Giữ thứ tự API và đánh dấu row cuối để bỏ connector thừa.
  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var index = 0; index < items.length; index++)
        _WorkspaceTimelineRow(
          item: items[index],
          isLast: index == items.length - 1,
        ),
    ],
  );
}

/// Một node timeline có title, metadata và connector theo vị trí trong list.
class _WorkspaceTimelineRow extends StatelessWidget {
  /// Nhận payload mốc và cờ node cuối để dựng connector đúng.
  const _WorkspaceTimelineRow({required this.item, required this.isLast});

  final Map<String, Object?> item;
  final bool isLast;

  /// Ưu tiên label/time có trong payload, fallback bằng field scalar còn lại.
  @override
  Widget build(BuildContext context) {
    final title = WorkspaceData.firstValue(item, const [
      'title',
      'name',
      'stage',
      'eventType',
      'status',
      'milestoneName',
    ]);
    final date = WorkspaceData.firstValue(item, const [
      'occurredAt',
      'completedAt',
      'scheduledAt',
      'createdAt',
      'date',
    ]);
    final description = WorkspaceData.firstValue(item, const [
      'description',
      'notes',
      'result',
      'address',
    ]);
    final actor = WorkspaceData.firstValue(item, const [
      'actorName',
      'saleDisplayName',
      'technicianName',
      'createdByName',
    ]);
    final status = WorkspaceData.firstValue(item, const ['status', 'stage']);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: const BoxDecoration(
                    color: MetaLiftDesignTokens.gold,
                    shape: BoxShape.circle,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 3),
                      color: MetaLiftDesignTokens.border,
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: MetaLiftCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      WorkspaceData.humanizeValue(
                        title,
                      ).ifEmpty('Mốc cập nhật'),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    if (status.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      MetaLiftStatusBadge(
                        label: WorkspaceData.humanizeValue(status),
                        kind: _statusKind(status),
                      ),
                    ],
                    if (date.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        WorkspaceData.humanizeValue(date),
                        style: const TextStyle(
                          color: MetaLiftDesignTokens.secondaryText,
                          fontSize: 12,
                        ),
                      ),
                    ],
                    if (description.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        WorkspaceData.humanizeValue(description),
                        style: const TextStyle(height: 1.4),
                      ),
                    ],
                    if (actor.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Cập nhật bởi ${WorkspaceData.humanizeValue(actor)}',
                        style: const TextStyle(
                          color: MetaLiftDesignTokens.secondaryText,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// CTA mở form riêng toàn màn hình để hỗ trợ bàn phím và nội dung dài.
class WorkspaceFormLaunchCard extends StatelessWidget {
  /// Tạo CTA mở action page và nhận busy state từ màn gọi.
  const WorkspaceFormLaunchCard({
    required this.action,
    required this.onPressed,
    this.isBusy = false,
    super.key,
  });

  final WorkspaceFormAction action;
  final VoidCallback onPressed;
  final bool isBusy;

  /// Hiển thị label/action notice và khóa CTA trong lúc submit.
  @override
  Widget build(BuildContext context) => MetaLiftCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(action.label, style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 5),
        Text(
          action.notice ?? 'Nhập thông tin theo yêu cầu rồi gửi lên hệ thống.',
          style: const TextStyle(
            color: MetaLiftDesignTokens.secondaryText,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 14),
        MetaLiftPrimaryButton(
          label: action.label,
          icon: action.icon,
          isBusy: isBusy,
          onPressed: onPressed,
        ),
      ],
    ),
  );
}

/// Card trình bày một đánh giá đã có trong response API.
class _WorkspaceFeedbackCard extends StatelessWidget {
  /// Tạo card từ rating/comment của một record feedback.
  const _WorkspaceFeedbackCard({required this.data});

  final Map<String, Object?> data;

  /// Hiển thị sao, nhận xét và metadata nếu response có cung cấp.
  @override
  Widget build(BuildContext context) {
    final rating = data['rating'];
    final comment = WorkspaceData.firstValue(data, const ['comment', 'notes']);
    final date = WorkspaceData.firstValue(data, const [
      'submittedAt',
      'createdAt',
    ]);
    return MetaLiftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (rating is num) ...[
                for (var index = 1; index <= 5; index++)
                  Icon(
                    index <= rating ? Icons.star_rounded : Icons.star_outline,
                    color: MetaLiftDesignTokens.gold,
                    size: 19,
                  ),
                const SizedBox(width: 7),
                Text(
                  '${rating.toString()} / 5',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ] else
                const Text(
                  'Đánh giá dịch vụ',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              const Spacer(),
              if (date.isNotEmpty)
                Text(
                  WorkspaceData.humanizeValue(date),
                  style: const TextStyle(
                    color: MetaLiftDesignTokens.secondaryText,
                    fontSize: 11,
                  ),
                ),
            ],
          ),
          if (comment.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(comment, style: const TextStyle(height: 1.4)),
          ],
        ],
      ),
    );
  }
}

/// Thẻ tóm tắt trường scalar trả trực tiếp từ API.
class WorkspaceSummaryCard extends StatelessWidget {
  /// Tạo summary từ map field đã được lọc khỏi ID/nested data.
  const WorkspaceSummaryCard({required this.fields, super.key});

  final Map<String, Object?> fields;

  /// Chuyển mỗi entry thành label/value có thể đọc trên màn hẹp.
  @override
  Widget build(BuildContext context) => MetaLiftCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final entry in fields.entries) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  WorkspaceData.labelFor(entry.key),
                  style: const TextStyle(
                    color: MetaLiftDesignTokens.secondaryText,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  WorkspaceData.humanizeValue(entry.value),
                  textAlign: TextAlign.right,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          if (entry.key != fields.keys.last) ...[
            const SizedBox(height: 10),
            const Divider(height: 1, color: MetaLiftDesignTokens.border),
            const SizedBox(height: 10),
          ],
        ],
      ],
    ),
  );
}

/// Thẻ danh sách ưu tiên tên, định danh và trạng thái từ payload thật.
class _EngineerProjectCard extends StatelessWidget {
  const _EngineerProjectCard({required this.data, this.onTap});

  final Map<String, Object?> data;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final owner = WorkspaceData.asMap(data['owner']);
    final nextVisit = WorkspaceData.asMap(data['nextVisit']);
    final name = WorkspaceData.firstValue(data, const ['projectName']);
    final ownerName = WorkspaceData.firstValue(owner, const ['displayName']);
    final stage = WorkspaceData.firstValue(data, const ['stage']);
    final address = WorkspaceData.firstValue(nextVisit, const ['siteAddress']);
    final scheduledAt = WorkspaceData.firstValue(nextVisit, const [
      'scheduledAt',
    ]);
    final siteCount = data['siteCount'];
    final progress = data['progressPercent'];

    return MetaLiftCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  name.isEmpty ? 'Công trình kỹ thuật' : name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (stage.isNotEmpty)
                MetaLiftStatusBadge(
                  label: WorkspaceData.humanizeValue(stage),
                  kind: _statusKind(stage),
                ),
            ],
          ),
          if (ownerName.isNotEmpty) ...[
            const SizedBox(height: 7),
            Row(
              children: [
                const Icon(
                  Icons.person_outline_rounded,
                  size: 16,
                  color: MetaLiftDesignTokens.secondaryText,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(ownerName, style: const TextStyle(fontSize: 13)),
                ),
              ],
            ),
          ],
          if (address.isNotEmpty) ...[
            const SizedBox(height: 5),
            Row(
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  size: 16,
                  color: MetaLiftDesignTokens.secondaryText,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    address,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: MetaLiftDesignTokens.secondaryText,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (progress is num) ...[
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: (progress.toDouble() / 100).clamp(0, 1),
              minHeight: 6,
              borderRadius: BorderRadius.circular(99),
            ),
            const SizedBox(height: 4),
            Text(
              '${progress.round()}% hoàn thành',
              style: const TextStyle(fontSize: 12),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              if (siteCount is num) ...[
                const Icon(
                  Icons.apartment_outlined,
                  size: 16,
                  color: MetaLiftDesignTokens.secondaryText,
                ),
                const SizedBox(width: 4),
                Text(
                  '${siteCount.toInt()} khu vực',
                  style: const TextStyle(
                    fontSize: 12,
                    color: MetaLiftDesignTokens.secondaryText,
                  ),
                ),
                const SizedBox(width: 12),
              ],
              if (scheduledAt.isNotEmpty) ...[
                const Icon(
                  Icons.event_outlined,
                  size: 16,
                  color: MetaLiftDesignTokens.secondaryText,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    WorkspaceData.humanizeValue(scheduledAt),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: MetaLiftDesignTokens.secondaryText,
                    ),
                  ),
                ),
              ] else
                const Spacer(),
              TextButton(
                onPressed: onTap,
                child: const Text('Xem chi tiết công trình'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EngineerServiceCard extends StatelessWidget {
  const _EngineerServiceCard({required this.data, this.onTap});

  final Map<String, Object?> data;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final owner = WorkspaceData.asMap(data['owner']);
    final name = WorkspaceData.firstValue(owner, const ['displayName']);
    final phone = WorkspaceData.firstValue(owner, const ['phone']);
    final address = WorkspaceData.firstValue(data, const ['siteAddress']);
    final date = WorkspaceData.firstValue(data, const ['serviceDate']);
    final kind = WorkspaceData.firstValue(data, const ['serviceKind']);
    final status = WorkspaceData.firstValue(data, const ['status']);
    final reminder = WorkspaceData.asMap(data['reminderSeries']);
    final reminderStatus = WorkspaceData.firstValue(reminder, const ['status']);

    return MetaLiftCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name.isEmpty ? 'Khách hàng' : name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              MetaLiftStatusBadge(
                label: WorkspaceData.humanizeValue(status),
                kind: _statusKind(status),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${_serviceKindLabel(kind)} • ${WorkspaceData.humanizeValue(date)}',
            style: const TextStyle(
              color: MetaLiftDesignTokens.secondaryText,
              fontSize: 12,
            ),
          ),
          if (address.isNotEmpty) ...[
            const SizedBox(height: 7),
            Row(
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  size: 16,
                  color: MetaLiftDesignTokens.secondaryText,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    address,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
          if (reminderStatus.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Nhắc lịch: ${WorkspaceData.humanizeValue(reminderStatus)}',
              style: const TextStyle(
                color: MetaLiftDesignTokens.secondaryText,
                fontSize: 12,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              if (address.isNotEmpty)
                OutlinedButton.icon(
                  onPressed: () => _openDirections(address),
                  icon: const Icon(Icons.directions_outlined, size: 17),
                  label: const Text('Chỉ đường'),
                ),
              if (phone.isNotEmpty) ...[
                const SizedBox(width: 6),
                OutlinedButton.icon(
                  onPressed: () => _call(phone),
                  icon: const Icon(Icons.call_outlined, size: 17),
                  label: const Text('Gọi'),
                ),
              ],
              const Spacer(),
              FilledButton(
                onPressed: onTap,
                child: const Text('Bắt đầu bảo trì'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _serviceKindLabel(String kind) => switch (kind) {
    'MAINTENANCE' => 'Bảo trì định kỳ',
    'WARRANTY' => 'Bảo hành',
    _ => WorkspaceData.humanizeValue(kind),
  };

  Future<void> _openDirections(String address) async {
    final uri = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': address,
    });
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _call(String phone) async {
    await launchUrl(Uri(scheme: 'tel', path: phone));
  }
}

/// Thẻ danh sách ưu tiên tên, định danh và trạng thái từ payload thật.
class WorkspaceRecordCard extends StatelessWidget {
  /// Tạo record card với callback mở chính/phụ tùy chọn.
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

  /// Chọn title/status và action label theo payload cùng screenId.
  @override
  Widget build(BuildContext context) {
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
    final nextFollowUpAt = WorkspaceData.firstValue(data, const [
      'nextFollowUpAt',
      'nextVisitAt',
    ]);
    final scalarFields = data.entries
        .where(
          (entry) =>
              !const {
                'id',
                'projectId',
                'leadId',
                'saleId',
                'createdAt',
                'updatedAt',
              }.contains(entry.key) &&
              entry.key != 'displayName' &&
              entry.key != 'fullName' &&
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
    return MetaLiftCard(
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
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ),
              if (status.isNotEmpty)
                MetaLiftStatusBadge(
                  label: WorkspaceData.humanizeValue(status),
                  kind: _statusKind(status),
                ),
            ],
          ),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              WorkspaceData.humanizeValue(subtitle),
              style: const TextStyle(
                color: MetaLiftDesignTokens.secondaryText,
                height: 1.35,
              ),
            ),
          ],
          if (potentialScore is num) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.auto_awesome_outlined,
                  color: MetaLiftDesignTokens.gold,
                  size: 17,
                ),
                const SizedBox(width: 5),
                Text(
                  'Tiềm năng ${potentialScore.round()} / 100',
                  style: const TextStyle(
                    color: MetaLiftDesignTokens.text,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
          if (careScore is num) ...[
            const SizedBox(height: 7),
            Text(
              'Chăm sóc gần nhất: ${careScore.toStringAsFixed(careScore % 1 == 0 ? 0 : 1)} điểm',
              style: const TextStyle(
                color: MetaLiftDesignTokens.secondaryText,
                fontSize: 12,
              ),
            ),
          ],
          if (screenId == 'A09') ...[
            const SizedBox(height: 8),
            MetaLiftCard(
              color: const Color(0xFFF6F6F8),
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
              child: Row(
                children: [
                  const Icon(
                    Icons.support_agent_outlined,
                    size: 16,
                    color: MetaLiftDesignTokens.secondaryText,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      WorkspaceData.firstValue(data, const [
                        'saleDisplayName',
                      ]).ifEmpty('Chưa phân công Sale'),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (screenId == 'A09' && nextFollowUpAt.isNotEmpty) ...[
            const SizedBox(height: 7),
            Text(
              'Lịch chăm sóc tiếp: ${WorkspaceData.humanizeValue(nextFollowUpAt)}',
              style: const TextStyle(
                color: MetaLiftDesignTokens.secondaryText,
                fontSize: 12,
              ),
            ),
          ],
          if (progress is num) ...[
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: (progress.toDouble() / 100).clamp(0, 1),
              minHeight: 6,
              borderRadius: BorderRadius.circular(99),
              backgroundColor: MetaLiftDesignTokens.border,
              color: MetaLiftDesignTokens.gold,
            ),
            const SizedBox(height: 5),
            Text(
              '${progress.round()}% hoàn thành',
              style: const TextStyle(
                color: MetaLiftDesignTokens.secondaryText,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (scalarFields.isNotEmpty) ...[
            const SizedBox(height: 12),
            for (final field in scalarFields)
              Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Text(
                  '${WorkspaceData.labelFor(field.key)}: ${WorkspaceData.humanizeValue(field.value)}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: MetaLiftDesignTokens.secondaryText,
                    fontSize: 12,
                  ),
                ),
              ),
          ],
          if (screenId == 'A09') ...[
            const SizedBox(height: 12),
            const _DisabledScreenAction(
              label: 'Phân công / chuyển Sale',
              reason:
                  'Backend chưa có API phân phối hoặc chuyển Lead. Thông tin hiện tại chỉ đọc.',
            ),
          ] else if (screenId == 'G05' || screenId == 'E09') ...[
            const SizedBox(height: 12),
            const _DisabledScreenAction(
              label: 'Cập nhật bảo trì',
              reason: 'Backend chưa hỗ trợ ghi nhận thao tác bảo trì.',
            ),
          ] else if (onTap != null) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  _openLabel,
                  style: const TextStyle(
                    color: MetaLiftDesignTokens.link,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right_rounded, size: 17),
              ],
            ),
          ],
          if (onSecondaryTap != null) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onSecondaryTap,
                icon: const Icon(Icons.support_agent_outlined, size: 17),
                label: Text(secondaryActionLabel ?? 'Hành động tiếp theo'),
              ),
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

class _EngineerMaintenanceCard extends StatelessWidget {
  const _EngineerMaintenanceCard({required this.data, this.onTap});

  final Map<String, Object?> data;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final owner = WorkspaceData.asMap(data['owner']);
    final name =
        WorkspaceData.firstValue(data, const [
              'customerName',
              'ownerName',
              'displayName',
              'projectName',
              'siteName',
            ])
            .ifEmpty(
              WorkspaceData.firstValue(owner, const [
                'displayName',
                'fullName',
              ]),
            )
            .ifEmpty('Lịch bảo trì');
    final phone = WorkspaceData.firstValue(data, const [
      'phone',
      'customerPhone',
    ]).ifEmpty(WorkspaceData.firstValue(owner, const ['phone']));
    final address =
        WorkspaceData.firstValue(data, const [
          'siteAddress',
          'address',
        ]).ifEmpty(
          WorkspaceData.firstValue(WorkspaceData.asMap(data['site']), const [
            'address',
          ]),
        );
    final date = WorkspaceData.firstValue(data, const [
      'serviceDate',
      'scheduledAt',
      'dueDate',
    ]);
    final cycle = WorkspaceData.firstValue(data, const [
      'serviceCycle',
      'cycleLabel',
      'frequency',
    ]);
    final status = WorkspaceData.firstValue(data, const ['status']);

    return MetaLiftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              if (status.isNotEmpty)
                MetaLiftStatusBadge(label: WorkspaceData.humanizeValue(status)),
            ],
          ),
          if (address.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              address,
              style: const TextStyle(color: MetaLiftDesignTokens.secondaryText),
            ),
          ],
          if (phone.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              phone,
              style: const TextStyle(color: MetaLiftDesignTokens.secondaryText),
            ),
          ],
          if (cycle.isNotEmpty || date.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                if (cycle.isNotEmpty)
                  Text('Chu kỳ: ${WorkspaceData.humanizeValue(cycle)}'),
                if (date.isNotEmpty) Text('Kỳ bảo trì: $date'),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: onTap,
                  icon: const Icon(Icons.build_outlined),
                  label: const Text('Bắt đầu bảo trì'),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: null,
                icon: const Icon(Icons.directions_outlined),
                label: const Text('Chỉ đường'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// CTA bị khóa có giải thích rõ vì sao chưa thể thực hiện thao tác.
class _DisabledScreenAction extends StatelessWidget {
  /// Nhận nhãn action và lý do hiển thị cho người dùng.
  const _DisabledScreenAction({required this.label, required this.reason});

  final String label;
  final String reason;

  /// Render nút vô hiệu hóa kèm phần giải thích giới hạn API.
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: null,
          icon: const Icon(Icons.lock_outline_rounded),
          label: Text(label),
        ),
      ),
      const SizedBox(height: 4),
      Text(
        reason,
        style: const TextStyle(
          color: MetaLiftDesignTokens.secondaryText,
          fontSize: 12,
          height: 1.35,
        ),
      ),
    ],
  );
}

/// Nhãn Screen ID hỗ trợ trace giữa Stitch và mã Flutter.
class WorkspaceScreenIdBadge extends StatelessWidget {
  /// Tạo badge trace cho màn theo ID trong design review.
  const WorkspaceScreenIdBadge({required this.screenId, super.key});

  final String screenId;

  /// Hiển thị ID nhỏ gọn, không tham gia vào dữ liệu nghiệp vụ.
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: MetaLiftStatusBadge(label: screenId),
  );
}

/// Tiện ích chuỗi dùng để fallback khi API trả string rỗng.
extension on String {
  /// Trả [fallback] nếu chuỗi sau trim rỗng, nếu không giữ giá trị gốc.
  String ifEmpty(String fallback) => trim().isEmpty ? fallback : this;
}

/// Suy ra màu badge từ trạng thái API mà không tạo trạng thái mới.
MetaLiftStatusKind _statusKind(Object? value) {
  final status = value?.toString().toUpperCase() ?? '';
  if (status.contains('COMPLETE') ||
      status.contains('APPROVED') ||
      status.contains('SIGNED') ||
      status.contains('ACTIVE') ||
      status == 'SUCCESS') {
    return MetaLiftStatusKind.success;
  }
  if (status.contains('OVERDUE') ||
      status.contains('PENDING') ||
      status.contains('WAITING') ||
      status.contains('NEEDS')) {
    return MetaLiftStatusKind.warning;
  }
  if (status.contains('FAILED') || status.contains('REJECTED')) {
    return MetaLiftStatusKind.error;
  }
  return MetaLiftStatusKind.neutral;
}
