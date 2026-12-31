import 'dart:async';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/shared/commercial/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';

/// Không gian thương mại BD-02 (Phương án, Báo giá, Hợp đồng, Thanh toán & Bảng giá)
/// chuẩn Apple Liquid Glass cho cả Sale và Admin.
class CommercialWorkspaceScreen extends StatefulWidget {
  const CommercialWorkspaceScreen({
    required this.controller,
    required this.role,
    this.contractId,
    this.onOpenContracts,
    super.key,
  });

  final CommercialController controller;
  final String role;
  final String? contractId;
  final VoidCallback? onOpenContracts;

  @override
  State<CommercialWorkspaceScreen> createState() =>
      _CommercialWorkspaceScreenState();
}

enum _CommercialTab { quotations, proposals, contracts, catalog }

class _CommercialWorkspaceScreenState extends State<CommercialWorkspaceScreen> {
  final _money = NumberFormat.decimalPattern('vi_VN');
  List<Map<String, Object?>> _quotations = const [];
  List<Map<String, Object?>> _proposals = const [];
  List<Map<String, Object?>> _priceBooks = const [];
  List<Map<String, Object?>> _leads = const [];
  List<Map<String, Object?>> _paymentRequests = const [];
  List<Map<String, Object?>> _contracts = const [];
  Map<String, Object?> _activePriceBook = const {};
  Map<String, Object?> _profile = const {};
  String? _error;
  bool _loading = true;
  String? _selectedContractId;
  Set<String> _responsibilities = const {};
  _CommercialTab _tab = _CommercialTab.quotations;

  bool get _isAdmin => widget.role == 'ADMIN';
  bool get _canIssuePayments =>
      _isAdmin || _responsibilities.contains('ACCOUNTING');

  @override
  void initState() {
    super.initState();
    if (widget.contractId != null && widget.contractId!.isNotEmpty) {
      _tab = _CommercialTab.contracts;
    }
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final quotations = await widget.controller.read('commercial.quotations');
      final nextQuotations = widget.controller.rows(quotations);
      var nextPriceBooks = _priceBooks;
      var nextProfile = _profile;
      var nextLeads = _leads;
      var nextProposals = _proposals;
      var nextActiveBook = _activePriceBook;
      var nextPaymentRequests = _paymentRequests;
      var nextContracts = _contracts;
      var nextResponsibilities = _responsibilities;
      if (_isAdmin) {
        final results = await Future.wait<Object?>([
          widget.controller.read('commercial.admin.price_books'),
          widget.controller.read('commercial.admin.profile'),
          widget.controller.read('commercial.contracts'),
        ]);
        nextPriceBooks = widget.controller.rows(results[0]);
        nextProfile = WorkspaceData.asMap(results[1]);
        nextContracts = widget.controller.rows(results[2]);
      } else {
        final results = await Future.wait<Object?>([
          widget.controller.read('sale.leads'),
          widget.controller.read('commercial.active_price_book'),
          widget.controller.read('commercial.contracts'),
          widget.controller.read('commercial.proposals'),
        ]);
        nextLeads = widget.controller.rows(results[0]);
        nextActiveBook = WorkspaceData.asMap(results[1]);
        nextContracts = widget.controller.rows(results[2]);
        nextProposals = widget.controller.rows(results[3]);
        try {
          final respData = WorkspaceData.asMap(
            await widget.controller.read('workflow.my.responsibilities'),
          );
          final rawRows = respData['responsibilities'];
          if (rawRows is List) {
            nextResponsibilities = {
              for (final item in rawRows.whereType<Map<Object?, Object?>>())
                if (item['responsibility'] is String)
                  item['responsibility']! as String,
            };
          }
        } catch (_) {
          nextResponsibilities = const {};
        }
      }
      final contractId = widget.contractId ?? _selectedContractId;
      if (contractId != null && contractId.isNotEmpty) {
        nextPaymentRequests = widget.controller.rows(
          await widget.controller.read(
            'commercial.contract.payment_requests',
            pathParameters: {'contractId': contractId},
          ),
        );
      }
      if (!mounted) return;
      setState(() {
        _quotations = nextQuotations;
        _priceBooks = nextPriceBooks;
        _profile = nextProfile;
        _leads = nextLeads;
        _proposals = nextProposals;
        _activePriceBook = nextActiveBook;
        _paymentRequests = nextPaymentRequests;
        _contracts = nextContracts;
        _responsibilities = nextResponsibilities;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _runAction(
    String endpoint, {
    Map<String, String> pathParameters = const {},
    Object? data,
    String? successMessage,
  }) async {
    try {
      await widget.controller.submit(
        endpoint,
        pathParameters: pathParameters,
        data: data,
      );
      if (mounted && successMessage != null) {
        showMlToast(context, successMessage, kind: MlStatusKind.success);
      }
      await _load();
    } catch (error) {
      if (mounted) {
        showMlToast(context, error.toString(), kind: MlStatusKind.error);
      }
    }
  }

  Future<void> _createProposal() async {
    final leads = _leads;
    final book = _activePriceBook;
    if (leads.isEmpty) {
      showMlToast(
        context,
        'Cần có khách hàng (Lead) được giao để lập phương án.',
        kind: MlStatusKind.warning,
      );
      return;
    }
    final rawPriceItems = book['items'];
    final priceItems = rawPriceItems is List
        ? rawPriceItems
              .whereType<Map<Object?, Object?>>()
              .map(WorkspaceData.asMap)
              .toList(growable: false)
        : const <Map<String, Object?>>[];
    final result = await showMlGlassSheet<Map<String, Object?>>(
      context: context,
      title: priceItems.isEmpty
          ? 'Phương án & bản vẽ sơ bộ'
          : 'Phương án & báo giá',
      subtitle: 'Khai báo thông số nhiều thang và chọn hạng mục áp dụng.',
      builder: (_) => _ProposalSheet(leads: leads, priceItems: priceItems),
    );
    if (result == null) return;
    try {
      final leadId = result.remove('leadId') as String;
      final quoteRequest = result.remove('quotation');
      final proposal = WorkspaceData.asMap(
        await widget.controller.submit(
          'commercial.proposal.create',
          pathParameters: {'leadId': leadId},
          data: result,
        ),
      );
      final proposalId = WorkspaceData.firstValue(proposal, ['id']);
      final isDraftOnly = proposal['isDraftOnly'] == true;
      final missingSummary = _formatMissingDimensions(
        proposal['missingDimensions'],
      );
      if (isDraftOnly) {
        if (mounted) {
          showMlToast(
            context,
            missingSummary.isEmpty
                ? 'Đã lưu nháp phương án; cần bổ sung đủ kích thước để dựng bản vẽ.'
                : 'Đã lưu nháp phương án. Thiếu kích thước: $missingSummary',
            kind: MlStatusKind.warning,
          );
        }
      } else if (quoteRequest is Map<Object?, Object?>) {
        final createdQuotation = await widget.controller.submit(
          'commercial.quotation.create',
          pathParameters: {'proposalId': proposalId},
          data: WorkspaceData.asMap(quoteRequest),
        );
        final quotationId = WorkspaceData.firstValue(
          WorkspaceData.asMap(createdQuotation),
          ['id'],
        );
        await widget.controller.submit(
          'commercial.quotation.submit',
          pathParameters: {'quotationId': quotationId},
        );
        if (mounted) {
          showMlToast(
            context,
            'Đã tạo phương án và trình duyệt báo giá.',
            kind: MlStatusKind.success,
          );
        }
      } else if (mounted) {
        showMlToast(
          context,
          'Đã lưu phương án và đưa bản vẽ sơ bộ vào hàng đợi.',
          kind: MlStatusKind.success,
        );
      }
      await _load();
    } catch (error) {
      if (mounted) {
        showMlToast(context, error.toString(), kind: MlStatusKind.error);
      }
    }
  }

  Future<void> _editDraftProposal(Map<String, Object?> proposal) async {
    final proposalId = WorkspaceData.firstValue(proposal, ['id']);
    final payload = WorkspaceData.asMap(proposal['payload']);
    final result = await showMlGlassSheet<Map<String, Object?>>(
      context: context,
      title: 'Bổ sung kích thước phương án',
      subtitle: 'Hoàn thiện 5 thông số hố thang để hệ thống tự dựng bản vẽ.',
      builder: (_) => _ProposalSheet(
        leads: _leads,
        priceItems: const [],
        initialLeadId: WorkspaceData.firstValue(proposal, ['leadId']),
        initialPayload: payload,
        isEditingDraft: true,
      ),
    );
    if (result == null) return;
    try {
      result.remove('leadId');
      result.remove('quotation');
      final updated = WorkspaceData.asMap(
        await widget.controller.submit(
          'commercial.proposal.update',
          pathParameters: {'proposalId': proposalId},
          data: result,
        ),
      );
      final missingSummary = _formatMissingDimensions(
        updated['missingDimensions'],
      );
      if (mounted) {
        showMlToast(
          context,
          updated['isDraftOnly'] == true
              ? 'Đã cập nhật nháp. Vẫn còn thiếu: $missingSummary'
              : 'Đã bổ sung đủ kích thước và đưa bản vẽ sơ bộ vào hàng đợi.',
          kind: updated['isDraftOnly'] == true
              ? MlStatusKind.warning
              : MlStatusKind.success,
        );
      }
      await _load();
    } catch (error) {
      if (mounted) {
        showMlToast(context, error.toString(), kind: MlStatusKind.error);
      }
    }
  }

  Future<void> _createPriceBook() async {
    final payload = await showMlGlassSheet<Map<String, Object?>>(
      context: context,
      title: 'Tạo phiên bản bảng giá',
      subtitle: 'Nhập tên bảng giá, thuế VAT và danh sách hạng mục áp dụng.',
      builder: (_) => const _PriceBookSheet(),
    );
    if (payload == null) return;
    await _runAction(
      'commercial.admin.price_book.create',
      data: payload,
      successMessage: 'Đã lưu phiên bản bảng giá nháp.',
    );
  }

  Future<void> _editProfile() async {
    final payload = await showMlGlassSheet<Map<String, Object?>>(
      context: context,
      title: 'Hồ sơ pháp nhân & tài khoản',
      subtitle: 'Thông tin này sẽ được in trực tiếp trên báo giá và đề nghị thanh toán mới.',
      builder: (_) => _ProfileSheet(initial: _profile),
    );
    if (payload == null) return;
    await _runAction(
      'commercial.admin.profile.update',
      data: payload,
      successMessage: 'Đã cập nhật hồ sơ công ty.',
    );
  }

  Future<void> _openDocuments(Map<String, Object?> quotation) async {
    final quotationId = WorkspaceData.firstValue(quotation, ['id']);
    try {
      final documents = widget.controller.rows(
        await widget.controller.read(
          'commercial.quotation.documents',
          pathParameters: {'quotationId': quotationId},
        ),
      );
      if (!mounted) return;
      await showMlGlassSheet<void>(
        context: context,
        title: 'Tài liệu báo giá',
        subtitle: 'Tải về bản PDF, Word hoặc ghi nhận lịch sử gửi khách.',
        builder: (sheetContext) => _DocumentListSheet(
          documents: documents,
          emptyMessage: 'Tài liệu sẽ xuất hiện sau khi Admin duyệt báo giá.',
          allowDeliveryRecord: !_isAdmin,
          onDownload: _saveDocument,
          onRecordDelivery: _recordDelivery,
        ),
      );
    } catch (error) {
      if (mounted) {
        showMlToast(context, error.toString(), kind: MlStatusKind.error);
      }
    }
  }

  Future<void> _openProposalDrawings(String proposalId) async {
    try {
      final documents = widget.controller.rows(
        await widget.controller.read(
          'commercial.proposal.drawings',
          pathParameters: {'proposalId': proposalId},
        ),
      );
      if (!mounted) return;
      await showMlGlassSheet<void>(
        context: context,
        title: 'Bản vẽ sơ bộ',
        subtitle: 'Tài liệu tham khảo cấu hình và kích thước thang máy.',
        builder: (_) => _DocumentListSheet(
          documents: documents,
          emptyMessage: 'Chưa có phiên bản bản vẽ nào được tạo.',
          allowDeliveryRecord: false,
          onDownload: _saveDocument,
          onRecordDelivery: _recordDelivery,
        ),
      );
    } catch (error) {
      if (mounted) {
        showMlToast(context, error.toString(), kind: MlStatusKind.error);
      }
    }
  }

  Future<void> _saveDocument(String documentId, String format) async {
    try {
      final bytes = await widget.controller.downloadDocument(
        documentId,
        format,
      );
      await FilePicker.saveFile(
        fileName: 'metalift_${documentId.substring(0, 8)}.$format',
        bytes: Uint8List.fromList(bytes),
        mimeType: format == 'pdf' ? 'application/pdf' : 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
        dialogTitle: 'Lưu tài liệu Meta Lift',
      );
      if (mounted) {
        showMlToast(context, 'Đã lưu tài liệu.', kind: MlStatusKind.success);
      }
    } catch (error) {
      if (mounted) {
        showMlToast(context, error.toString(), kind: MlStatusKind.error);
      }
    }
  }

  Future<void> _recordDelivery(String documentId) async {
    final submitted = await showMlGlassSheet<String>(
      context: context,
      title: 'Ghi nhận đã gửi khách',
      subtitle: 'Lưu vết kênh gửi báo giá (Zalo, Email hoặc bản in).',
      builder: (_) => const _DeliveryReferenceSheet(),
    );
    if (submitted == null || submitted.isEmpty) return;
    await _runAction(
      'commercial.document.delivery',
      pathParameters: {'documentId': documentId},
      data: {
        'channel': 'OTHER',
        'deliveredAt': DateTime.now().toUtc().toIso8601String(),
        'externalReference': submitted,
        'evidenceRefs': <String>[],
      },
      successMessage: 'Đã lưu lịch sử chia sẻ tài liệu.',
    );
  }

  Future<void> _createContractRequest(Map<String, Object?> quote) async {
    final leadId = WorkspaceData.firstValue(quote, ['leadId']);
    final lead = _leads.cast<Map<String, Object?>>().where((item) {
      return WorkspaceData.firstValue(item, ['id', 'leadId']) == leadId;
    }).firstOrNull;
    final customer = await showMlGlassSheet<Map<String, Object?>>(
      context: context,
      title: 'Thông tin yêu cầu hợp đồng',
      subtitle: 'Khởi tạo hồ sơ pháp lý từ báo giá khách đã đồng ý.',
      builder: (_) =>
          _ContractRequestSheet(quote: quote, lead: lead ?? const {}),
    );
    if (customer == null) return;
    try {
      await widget.controller.submit(
        'sale.contract.request.create',
        data: {
          'leadId': leadId,
          'quotationId': WorkspaceData.firstValue(quote, ['id']),
          'customer': customer,
        },
      );
      if (mounted) {
        showMlToast(
          context,
          'Đã tạo yêu cầu hợp đồng từ báo giá được chấp thuận.',
          kind: MlStatusKind.success,
        );
      }
      widget.onOpenContracts?.call();
    } catch (error) {
      if (mounted) {
        showMlToast(context, error.toString(), kind: MlStatusKind.error);
      }
    }
  }

  Future<void> _requestQuoteChanges(String quotationId) async {
    final reason = await showMlGlassSheet<String>(
      context: context,
      title: 'Yêu cầu chỉnh sửa báo giá',
      subtitle: 'Nhập phản hồi chi tiết để Sale điều chỉnh lại báo giá.',
      builder: (_) => const _ReasonSheet(label: 'Lý do cần sửa *'),
    );
    if (reason == null || reason.isEmpty) return;
    await _runAction(
      'commercial.quotation.decision',
      pathParameters: {'quotationId': quotationId},
      data: {'decision': 'REQUEST_CHANGES', 'reason': reason},
      successMessage: 'Đã gửi yêu cầu chỉnh sửa cho Sale.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.ml.colors;
    final segments = _isAdmin
        ? [
            MlSegmentOption(
              value: _CommercialTab.quotations,
              label: 'Báo giá (${_quotations.length})',
            ),
            MlSegmentOption(
              value: _CommercialTab.contracts,
              label: 'Hợp đồng (${_contracts.length})',
            ),
            const MlSegmentOption(
              value: _CommercialTab.catalog,
              label: 'Bảng giá',
            ),
          ]
        : [
            MlSegmentOption(
              value: _CommercialTab.quotations,
              label: 'Báo giá (${_quotations.length})',
            ),
            MlSegmentOption(
              value: _CommercialTab.proposals,
              label: 'Phương án (${_proposals.length})',
            ),
            MlSegmentOption(
              value: _CommercialTab.contracts,
              label: 'Hợp đồng (${_contracts.length})',
            ),
          ];

    final effectiveTab = segments.any((option) => option.value == _tab)
        ? _tab
        : segments.first.value;

    return MlPageScaffold(
      title: _isAdmin ? 'Hồ sơ thương mại' : 'Báo giá & Hồ sơ',
      subtitle: _isAdmin
          ? 'Duyệt báo giá, quản trị bảng giá và thông tin pháp nhân.'
          : 'Lập phương án nhiều thang, dựng bản vẽ sơ bộ và tạo báo giá.',
      onRefresh: _load,
      actions: [
        if (_isAdmin)
          MlIconChip(
            icon: Icons.add_rounded,
            tooltip: 'Thêm phiên bản bảng giá',
            tinted: true,
            onPressed: _createPriceBook,
          )
        else
          MlIconChip(
            icon: Icons.post_add_rounded,
            tooltip: _activePriceBook.isEmpty ? 'Tạo phương án' : 'Tạo báo giá',
            tinted: true,
            onPressed: _loading || _leads.isEmpty ? null : _createProposal,
          ),
        MlIconChip(
          icon: Icons.refresh_rounded,
          tooltip: 'Tải lại',
          onPressed: _loading ? null : _load,
        ),
      ],
      children: [
        if (!_isAdmin) ...[
          MlCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _activePriceBook.isEmpty
                        ? colors.warningSoft
                        : colors.accentSoft,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    Icons.price_check_outlined,
                    color: _activePriceBook.isEmpty
                        ? colors.warning
                        : colors.accent,
                    size: 20,
                  ),
                ),
                const SizedBox(width: MlSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _activePriceBook.isEmpty
                            ? 'Chưa có bảng giá đang hiệu lực'
                            : '${_activePriceBook['name']} · v${_activePriceBook['version']}',
                        style: context.ml.typography.subheadEmphasized.copyWith(
                          color: colors.label,
                        ),
                      ),
                      Text(
                        _activePriceBook.isEmpty
                            ? 'Vẫn có thể lưu phương án và tạo bản vẽ sơ bộ.'
                            : 'Bảng giá đang áp dụng cho báo giá mới.',
                        style: context.ml.typography.caption1.copyWith(
                          color: colors.secondaryLabel,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                MlButton(
                  label: _activePriceBook.isEmpty
                      ? 'Tạo phương án'
                      : 'Tạo báo giá',
                  size: MlButtonSize.compact,
                  onPressed: _loading || _leads.isEmpty
                      ? null
                      : _createProposal,
                ),
              ],
            ),
          ),
          const SizedBox(height: MlSpacing.md),
        ],
        MlSegmentedControl<_CommercialTab>(
          options: segments,
          selected: effectiveTab,
          onChanged: (value) => setState(() => _tab = value),
        ),
        if (_error != null) ...[
          const SizedBox(height: MlSpacing.md),
          MlBanner(message: _error!, kind: MlStatusKind.error),
        ],
        const SizedBox(height: MlSpacing.lg),
        if (_loading &&
            _quotations.isEmpty &&
            _proposals.isEmpty &&
            _contracts.isEmpty &&
            _priceBooks.isEmpty)
          const MlLoadingState(label: 'Đang tải hồ sơ thương mại…')
        else if (effectiveTab == _CommercialTab.quotations)
          ..._buildQuotationsTab()
        else if (effectiveTab == _CommercialTab.proposals)
          ..._buildProposalsTab()
        else if (effectiveTab == _CommercialTab.contracts)
          ..._buildContractsTab()
        else
          ..._buildAdminCatalogTab(),
      ],
    );
  }

  List<Widget> _buildQuotationsTab() {
    if (_quotations.isEmpty) {
      return [
        MlEmptyState(
          title: 'Chưa có báo giá',
          message: _isAdmin
              ? 'Báo giá do Sale trình duyệt sẽ hiển thị tại đây.'
              : 'Lập phương án có đủ kích thước để tạo và trình duyệt báo giá.',
          icon: Icons.request_quote_outlined,
          actionLabel: !_isAdmin && _leads.isNotEmpty
              ? 'Tạo báo giá mới'
              : null,
          onAction: !_isAdmin && _leads.isNotEmpty ? _createProposal : null,
        ),
      ];
    }
    return [
      MlSectionHeader(
        'Danh sách báo giá',
        trailingText: '${_quotations.length} hồ sơ',
      ),
      for (final quotation in _quotations) ...[
        _quotationCard(quotation),
        const SizedBox(height: MlSpacing.md),
      ],
    ];
  }

  List<Widget> _buildProposalsTab() {
    if (_proposals.isEmpty) {
      return [
        MlEmptyState(
          title: 'Chưa có phương án sơ bộ',
          message:
              'Khởi tạo phương án nhiều thang để sinh bản vẽ sơ bộ tự động.',
          icon: Icons.architecture_outlined,
          actionLabel: _leads.isNotEmpty ? 'Tạo phương án' : null,
          onAction: _leads.isNotEmpty ? _createProposal : null,
        ),
      ];
    }
    return [
      MlSectionHeader(
        'Phương án & bản vẽ sơ bộ',
        trailingText: '${_proposals.length} phương án',
      ),
      for (final proposal in _proposals) ...[
        _proposalCard(proposal),
        const SizedBox(height: MlSpacing.sm),
      ],
    ];
  }

  List<Widget> _buildContractsTab() {
    return [
      MlSectionHeader(
        'Hợp đồng đã ký',
        trailingText: '${_contracts.length} hợp đồng',
      ),
      if (_contracts.isEmpty)
        const MlEmptyState(
          title: 'Chưa có hợp đồng đã ký',
          message: 'Chọn một hợp đồng đã ký tại đây để xem và phát hành đề nghị thanh toán.',
          icon: Icons.description_outlined,
        )
      else
        for (final contract in _contracts) ...[
          _contractCard(contract),
          const SizedBox(height: MlSpacing.sm),
        ],
      if (_paymentRequests.isNotEmpty) ...[
        const SizedBox(height: MlSpacing.xl),
        MlSectionHeader(
          'Đề nghị thanh toán',
          trailingText: '${_paymentRequests.length} đợt',
        ),
        for (final payment in _paymentRequests) ...[
          _paymentRequestCard(payment),
          const SizedBox(height: MlSpacing.sm),
        ],
      ],
    ];
  }

  List<Widget> _buildAdminCatalogTab() {
    final colors = context.ml.colors;
    return [
      MlSectionHeader(
        'Bảng giá sản phẩm',
        trailing: MlButton(
          label: 'Thêm phiên bản',
          icon: Icons.add_rounded,
          variant: MlButtonVariant.tonal,
          size: MlButtonSize.compact,
          onPressed: _createPriceBook,
        ),
      ),
      if (_priceBooks.isEmpty)
        const MlEmptyState(
          title: 'Chưa có bảng giá',
          message: 'Tạo và kích hoạt phiên bản bảng giá đầu tiên để Sale lập báo giá.',
          icon: Icons.sell_outlined,
        )
      else
        MlInsetGroup(
          children: [
            for (final book in _priceBooks)
              MlListRow(
                title:
                    '${book['name'] ?? 'Bảng giá'} · v${book['version'] ?? '—'}',
                subtitle:
                    '${WorkspaceData.humanizeValue(book['status'])} • VAT ${((book['vatRateBasisPoints'] as num?) ?? 0) / 100}%',
                leading: Icon(
                  Icons.sell_outlined,
                  color: book['status'] == 'ACTIVE'
                      ? colors.success
                      : colors.secondaryLabel,
                  size: 20,
                ),
                showChevron: false,
                trailing: book['status'] == 'DRAFT'
                    ? MlButton(
                        label: 'Kích hoạt',
                        variant: MlButtonVariant.tonal,
                        size: MlButtonSize.compact,
                        onPressed: () => _runAction(
                          'commercial.admin.price_book.publish',
                          pathParameters: {
                            'priceBookId': WorkspaceData.firstValue(book, [
                              'id',
                            ]),
                          },
                          successMessage: 'Đã kích hoạt bảng giá.',
                        ),
                      )
                    : MlStatusBadge(
                        label: WorkspaceData.humanizeValue(book['status']),
                        kind: mlStatusKindFrom(book['status']),
                      ),
              ),
          ],
        ),
      const SizedBox(height: MlSpacing.xl),
      const MlSectionHeader('Pháp nhân & tài khoản nhận tiền'),
      MlInsetGroup(
        children: [
          MlListRow(
            title: WorkspaceData.firstValue(_profile, ['companyName']).isEmpty
                ? 'Chưa cấu hình thông tin công ty'
                : WorkspaceData.firstValue(_profile, ['companyName']),
            subtitle: [
              if (WorkspaceData.firstValue(_profile, ['taxCode']).isNotEmpty)
                'MST: ${WorkspaceData.firstValue(_profile, ['taxCode'])}',
              if (WorkspaceData.firstValue(_profile, ['bankName']).isNotEmpty)
                WorkspaceData.firstValue(_profile, ['bankName']),
            ].join(' • '),
            leading: Icon(
              Icons.business_outlined,
              color: colors.gold,
              size: 20,
            ),
            trailing: Icon(Icons.edit_outlined, size: 18, color: colors.accent),
            showChevron: false,
            onTap: _editProfile,
          ),
        ],
      ),
    ];
  }

  Widget _quotationCard(Map<String, Object?> quote) {
    final theme = context.ml;
    final colors = theme.colors;
    final id = WorkspaceData.firstValue(quote, ['id']);
    final status = WorkspaceData.firstValue(quote, ['status']);
    final total = (quote['totalAmount'] as num?)?.toInt() ?? 0;

    return MlCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  '${quote['customerName'] ?? 'Khách hàng'} · v${quote['version'] ?? '—'}',
                  style: theme.typography.headline.copyWith(
                    color: colors.label,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              MlStatusBadge(
                label: WorkspaceData.humanizeValue(status),
                kind: mlStatusKindFrom(status),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${_money.format(total)} đ',
            style: theme.typography.title2Emphasized.tabular.copyWith(
              color: colors.accent,
            ),
          ),
          Text(
            'Tổng giá trị sau VAT${quote['validUntil'] != null ? ' • Hiệu lực đến ${quote['validUntil']}' : ''}',
            style: theme.typography.caption1.copyWith(
              color: colors.secondaryLabel,
            ),
          ),
          if (quote['decisionReason'] is String &&
              (quote['decisionReason'] as String).isNotEmpty) ...[
            const SizedBox(height: MlSpacing.sm),
            MlBanner(
              title: 'Phản hồi duyệt',
              message: quote['decisionReason']! as String,
              kind: MlStatusKind.warning,
            ),
          ],
          const SizedBox(height: MlSpacing.md),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              MlButton(
                label: 'Tài liệu',
                icon: Icons.folder_open_outlined,
                variant: MlButtonVariant.secondary,
                size: MlButtonSize.compact,
                onPressed: () => _openDocuments(quote),
              ),
              if (_isAdmin && status == 'PENDING_APPROVAL') ...[
                MlButton(
                  label: 'Duyệt',
                  icon: Icons.check_rounded,
                  size: MlButtonSize.compact,
                  onPressed: () => _runAction(
                    'commercial.quotation.decision',
                    pathParameters: {'quotationId': id},
                    data: const {'decision': 'APPROVE'},
                    successMessage: 'Đã duyệt báo giá.',
                  ),
                ),
                MlButton(
                  label: 'Yêu cầu sửa',
                  variant: MlButtonVariant.secondary,
                  size: MlButtonSize.compact,
                  onPressed: () => _requestQuoteChanges(id),
                ),
              ],
              if (!_isAdmin && (status == 'APPROVED' || status == 'SENT'))
                MlButton(
                  label: 'Khách đồng ý',
                  icon: Icons.thumb_up_outlined,
                  variant: MlButtonVariant.tonal,
                  size: MlButtonSize.compact,
                  onPressed: () => _runAction(
                    'commercial.quotation.accept',
                    pathParameters: {'quotationId': id},
                    successMessage: 'Đã ghi nhận khách chấp thuận báo giá.',
                  ),
                ),
              if (!_isAdmin && status == 'ACCEPTED')
                MlButton(
                  label: 'Tạo yêu cầu hợp đồng',
                  icon: Icons.assignment_turned_in_outlined,
                  size: MlButtonSize.compact,
                  onPressed: () => _createContractRequest(quote),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _paymentRequestCard(Map<String, Object?> payment) {
    final theme = context.ml;
    final colors = theme.colors;
    final status = WorkspaceData.firstValue(payment, ['status']);
    final amount = (payment['amount'] as num?)?.toInt() ?? 0;
    final id = WorkspaceData.firstValue(payment, ['id']);

    return MlCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: colors.goldSoft,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(Icons.payments_outlined, color: colors.gold, size: 20),
          ),
          const SizedBox(width: MlSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  WorkspaceData.humanizeValue(payment['installment']),
                  style: theme.typography.subheadEmphasized.copyWith(
                    color: colors.label,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${_money.format(amount)} đ • ${WorkspaceData.humanizeValue(status)}',
                  style: theme.typography.footnote.tabular.copyWith(
                    color: colors.secondaryLabel,
                  ),
                ),
              ],
            ),
          ),
          if (_canIssuePayments && status == 'DRAFT')
            MlButton(
              label: 'Phát hành',
              variant: MlButtonVariant.tonal,
              size: MlButtonSize.compact,
              onPressed: () => _runAction(
                'commercial.payment_request.issue',
                pathParameters: {'paymentRequestId': id},
                successMessage: 'Đã phát hành đề nghị thanh toán.',
              ),
            )
          else
            MlStatusBadge(
              label: WorkspaceData.humanizeValue(status),
              kind: mlStatusKindFrom(status),
            ),
        ],
      ),
    );
  }

  Widget _proposalCard(Map<String, Object?> proposal) {
    final theme = context.ml;
    final colors = theme.colors;
    final proposalId = WorkspaceData.firstValue(proposal, ['id']);
    final drawingStatus = WorkspaceData.firstValue(proposal, ['drawingStatus']);
    final isDraftOnly = proposal['isDraftOnly'] == true;
    final missingSummary = _formatMissingDimensions(
      proposal['missingDimensions'],
    );

    return MlCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: isDraftOnly ? colors.warningSoft : colors.accentSoft,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  Icons.architecture_outlined,
                  color: isDraftOnly ? colors.warning : colors.accent,
                  size: 20,
                ),
              ),
              const SizedBox(width: MlSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      WorkspaceData.firstValue(proposal, ['customerName']),
                      style: theme.typography.headline.copyWith(
                        color: colors.label,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isDraftOnly
                          ? 'Phương án v${proposal['version'] ?? '—'} • Nháp (thiếu kích thước)'
                          : 'Phương án v${proposal['version'] ?? '—'} • Bản vẽ ${drawingStatus.isEmpty ? 'chưa tạo' : WorkspaceData.humanizeValue(drawingStatus)}',
                      style: theme.typography.caption1.copyWith(
                        color: colors.secondaryLabel,
                      ),
                    ),
                  ],
                ),
              ),
              MlIconChip(
                icon: Icons.open_in_new_rounded,
                tooltip: 'Xem bản vẽ',
                useGlass: false,
                onPressed: () => _openProposalDrawings(proposalId),
              ),
            ],
          ),
          if (isDraftOnly) ...[
            if (missingSummary.isNotEmpty) ...[
              const SizedBox(height: MlSpacing.sm),
              MlBanner(
                message: 'Thiếu kích thước: $missingSummary',
                kind: MlStatusKind.warning,
              ),
            ],
            const SizedBox(height: MlSpacing.sm),
            MlButton(
              label: 'Bổ sung kích thước',
              icon: Icons.edit_outlined,
              variant: MlButtonVariant.tonal,
              size: MlButtonSize.compact,
              onPressed: () => _editDraftProposal(proposal),
            ),
          ],
        ],
      ),
    );
  }

  Widget _contractCard(Map<String, Object?> contract) {
    final theme = context.ml;
    final colors = theme.colors;
    final contractId = WorkspaceData.firstValue(contract, ['id', 'contractId']);
    final total = (contract['totalAmount'] as num?)?.toInt();
    final selected = (_selectedContractId ?? widget.contractId) == contractId;

    return MlCard(
      backgroundColor: selected
          ? Color.alphaBlend(colors.accentSoft, colors.surface)
          : null,
      onTap: () {
        setState(() => _selectedContractId = contractId);
        unawaited(_load());
      },
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: selected ? colors.accent : colors.surfaceSecondary,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              selected ? Icons.check_rounded : Icons.payments_outlined,
              color: selected ? colors.onAccent : colors.accent,
              size: 20,
            ),
          ),
          const SizedBox(width: MlSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  WorkspaceData.firstValue(contract, ['customerName']),
                  style: theme.typography.subheadEmphasized.copyWith(
                    color: colors.label,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    WorkspaceData.firstValue(contract, ['serviceName']),
                    if (total != null) '${_money.format(total)} đ',
                  ].where((part) => part.isNotEmpty).join(' • '),
                  style: theme.typography.caption1.tabular.copyWith(
                    color: colors.secondaryLabel,
                  ),
                ),
              ],
            ),
          ),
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

class _DocumentListSheet extends StatelessWidget {
  const _DocumentListSheet({
    required this.documents,
    required this.emptyMessage,
    required this.allowDeliveryRecord,
    required this.onDownload,
    required this.onRecordDelivery,
  });

  final List<Map<String, Object?>> documents;
  final String emptyMessage;
  final bool allowDeliveryRecord;
  final Future<void> Function(String documentId, String format) onDownload;
  final Future<void> Function(String documentId) onRecordDelivery;

  @override
  Widget build(BuildContext context) {
    final colors = context.ml.colors;
    if (documents.isEmpty) {
      return MlEmptyState(
        title: 'Chưa có tài liệu',
        message: emptyMessage,
        icon: Icons.folder_open_outlined,
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MlInsetGroup(
          children: [
            for (final document in documents)
              MlListRow(
                title: 'Phiên bản ${document['version'] ?? '—'}',
                subtitle: WorkspaceData.humanizeValue(document['status']),
                leading: Icon(
                  Icons.description_outlined,
                  color: colors.accent,
                  size: 20,
                ),
                showChevron: false,
                trailing: document['status'] == 'READY'
                    ? Wrap(
                        spacing: 4,
                        children: [
                          MlIconChip(
                            icon: Icons.picture_as_pdf_outlined,
                            tooltip: 'Lưu PDF',
                            useGlass: false,
                            onPressed: () => onDownload(
                              WorkspaceData.firstValue(document, ['id']),
                              'pdf',
                            ),
                          ),
                          MlIconChip(
                            icon: Icons.description_outlined,
                            tooltip: 'Lưu Word',
                            useGlass: false,
                            onPressed: () => onDownload(
                              WorkspaceData.firstValue(document, ['id']),
                              'docx',
                            ),
                          ),
                          if (allowDeliveryRecord)
                            MlIconChip(
                              icon: Icons.send_outlined,
                              tooltip: 'Ghi nhận đã gửi khách',
                              useGlass: false,
                              onPressed: () => onRecordDelivery(
                                WorkspaceData.firstValue(document, ['id']),
                              ),
                            ),
                        ],
                      )
                    : MlStatusBadge(
                        label: WorkspaceData.humanizeValue(document['status']),
                        kind: mlStatusKindFrom(document['status']),
                      ),
              ),
          ],
        ),
        const SizedBox(height: MlSpacing.md),
        MlButton(
          label: 'Đóng',
          variant: MlButtonVariant.secondary,
          expand: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

class _DeliveryReferenceSheet extends StatefulWidget {
  const _DeliveryReferenceSheet();

  @override
  State<_DeliveryReferenceSheet> createState() =>
      _DeliveryReferenceSheetState();
}

class _DeliveryReferenceSheetState extends State<_DeliveryReferenceSheet> {
  final _reference = TextEditingController();

  @override
  void dispose() {
    _reference.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      MlTextField(
        controller: _reference,
        label: 'Mã tin nhắn, email hoặc ghi chú gửi *',
      ),
      const SizedBox(height: MlSpacing.lg),
      Row(
        children: [
          Expanded(
            child: MlButton(
              label: 'Hủy',
              variant: MlButtonVariant.secondary,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: MlButton(
              label: 'Lưu lịch sử',
              icon: Icons.check_rounded,
              onPressed: () =>
                  Navigator.of(context).pop(_reference.text.trim()),
            ),
          ),
        ],
      ),
    ],
  );
}

class _ReasonSheet extends StatefulWidget {
  const _ReasonSheet({required this.label});

  final String label;

  @override
  State<_ReasonSheet> createState() => _ReasonSheetState();
}

class _ReasonSheetState extends State<_ReasonSheet> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      MlTextField(
        controller: _controller,
        label: widget.label,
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
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: MlButton(
              label: 'Gửi phản hồi',
              icon: Icons.send_rounded,
              onPressed: () =>
                  Navigator.of(context).pop(_controller.text.trim()),
            ),
          ),
        ],
      ),
    ],
  );
}

class _ProposalSheet extends StatefulWidget {
  const _ProposalSheet({
    required this.leads,
    required this.priceItems,
    this.initialLeadId,
    this.initialPayload,
    this.isEditingDraft = false,
  });

  final List<Map<String, Object?>> leads;
  final List<Map<String, Object?>> priceItems;
  final String? initialLeadId;
  final Map<String, Object?>? initialPayload;
  final bool isEditingDraft;

  @override
  State<_ProposalSheet> createState() => _ProposalSheetState();
}

class _ProposalSheetState extends State<_ProposalSheet> {
  final _address = TextEditingController();
  final _discount = TextEditingController(text: '0');
  final _discountReason = TextEditingController();
  final _lifts = <_LiftDraft>[];
  String? _leadId;
  String _houseType = 'NEW';
  String? _validationError;

  @override
  void initState() {
    super.initState();
    _leadId = widget.initialLeadId;
    final payload = widget.initialPayload;
    if (payload != null && payload.isNotEmpty) {
      _address.text = WorkspaceData.firstValue(payload, const ['siteAddress']);
      final houseType = WorkspaceData.firstValue(payload, const ['houseType']);
      if (houseType == 'NEW' || houseType == 'RENOVATION') {
        _houseType = houseType;
      }
      final rawLifts = payload['lifts'];
      if (rawLifts is List && rawLifts.isNotEmpty) {
        for (final raw in rawLifts.whereType<Map<Object?, Object?>>()) {
          _lifts.add(_LiftDraft.fromJson(WorkspaceData.asMap(raw)));
        }
      }
    }
    if (_lifts.isEmpty) _lifts.add(_LiftDraft());
    for (final lift in _lifts) {
      _selectRequiredItems(lift);
    }
  }

  void _selectRequiredItems(_LiftDraft lift) {
    for (final item in widget.priceItems) {
      if (item['required'] == true &&
          item['id'] != null &&
          _priceItemApplies(item, lift)) {
        lift.selectedPriceItemIds.add(item['id'].toString());
      }
    }
  }

  void _syncSelectedItems(_LiftDraft lift) {
    for (final item in widget.priceItems) {
      final id = item['id']?.toString();
      if (id == null) continue;
      if (!_priceItemApplies(item, lift)) {
        lift.selectedPriceItemIds.remove(id);
      } else if (item['required'] == true) {
        lift.selectedPriceItemIds.add(id);
      }
    }
  }

  void _addLift() {
    final lift = _LiftDraft();
    _selectRequiredItems(lift);
    setState(() => _lifts.add(lift));
  }

  @override
  void dispose() {
    _address.dispose();
    _discount.dispose();
    _discountReason.dispose();
    for (final lift in _lifts) {
      lift.dispose();
    }
    super.dispose();
  }

  void _submit() {
    if (_leadId == null || _leadId!.isEmpty) {
      setState(() => _validationError = 'Vui lòng chọn khách hàng / Lead.');
      return;
    }
    if (_address.text.trim().isEmpty) {
      setState(() => _validationError = 'Vui lòng nhập địa chỉ công trình.');
      return;
    }
    if (_lifts.isEmpty) {
      setState(() => _validationError = 'Cần ít nhất một cấu hình thang.');
      return;
    }
    final lifts = <Map<String, Object?>>[];
    var hasMissingDimensions = false;
    for (var index = 0; index < _lifts.length; index++) {
      final lift = _lifts[index];
      final values = lift.values();
      if (values == null) {
        setState(
          () => _validationError =
              'Vui lòng kiểm tra thông số tải trọng, tốc độ, số tầng, điểm dừng và kích thước dương ở Thang ${index + 1}.',
        );
        return;
      }
      if (values.sublist(4).any((v) => v == null)) hasMissingDimensions = true;
      lifts.add({
        'code': lift.code.text.trim().isEmpty
            ? 'TH-${index + 1}'
            : lift.code.text.trim(),
        'name': lift.name.text.trim().isEmpty
            ? 'Thang ${index + 1}'
            : lift.name.text.trim(),
        'elevatorType': lift.type,
        'capacityKg': values[0],
        'speedMetersPerSecond': values[1],
        'floorCount': values[2],
        'stops': values[3],
        'pitWidthMm': values[4],
        'pitDepthMm': values[5],
        'shaftWidthMm': values[6],
        'shaftDepthMm': values[7],
        'ohHeightMm': values[8],
        'floorHeightsMm': <int>[],
        'selectedPriceItemIds': lift.selectedPriceItemIds.toList(),
      });
    }
    final discount = int.tryParse(_discount.text.trim()) ?? -1;
    if (widget.priceItems.isNotEmpty && !hasMissingDimensions) {
      if (discount < 0) {
        setState(
          () => _validationError = 'Chiết khấu phải là số nguyên không âm.',
        );
        return;
      }
      if (discount > 0 && _discountReason.text.trim().isEmpty) {
        setState(
          () => _validationError = 'Vui lòng nhập lý do khi có chiết khấu.',
        );
        return;
      }
    }
    setState(() => _validationError = null);
    final result = <String, Object?>{
      'leadId': _leadId,
      'siteAddress': _address.text.trim(),
      'houseType': _houseType,
      'lifts': lifts,
    };
    if (widget.priceItems.isNotEmpty && !hasMissingDimensions) {
      result['quotation'] = {
        'discountAmount': discount,
        'discountReason': _discountReason.text.trim().isEmpty
            ? null
            : _discountReason.text.trim(),
        'validUntil': DateTime.now()
            .toUtc()
            .add(const Duration(days: 30))
            .toIso8601String()
            .substring(0, 10),
      };
    }
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.ml.colors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          initialValue: _leadId,
          dropdownColor: colors.surface,
          decoration: const InputDecoration(labelText: 'Khách hàng / Lead *'),
          items: [
            for (final lead in widget.leads)
              DropdownMenuItem(
                value: WorkspaceData.firstValue(lead, ['id', 'leadId']),
                child: Text(
                  WorkspaceData.firstValue(lead, ['fullName', 'name']),
                ),
              ),
          ],
          onChanged: widget.isEditingDraft
              ? null
              : (value) => setState(() => _leadId = value),
        ),
        const SizedBox(height: MlSpacing.sm),
        MlTextField(controller: _address, label: 'Địa chỉ công trình *'),
        const SizedBox(height: MlSpacing.sm),
        MlSegmentedControl<String>(
          options: const [
            MlSegmentOption(value: 'NEW', label: 'Nhà xây mới'),
            MlSegmentOption(value: 'RENOVATION', label: 'Cải tạo'),
          ],
          selected: _houseType,
          onChanged: (value) => setState(() => _houseType = value),
        ),
        if (widget.priceItems.isEmpty) ...[
          const SizedBox(height: MlSpacing.sm),
          const MlBanner(
            message: 'Bản vẽ sơ bộ phục vụ tư vấn cấu hình & kích thước tham khảo, không dùng để thi công.',
            kind: MlStatusKind.info,
          ),
        ],
        const SizedBox(height: MlSpacing.md),
        for (var index = 0; index < _lifts.length; index++) ...[
          _liftForm(index),
          const SizedBox(height: MlSpacing.sm),
        ],
        Align(
          alignment: Alignment.centerLeft,
          child: MlButton(
            label: 'Thêm thang',
            icon: Icons.add_rounded,
            variant: MlButtonVariant.ghost,
            size: MlButtonSize.compact,
            onPressed: _lifts.length >= 20 ? null : _addLift,
          ),
        ),
        if (widget.priceItems.isNotEmpty) ...[
          const SizedBox(height: MlSpacing.sm),
          MlTextField(
            controller: _discount,
            label: 'Chiết khấu (VND)',
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: MlSpacing.sm),
          MlTextField(controller: _discountReason, label: 'Lý do chiết khấu'),
        ],
        if (_validationError != null) ...[
          const SizedBox(height: MlSpacing.md),
          MlBanner(message: _validationError!, kind: MlStatusKind.error),
        ],
        const SizedBox(height: MlSpacing.lg),
        Row(
          children: [
            Expanded(
              child: MlButton(
                label: 'Hủy',
                variant: MlButtonVariant.secondary,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: MlButton(
                label: widget.priceItems.isEmpty
                    ? 'Lưu phương án'
                    : 'Tạo & trình duyệt',
                icon: Icons.check_rounded,
                onPressed: _submit,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _liftForm(int index) {
    final theme = context.ml;
    final colors = theme.colors;
    final lift = _lifts[index];
    return MlCard(
      backgroundColor: colors.surfaceSecondary,
      elevated: false,
      padding: const EdgeInsets.all(MlSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Thang ${index + 1}',
                  style: theme.typography.subheadEmphasized.copyWith(
                    color: colors.label,
                  ),
                ),
              ),
              if (_lifts.length > 1)
                IconButton(
                  tooltip: 'Xóa thang',
                  onPressed: () => setState(() {
                    _lifts.removeAt(index).dispose();
                  }),
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: colors.error,
                    size: 20,
                  ),
                ),
            ],
          ),
          const SizedBox(height: MlSpacing.xs),
          Row(
            children: [
              Expanded(
                child: MlTextField(controller: lift.code, label: 'Mã thang'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: lift.type,
                  dropdownColor: colors.surface,
                  decoration: const InputDecoration(labelText: 'Loại'),
                  items: const [
                    DropdownMenuItem(value: 'GLASS', child: Text('Kính')),
                    DropdownMenuItem(value: 'MASONRY', child: Text('Hố gạch')),
                  ],
                  onChanged: (value) => setState(() {
                    lift.type = value ?? 'GLASS';
                    _syncSelectedItems(lift);
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: MlSpacing.sm),
          MlTextField(controller: lift.name, label: 'Tên / vị trí thang'),
          const SizedBox(height: MlSpacing.sm),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final field in lift.numericFields)
                SizedBox(
                  width: 140,
                  child: MlTextField(
                    controller: field.controller,
                    label: field.label,
                    keyboardType: TextInputType.number,
                    onChanged: (_) {
                      if (identical(field, lift.numericFields.first)) {
                        setState(() => _syncSelectedItems(lift));
                      }
                    },
                  ),
                ),
            ],
          ),
          if (widget.priceItems.isNotEmpty) ...[
            const SizedBox(height: MlSpacing.md),
            Text(
              'Hạng mục giá áp dụng',
              style: theme.typography.caption1Emphasized.copyWith(
                color: colors.secondaryLabel,
              ),
            ),
            const SizedBox(height: 4),
            for (final item in widget.priceItems)
              if (_priceItemApplies(item, lift))
                MlChecklistTile(
                  title: '${item['label']} · ${item['unitPrice']} đ',
                  subtitle: item['required'] == true ? 'Bắt buộc' : null,
                  checked: lift.selectedPriceItemIds.contains(
                    item['id'].toString(),
                  ),
                  enabled: item['required'] != true,
                  onChanged: (value) => setState(() {
                    if (value) {
                      lift.selectedPriceItemIds.add(item['id'].toString());
                    } else {
                      lift.selectedPriceItemIds.remove(item['id'].toString());
                    }
                  }),
                ),
          ],
        ],
      ),
    );
  }

  bool _priceItemApplies(Map<String, Object?> item, _LiftDraft lift) {
    final elevatorType = item['elevatorType'];
    if (elevatorType != null && elevatorType != lift.type) return false;
    final capacity = int.tryParse(lift.numericFields.first.controller.text);
    final minimum = item['capacityFromKg'] as int?;
    final maximum = item['capacityToKg'] as int?;
    if (capacity == null) return true;
    if (minimum != null && capacity < minimum) return false;
    return maximum == null || capacity <= maximum;
  }
}

class _LiftDraft {
  _LiftDraft();

  factory _LiftDraft.fromJson(Map<String, Object?> json) {
    final draft = _LiftDraft();
    draft.code.text = WorkspaceData.firstValue(json, const ['code']);
    draft.name.text = WorkspaceData.firstValue(json, const ['name']);
    final type = WorkspaceData.firstValue(json, const ['elevatorType']);
    if (type == 'GLASS' || type == 'MASONRY') draft.type = type;
    const keys = [
      'capacityKg',
      'speedMetersPerSecond',
      'floorCount',
      'stops',
      'pitWidthMm',
      'pitDepthMm',
      'shaftWidthMm',
      'shaftDepthMm',
      'ohHeightMm',
    ];
    for (var i = 0; i < keys.length; i++) {
      final raw = json[keys[i]];
      draft.numericFields[i].controller.text = raw == null ? '' : '$raw';
    }
    final items = json['selectedPriceItemIds'];
    if (items is List) {
      draft.selectedPriceItemIds.addAll(items.whereType<String>());
    }
    return draft;
  }

  final code = TextEditingController();
  final name = TextEditingController();
  String type = 'GLASS';
  final selectedPriceItemIds = <String>{};
  final numericFields = <_NumericField>[
    _NumericField('Tải trọng kg', '1000'),
    _NumericField('Tốc độ m/s', '1'),
    _NumericField('Số tầng', '3'),
    _NumericField('Điểm dừng', '3'),
    _NumericField('Rộng PIT mm', '1600'),
    _NumericField('Sâu PIT mm', '1600'),
    _NumericField('Rộng giếng mm', '1800'),
    _NumericField('Sâu giếng mm', '1800'),
    _NumericField('OH mm', '4200'),
  ];

  List<Object?>? values() {
    final parsed = <Object?>[];
    for (var i = 0; i < numericFields.length; i++) {
      final field = numericFields[i];
      final raw = field.controller.text.trim();
      final isDimension = i >= 4;
      if (raw.isEmpty) {
        if (!isDimension) return null;
        parsed.add(null);
        continue;
      }
      final num? value = field.label == 'Tốc độ m/s'
          ? double.tryParse(raw)
          : int.tryParse(raw);
      if (value == null || value <= 0) return null;
      parsed.add(value);
    }
    return parsed;
  }

  void dispose() {
    code.dispose();
    name.dispose();
    for (final field in numericFields) {
      field.controller.dispose();
    }
  }
}

String _formatMissingDimensions(Object? raw) {
  if (raw is! List) return '';
  final parts = <String>[];
  for (final item in raw.whereType<Map<Object?, Object?>>()) {
    final map = WorkspaceData.asMap(item);
    final code = WorkspaceData.firstValue(map, const ['liftCode', 'liftName']);
    final labels = map['missingLabels'] is List
        ? (map['missingLabels'] as List).whereType<String>().toList()
        : (map['missingFields'] is List
              ? (map['missingFields'] as List).whereType<String>().toList()
              : const <String>[]);
    if (labels.isNotEmpty) {
      parts.add('${code.isEmpty ? 'Thang' : code}: ${labels.join(', ')}');
    }
  }
  return parts.join('; ');
}

class _NumericField {
  _NumericField(this.label, String initial)
    : controller = TextEditingController(text: initial);

  final String label;
  final TextEditingController controller;
}

class _PriceBookSheet extends StatefulWidget {
  const _PriceBookSheet();

  @override
  State<_PriceBookSheet> createState() => _PriceBookSheetState();
}

class _PriceBookSheetState extends State<_PriceBookSheet> {
  final _name = TextEditingController();
  final _vat = TextEditingController(text: '10');
  final _rows = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _vat.dispose();
    _rows.dispose();
    super.dispose();
  }

  void _save() {
    final vat = int.tryParse(_vat.text) ?? -1;
    final items = <Map<String, Object?>>[];
    for (final line
        in _rows.text.split('\n').where((row) => row.trim().isNotEmpty)) {
      final parts = line.split('|').map((part) => part.trim()).toList();
      if (parts.length < 3 || int.tryParse(parts[2]) == null) {
        setState(() => _error = 'Mỗi dòng cần tối thiểu: mã|hạng mục|đơn giá.');
        return;
      }
      final optionalInt = <int?>[];
      for (final index in [5, 6, 7, 8]) {
        final raw = parts.length > index ? parts[index] : '';
        optionalInt.add(raw.isEmpty ? null : int.tryParse(raw));
        if (raw.isNotEmpty && int.tryParse(raw) == null) {
          setState(
            () => _error = 'Giá trị số tải trọng / điểm dừng chưa hợp lệ.',
          );
          return;
        }
      }
      final elevatorType = parts.length > 4 && parts[4].isNotEmpty
          ? parts[4]
          : null;
      if (elevatorType != null &&
          elevatorType != 'GLASS' &&
          elevatorType != 'MASONRY') {
        setState(() => _error = 'Loại thang chỉ chấp nhận GLASS hoặc MASONRY.');
        return;
      }
      final required = parts.length <= 9 || parts[9].isEmpty
          ? true
          : parts[9].toLowerCase() == 'true';
      if (parts.length > 9 &&
          parts[9].isNotEmpty &&
          parts[9].toLowerCase() != 'true' &&
          parts[9].toLowerCase() != 'false') {
        setState(() => _error = 'Cột bắt buộc phải là true hoặc false.');
        return;
      }
      final item = <String, Object?>{
        'code': parts[0],
        'label': parts[1],
        'unitPrice': int.parse(parts[2]),
        'unit': parts.length > 3 ? parts[3] : 'bộ',
        'stopUnitPrice': optionalInt[3] ?? 0,
        'required': required,
      };
      if (elevatorType != null) item['elevatorType'] = elevatorType;
      for (final (index, key) in [
        (0, 'capacityFromKg'),
        (1, 'capacityToKg'),
        (2, 'baseStops'),
      ]) {
        final value = optionalInt[index];
        if (value != null) item[key] = value;
      }
      items.add(item);
    }
    if (_name.text.trim().isEmpty || vat < 0 || vat > 100 || items.isEmpty) {
      setState(
        () => _error = 'Nhập đủ tên bảng giá, VAT (0–100) và ít nhất 1 dòng.',
      );
      return;
    }
    Navigator.of(context).pop({
      'name': _name.text.trim(),
      'vatRateBasisPoints': vat * 100,
      'validFrom': DateTime.now().toUtc().toIso8601String().substring(0, 10),
      'items': items,
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      MlTextField(controller: _name, label: 'Tên bảng giá *'),
      const SizedBox(height: MlSpacing.sm),
      MlTextField(
        controller: _vat,
        label: 'Thuế VAT (%) *',
        keyboardType: TextInputType.number,
      ),
      const SizedBox(height: MlSpacing.sm),
      MlTextField(
        controller: _rows,
        label: 'Danh sách hạng mục (mỗi dòng 1 mục) *',
        hint:
            'THANG-KINH|Thang kính|420000000|bộ|GLASS|450|1000|3|2000000|true',
        minLines: 4,
        maxLines: 8,
      ),
      if (_error != null) ...[
        const SizedBox(height: MlSpacing.sm),
        MlBanner(message: _error!, kind: MlStatusKind.error),
      ],
      const SizedBox(height: MlSpacing.lg),
      Row(
        children: [
          Expanded(
            child: MlButton(
              label: 'Hủy',
              variant: MlButtonVariant.secondary,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: MlButton(
              label: 'Lưu bản nháp',
              icon: Icons.check_rounded,
              onPressed: _save,
            ),
          ),
        ],
      ),
    ],
  );
}

class _ProfileSheet extends StatefulWidget {
  const _ProfileSheet({required this.initial});

  final Map<String, Object?> initial;

  @override
  State<_ProfileSheet> createState() => _ProfileSheetState();
}

class _ProfileSheetState extends State<_ProfileSheet> {
  late final Map<String, TextEditingController> _fields = {
    for (final entry in _profileLabels.entries)
      entry.key: TextEditingController(
        text: '${widget.initial[entry.key] ?? ''}',
      ),
  };

  @override
  void dispose() {
    for (final field in _fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final entry in _fields.entries) ...[
        MlTextField(
          controller: entry.value,
          label: _profileLabels[entry.key] ?? entry.key,
        ),
        const SizedBox(height: MlSpacing.sm),
      ],
      const SizedBox(height: MlSpacing.md),
      Row(
        children: [
          Expanded(
            child: MlButton(
              label: 'Hủy',
              variant: MlButtonVariant.secondary,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: MlButton(
              label: 'Lưu hồ sơ',
              icon: Icons.check_rounded,
              onPressed: () => Navigator.of(context).pop({
                for (final entry in _fields.entries)
                  entry.key: entry.value.text.trim(),
              }),
            ),
          ),
        ],
      ),
    ],
  );
}

class _ContractRequestSheet extends StatefulWidget {
  const _ContractRequestSheet({required this.quote, required this.lead});

  final Map<String, Object?> quote;
  final Map<String, Object?> lead;

  @override
  State<_ContractRequestSheet> createState() => _ContractRequestSheetState();
}

class _ContractRequestSheetState extends State<_ContractRequestSheet> {
  late final _name = TextEditingController(
    text: WorkspaceData.firstValue(widget.quote, ['customerName']),
  );
  late final _age = TextEditingController(
    text: WorkspaceData.firstValue(widget.lead, ['age']),
  );
  final _nationalId = TextEditingController();
  late final _address = TextEditingController(
    text: WorkspaceData.firstValue(widget.quote, ['customerAddress']),
  );
  final _service = TextEditingController(text: 'Thang máy');
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _age.dispose();
    _nationalId.dispose();
    _address.dispose();
    _service.dispose();
    super.dispose();
  }

  void _submit() {
    final age = int.tryParse(_age.text.trim());
    if (_name.text.trim().isEmpty ||
        age == null ||
        age < 1 ||
        age > 120 ||
        !RegExp(r'^(\d{9}|\d{12})$').hasMatch(_nationalId.text.trim()) ||
        _address.text.trim().isEmpty ||
        _service.text.trim().isEmpty) {
      setState(
        () => _error = 'Kiểm tra đủ họ tên, tuổi (1–120), CCCD (9 hoặc 12 số), địa chỉ và dịch vụ.',
      );
      return;
    }
    Navigator.of(context).pop({
      'fullName': _name.text.trim(),
      'age': age,
      'nationalId': _nationalId.text.trim(),
      'address': _address.text.trim(),
      'serviceName': _service.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      MlTextField(controller: _name, label: 'Họ tên *'),
      const SizedBox(height: MlSpacing.sm),
      MlTextField(
        controller: _age,
        label: 'Tuổi *',
        keyboardType: TextInputType.number,
      ),
      const SizedBox(height: MlSpacing.sm),
      MlTextField(
        controller: _nationalId,
        label: 'CCCD (9 hoặc 12 số) *',
        keyboardType: TextInputType.number,
      ),
      const SizedBox(height: MlSpacing.sm),
      MlTextField(controller: _address, label: 'Địa chỉ *'),
      const SizedBox(height: MlSpacing.sm),
      MlTextField(controller: _service, label: 'Dịch vụ *'),
      if (_error != null) ...[
        const SizedBox(height: MlSpacing.sm),
        MlBanner(message: _error!, kind: MlStatusKind.error),
      ],
      const SizedBox(height: MlSpacing.lg),
      Row(
        children: [
          Expanded(
            child: MlButton(
              label: 'Hủy',
              variant: MlButtonVariant.secondary,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: MlButton(
              label: 'Tạo yêu cầu',
              icon: Icons.check_rounded,
              onPressed: _submit,
            ),
          ),
        ],
      ),
    ],
  );
}

const _profileLabels = {
  'companyName': 'Tên pháp nhân',
  'companyAddress': 'Địa chỉ',
  'taxCode': 'Mã số thuế',
  'representative': 'Người đại diện',
  'bankName': 'Ngân hàng',
  'bankAccountName': 'Tên tài khoản',
  'bankAccountNumber': 'Số tài khoản',
};
