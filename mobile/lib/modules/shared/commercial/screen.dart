import 'dart:async';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:metalift_mobile/modules/shared/commercial/controller.dart';
import 'package:metalift_mobile/modules/shared/meta_lift_components.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';

/// Màn hình thương mại cho Sale và Admin, dùng dữ liệu live từ backend.
class CommercialWorkspaceScreen extends StatefulWidget {
  /// Tạo màn hình theo role đã được xác thực ở router.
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

/// Tải báo giá, bảng giá, hồ sơ công ty và chứng từ thanh toán theo role.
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

  bool get _isAdmin => widget.role == 'ADMIN';
  bool get _canIssuePayments =>
      _isAdmin || _responsibilities.contains('ACCOUNTING');

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  /// Nạp dữ liệu phù hợp với role; lỗi từng mục không làm mất các mục khác.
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
          // Không chặn tải báo giá/hợp đồng nếu tài khoản không có chức trách.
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

  /// Gửi một thao tác rồi tải lại dữ liệu để UI phản ánh trạng thái server.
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
        _showMessage(successMessage);
      }
      await _load();
    } catch (error) {
      if (mounted) _showMessage(error.toString());
    }
  }

  /// Muestra feedback breve sin ocultar el estado persistente del backend.
  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Abre el formulario de propuesta con los leads y los ítems vigentes.
  Future<void> _createProposal() async {
    final leads = _leads;
    final book = _activePriceBook;
    if (leads.isEmpty) {
      _showMessage('Cần có Lead được giao để lập phương án.');
      return;
    }
    final rawPriceItems = book['items'];
    final priceItems = rawPriceItems is List
        ? rawPriceItems
              .whereType<Map<Object?, Object?>>()
              .map(WorkspaceData.asMap)
              .toList(growable: false)
        : const <Map<String, Object?>>[];
    final result = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (context) =>
          _ProposalDialog(leads: leads, priceItems: priceItems),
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
          _showMessage(
            missingSummary.isEmpty
                ? 'Đã lưu nháp phương án; cần bổ sung đủ kích thước để dựng bản vẽ.'
                : 'Đã lưu nháp phương án. Thiếu kích thước: $missingSummary',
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
        if (mounted) _showMessage('Đã tạo phương án và trình duyệt báo giá.');
      } else if (mounted) {
        _showMessage('Đã lưu phương án và đưa bản vẽ sơ bộ vào hàng đợi.');
      }
      await _load();
    } catch (error) {
      if (mounted) _showMessage(error.toString());
    }
  }

  /// Mở phương án nháp để Sale bổ sung kích thước còn thiếu và dựng bản vẽ.
  Future<void> _editDraftProposal(Map<String, Object?> proposal) async {
    final proposalId = WorkspaceData.firstValue(proposal, ['id']);
    final payload = WorkspaceData.asMap(proposal['payload']);
    final result = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (context) => _ProposalDialog(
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
        _showMessage(
          updated['isDraftOnly'] == true
              ? 'Đã cập nhật nháp. Vẫn còn thiếu: $missingSummary'
              : 'Đã bổ sung đủ kích thước và đưa bản vẽ sơ bộ vào hàng đợi.',
        );
      }
      await _load();
    } catch (error) {
      if (mounted) _showMessage(error.toString());
    }
  }

  /// Tạo một phiên bản bảng giá nháp do Admin nhập.
  Future<void> _createPriceBook() async {
    final payload = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (context) => const _PriceBookDialog(),
    );
    if (payload == null) return;
    await _runAction(
      'commercial.admin.price_book.create',
      data: payload,
      successMessage: 'Đã lưu phiên bản bảng giá nháp.',
    );
  }

  /// Sửa thông tin pháp nhân và tài khoản nhận tiền dùng trong tài liệu mới.
  Future<void> _editProfile() async {
    final payload = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (context) => _ProfileDialog(initial: _profile),
    );
    if (payload == null) return;
    await _runAction(
      'commercial.admin.profile.update',
      data: payload,
      successMessage: 'Đã cập nhật hồ sơ công ty.',
    );
  }

  /// Tải danh sách tài liệu của báo giá và hiển thị nút lưu Word/PDF.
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
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Tài liệu báo giá'),
          content: documents.isEmpty
              ? const Text('Tài liệu sẽ xuất hiện sau khi Admin duyệt báo giá.')
              : SizedBox(
                  width: 460,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final document in documents)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            'Phiên bản ${document['version'] ?? '—'}',
                          ),
                          subtitle: Text(
                            WorkspaceData.humanizeValue(document['status']),
                          ),
                          trailing: document['status'] == 'READY'
                              ? Wrap(
                                  spacing: 4,
                                  children: [
                                    IconButton(
                                      tooltip: 'Lưu PDF',
                                      onPressed: () => _saveDocument(
                                        WorkspaceData.firstValue(document, [
                                          'id',
                                        ]),
                                        'pdf',
                                      ),
                                      icon: const Icon(
                                        Icons.picture_as_pdf_outlined,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Lưu Word',
                                      onPressed: () => _saveDocument(
                                        WorkspaceData.firstValue(document, [
                                          'id',
                                        ]),
                                        'docx',
                                      ),
                                      icon: const Icon(
                                        Icons.description_outlined,
                                      ),
                                    ),
                                    if (!_isAdmin)
                                      IconButton(
                                        tooltip: 'Ghi nhận đã gửi khách',
                                        onPressed: () => _recordDelivery(
                                          WorkspaceData.firstValue(document, [
                                            'id',
                                          ]),
                                        ),
                                        icon: const Icon(Icons.send_outlined),
                                      ),
                                  ],
                                )
                              : null,
                        ),
                    ],
                  ),
                ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Đóng'),
            ),
          ],
        ),
      );
    } catch (error) {
      if (mounted) _showMessage(error.toString());
    }
  }

  /// Tải danh sách bản vẽ và mở tệp khi worker đã sinh xong.
  Future<void> _openProposalDrawings(String proposalId) async {
    try {
      final documents = widget.controller.rows(
        await widget.controller.read(
          'commercial.proposal.drawings',
          pathParameters: {'proposalId': proposalId},
        ),
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Bản vẽ sơ bộ'),
          content: documents.isEmpty
              ? const Text('Chưa có phiên bản bản vẽ.')
              : SizedBox(
                  width: 460,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final document in documents)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            'Phiên bản ${document['version'] ?? '—'}',
                          ),
                          subtitle: Text(
                            WorkspaceData.humanizeValue(document['status']),
                          ),
                          trailing: document['status'] == 'READY'
                              ? Wrap(
                                  spacing: 4,
                                  children: [
                                    IconButton(
                                      tooltip: 'Lưu PDF',
                                      onPressed: () => _saveDocument(
                                        WorkspaceData.firstValue(document, [
                                          'id',
                                        ]),
                                        'pdf',
                                      ),
                                      icon: const Icon(
                                        Icons.picture_as_pdf_outlined,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Lưu Word',
                                      onPressed: () => _saveDocument(
                                        WorkspaceData.firstValue(document, [
                                          'id',
                                        ]),
                                        'docx',
                                      ),
                                      icon: const Icon(
                                        Icons.description_outlined,
                                      ),
                                    ),
                                  ],
                                )
                              : null,
                        ),
                    ],
                  ),
                ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Đóng'),
            ),
          ],
        ),
      );
    } catch (error) {
      if (mounted) _showMessage(error.toString());
    }
  }

  /// Lưu tệp đã tải qua hộp chọn vị trí do hệ điều hành cung cấp.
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
      if (mounted) _showMessage('Đã lưu tài liệu.');
    } catch (error) {
      if (mounted) _showMessage(error.toString());
    }
  }

  /// Ghi nhận Sale đã chia sẻ tài liệu sau khi gửi khách thực tế.
  Future<void> _recordDelivery(String documentId) async {
    final submitted = await showDialog<String>(
      context: context,
      builder: (context) => const _DeliveryReferenceDialog(),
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

  /// Tạo yêu cầu hợp đồng gắn với đúng báo giá khách hàng đã chấp thuận.
  Future<void> _createContractRequest(Map<String, Object?> quote) async {
    final leadId = WorkspaceData.firstValue(quote, ['leadId']);
    final lead = _leads.cast<Map<String, Object?>>().where((item) {
      return WorkspaceData.firstValue(item, ['id', 'leadId']) == leadId;
    }).firstOrNull;
    final customer = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (context) =>
          _ContractRequestDialog(quote: quote, lead: lead ?? const {}),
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
        _showMessage('Đã tạo yêu cầu hợp đồng từ báo giá được chấp thuận.');
      }
      widget.onOpenContracts?.call();
    } catch (error) {
      if (mounted) _showMessage(error.toString());
    }
  }

  /// Dựng thao tác theo role và các bản ghi backend trả về.
  @override
  Widget build(BuildContext context) {
    final title = _isAdmin ? 'Hồ sơ thương mại' : 'Báo giá và hồ sơ';
    return MetaLiftPage(
      title: title,
      subtitle: _isAdmin
          ? 'Duyệt báo giá, quản lý bảng giá và thông tin pháp nhân.'
          : 'Lập phương án nhiều thang, tạo báo giá và theo dõi hồ sơ.',
      trailing: IconButton(
        tooltip: 'Tải lại',
        onPressed: _loading ? null : _load,
        icon: const Icon(Icons.refresh_rounded),
      ),
      children: [
        if (_error != null) ...[
          MetaLiftCard(
            child: Text(_error!, style: const TextStyle(color: Colors.red)),
          ),
          const SizedBox(height: 12),
        ],
        if (_isAdmin) ..._adminSections() else ..._saleSections(),
        const SizedBox(height: 12),
        Text(
          'Hợp đồng đã ký',
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        if (_contracts.isEmpty)
          const MetaLiftCard(
            child: Text('Chưa có hợp đồng đã ký trong phạm vi tài khoản.'),
          )
        else
          for (final contract in _contracts) ...[
            _contractCard(contract),
            const SizedBox(height: 8),
          ],
        const SizedBox(height: 16),
        Text(
          'Báo giá',
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        if (_loading)
          const Center(child: CircularProgressIndicator())
        else if (_quotations.isEmpty)
          const MetaLiftCard(
            child: Text('Chưa có báo giá trong phạm vi tài khoản.'),
          )
        else
          for (final quotation in _quotations) ...[
            _quotationCard(quotation),
            const SizedBox(height: 10),
          ],
        if (_paymentRequests.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            'Đề nghị thanh toán',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          for (final payment in _paymentRequests) ...[
            _paymentRequestCard(payment),
            const SizedBox(height: 10),
          ],
        ],
      ],
    );
  }

  /// Admin: bảng giá và hồ sơ công ty đều là dữ liệu quản trị thật.
  List<Widget> _adminSections() => [
    MetaLiftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Bảng giá',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              FilledButton.tonalIcon(
                onPressed: _createPriceBook,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Thêm phiên bản'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_priceBooks.isEmpty)
            const Text('Chưa có bảng giá. Hãy nhập giá được khách xác nhận.'),
          for (final book in _priceBooks)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                '${book['name'] ?? 'Bảng giá'} · v${book['version'] ?? '—'}',
              ),
              subtitle: Text(
                '${WorkspaceData.humanizeValue(book['status'])} · VAT ${((book['vatRateBasisPoints'] as num?) ?? 0) / 100}%',
              ),
              trailing: book['status'] == 'DRAFT'
                  ? IconButton(
                      tooltip: 'Kích hoạt',
                      onPressed: () => _runAction(
                        'commercial.admin.price_book.publish',
                        pathParameters: {
                          'priceBookId': WorkspaceData.firstValue(book, ['id']),
                        },
                        successMessage: 'Đã kích hoạt bảng giá.',
                      ),
                      icon: const Icon(Icons.check_circle_outline_rounded),
                    )
                  : null,
            ),
        ],
      ),
    ),
    const SizedBox(height: 12),
    MetaLiftCard(
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Thông tin pháp nhân và tài khoản nhận tiền'),
        subtitle: Text(
          WorkspaceData.firstValue(_profile, ['companyName']).isEmpty
              ? 'Chưa cấu hình'
              : WorkspaceData.firstValue(_profile, ['companyName']),
        ),
        trailing: const Icon(Icons.edit_outlined),
        onTap: _editProfile,
      ),
    ),
    const SizedBox(height: 12),
  ];

  /// Sale: tạo phương án sơ bộ và theo dõi các phiên bản bản vẽ.
  List<Widget> _saleSections() => [
    MetaLiftCard(
      child: Row(
        children: [
          const Icon(Icons.apartment_rounded),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _activePriceBook.isEmpty
                  ? 'Chưa có bảng giá đang hiệu lực.'
                  : 'Bảng giá ${_activePriceBook['name']} · v${_activePriceBook['version']}',
            ),
          ),
          FilledButton.icon(
            onPressed: _loading || _leads.isEmpty ? null : _createProposal,
            icon: const Icon(Icons.post_add_rounded),
            label: Text(
              _activePriceBook.isEmpty ? 'Tạo phương án' : 'Tạo báo giá',
            ),
          ),
        ],
      ),
    ),
    if (_activePriceBook.isEmpty) ...[
      const SizedBox(height: 8),
      const MetaLiftCard(
        child: Text(
          'Chưa có bảng giá đang hiệu lực. Bạn vẫn có thể lưu phương án và '
          'tạo bản vẽ sơ bộ; báo giá sẽ khả dụng sau khi Admin kích hoạt bảng giá.',
        ),
      ),
    ],
    const SizedBox(height: 14),
    Text(
      'Phương án và bản vẽ',
      style: Theme.of(context).textTheme.titleLarge
          ?.copyWith(fontWeight: FontWeight.w700),
    ),
    const SizedBox(height: 8),
    if (_loading)
      const Center(child: CircularProgressIndicator())
    else if (_proposals.isEmpty)
      const MetaLiftCard(child: Text('Chưa có phương án nào được lập.'))
    else
      for (final proposal in _proposals) ...[
        _proposalCard(proposal),
        const SizedBox(height: 8),
      ],
    const SizedBox(height: 10),
  ];

  /// Hiển thị báo giá và hành động duyệt/chia sẻ phù hợp trạng thái.
  Widget _quotationCard(Map<String, Object?> quote) {
    final id = WorkspaceData.firstValue(quote, ['id']);
    final status = WorkspaceData.firstValue(quote, ['status']);
    final total = (quote['totalAmount'] as num?)?.toInt() ?? 0;
    return MetaLiftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  '${quote['customerName'] ?? 'Khách hàng'} · v${quote['version'] ?? '—'}',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              Chip(label: Text(WorkspaceData.humanizeValue(status))),
            ],
          ),
          Text('Tổng sau VAT: ${_money.format(total)} đ'),
          if (quote['validUntil'] != null)
            Text('Hiệu lực đến ${quote['validUntil']}'),
          if (quote['decisionReason'] is String &&
              (quote['decisionReason'] as String).isNotEmpty)
            Text('Phản hồi: ${quote['decisionReason']}'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              OutlinedButton.icon(
                onPressed: () => _openDocuments(quote),
                icon: const Icon(Icons.folder_open_outlined),
                label: const Text('Tài liệu'),
              ),
              if (_isAdmin && status == 'PENDING_APPROVAL') ...[
                FilledButton.icon(
                  onPressed: () => _runAction(
                    'commercial.quotation.decision',
                    pathParameters: {'quotationId': id},
                    data: const {'decision': 'APPROVE'},
                    successMessage: 'Đã duyệt báo giá.',
                  ),
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Duyệt'),
                ),
                OutlinedButton(
                  onPressed: () => _requestQuoteChanges(id),
                  child: const Text('Yêu cầu sửa'),
                ),
              ],
              if (!_isAdmin && (status == 'APPROVED' || status == 'SENT'))
                FilledButton.tonal(
                  onPressed: () => _runAction(
                    'commercial.quotation.accept',
                    pathParameters: {'quotationId': id},
                    successMessage: 'Đã ghi nhận khách chấp thuận báo giá.',
                  ),
                  child: const Text('Khách đồng ý'),
                ),
              if (!_isAdmin && status == 'ACCEPTED')
                FilledButton.icon(
                  onPressed: () => _createContractRequest(quote),
                  icon: const Icon(Icons.assignment_turned_in_outlined),
                  label: const Text('Tạo yêu cầu hợp đồng'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// Yêu cầu Sale sửa báo giá với lý do bắt buộc.
  Future<void> _requestQuoteChanges(String quotationId) async {
    final reason = await _textDialog(
      title: 'Yêu cầu chỉnh sửa',
      label: 'Lý do cần sửa',
    );
    if (reason == null || reason.isEmpty) return;
    await _runAction(
      'commercial.quotation.decision',
      pathParameters: {'quotationId': quotationId},
      data: {'decision': 'REQUEST_CHANGES', 'reason': reason},
      successMessage: 'Đã gửi yêu cầu chỉnh sửa cho Sale.',
    );
  }

  /// Hiển thị từng mốc lũy kế và cho Kế toán phát hành bản nháp.
  Widget _paymentRequestCard(Map<String, Object?> payment) {
    final status = WorkspaceData.firstValue(payment, ['status']);
    final amount = (payment['amount'] as num?)?.toInt() ?? 0;
    final id = WorkspaceData.firstValue(payment, ['id']);
    return MetaLiftCard(
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(
          '${WorkspaceData.humanizeValue(payment['installment'])} · ${_money.format(amount)} đ',
        ),
        subtitle: Text('Trạng thái: ${WorkspaceData.humanizeValue(status)}'),
        trailing: _canIssuePayments && status == 'DRAFT'
            ? FilledButton.tonal(
                onPressed: () => _runAction(
                  'commercial.payment_request.issue',
                  pathParameters: {'paymentRequestId': id},
                  successMessage: 'Đã phát hành đề nghị thanh toán.',
                ),
                child: const Text('Phát hành'),
              )
            : null,
      ),
    );
  }

  /// Hiển thị phiên bản phương án cùng trạng thái sinh bản vẽ sơ bộ.
  Widget _proposalCard(Map<String, Object?> proposal) {
    final proposalId = WorkspaceData.firstValue(proposal, ['id']);
    final drawingStatus = WorkspaceData.firstValue(proposal, ['drawingStatus']);
    final isDraftOnly = proposal['isDraftOnly'] == true;
    final missingSummary = _formatMissingDimensions(
      proposal['missingDimensions'],
    );
    return MetaLiftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.architecture_outlined),
            title: Text(WorkspaceData.firstValue(proposal, ['customerName'])),
            subtitle: Text(
              isDraftOnly
                  ? 'Phương án v${proposal['version'] ?? '—'} · Nháp (thiếu kích thước)'
                  : 'Phương án v${proposal['version'] ?? '—'} · '
                        'Bản vẽ ${drawingStatus.isEmpty ? 'chưa tạo' : WorkspaceData.humanizeValue(drawingStatus)}',
            ),
            trailing: IconButton(
              tooltip: 'Xem bản vẽ',
              onPressed: () => _openProposalDrawings(proposalId),
              icon: const Icon(Icons.open_in_new_rounded),
            ),
          ),
          if (isDraftOnly) ...[
            if (missingSummary.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Thiếu trường: $missingSummary',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontSize: 12,
                  ),
                ),
              ),
            OutlinedButton.icon(
              onPressed: () => _editDraftProposal(proposal),
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: const Text('Bổ sung kích thước'),
            ),
          ],
        ],
      ),
    );
  }

  /// Chọn một hợp đồng đã ký để xem yêu cầu thanh toán của hợp đồng đó.
  Widget _contractCard(Map<String, Object?> contract) {
    final contractId = WorkspaceData.firstValue(contract, ['id', 'contractId']);
    final total = (contract['totalAmount'] as num?)?.toInt();
    final selected = (_selectedContractId ?? widget.contractId) == contractId;
    return MetaLiftCard(
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(WorkspaceData.firstValue(contract, ['customerName'])),
        subtitle: Text(
          [
            WorkspaceData.firstValue(contract, ['serviceName']),
            if (total != null) '${_money.format(total)} đ',
          ].where((part) => part.isNotEmpty).join(' · '),
        ),
        trailing: selected
            ? const Icon(Icons.check_circle_rounded)
            : const Icon(Icons.payments_outlined),
        onTap: () {
          setState(() => _selectedContractId = contractId);
          unawaited(_load());
        },
      ),
    );
  }

  /// Mở hộp nhập lý do ngắn và trả về null khi người dùng hủy.
  Future<String?> _textDialog({required String title, required String label}) {
    return showDialog<String>(
      context: context,
      builder: (context) => _ReasonTextDialog(title: title, label: label),
    );
  }
}

/// Hộp thoại nhập mã tham chiếu gửi tài liệu và tự hủy controller đúng vòng đời.
class _DeliveryReferenceDialog extends StatefulWidget {
  const _DeliveryReferenceDialog();

  @override
  State<_DeliveryReferenceDialog> createState() =>
      _DeliveryReferenceDialogState();
}

class _DeliveryReferenceDialogState extends State<_DeliveryReferenceDialog> {
  final _reference = TextEditingController();

  @override
  void dispose() {
    _reference.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Ghi nhận đã gửi khách'),
    content: TextField(
      controller: _reference,
      autofocus: true,
      decoration: const InputDecoration(
        labelText: 'Mã tin nhắn, email hoặc ghi chú gửi',
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Hủy'),
      ),
      FilledButton(
        onPressed: () => Navigator.of(context).pop(_reference.text.trim()),
        child: const Text('Lưu'),
      ),
    ],
  );
}

/// Hộp thoại nhập văn bản ngắn và chỉ hủy controller khi dialog unmount.
class _ReasonTextDialog extends StatefulWidget {
  const _ReasonTextDialog({required this.title, required this.label});

  final String title;
  final String label;

  @override
  State<_ReasonTextDialog> createState() => _ReasonTextDialogState();
}

class _ReasonTextDialogState extends State<_ReasonTextDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: TextField(
      controller: _controller,
      autofocus: true,
      maxLines: 3,
      decoration: InputDecoration(labelText: widget.label),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Hủy'),
      ),
      FilledButton(
        onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
        child: const Text('Lưu'),
      ),
    ],
  );
}

/// Form tạo phương án nhiều thang với cấu hình và dòng giá riêng từng thang.
class _ProposalDialog extends StatefulWidget {
  const _ProposalDialog({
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
  State<_ProposalDialog> createState() => _ProposalDialogState();
}

class _ProposalDialogState extends State<_ProposalDialog> {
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
    if (_lifts.isEmpty) {
      _lifts.add(_LiftDraft());
    }
    for (final lift in _lifts) {
      _selectRequiredItems(lift);
    }
  }

  /// Tự chọn các hạng mục bắt buộc trong bảng giá cho thang mới.
  void _selectRequiredItems(_LiftDraft lift) {
    for (final item in widget.priceItems) {
      if (item['required'] == true &&
          item['id'] != null &&
          _priceItemApplies(item, lift)) {
        lift.selectedPriceItemIds.add(item['id'].toString());
      }
    }
  }

  /// Đồng bộ lựa chọn dòng giá sau khi đổi loại hoặc tải trọng thang.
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

  /// Thêm một cấu hình thang độc lập cùng các hạng mục giá bắt buộc.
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

  /// Kiểm tra từng cấu hình thang trước khi gửi lên server.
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
              'Vui lòng kiểm tra thông số tải trọng, tốc độ, số tầng, điểm dừng và giá trị kích thước dương ở Thang ${index + 1}.',
        );
        return;
      }
      if (values.sublist(4).any((v) => v == null)) {
        hasMissingDimensions = true;
      }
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
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.priceItems.isEmpty
          ? 'Phương án / bản vẽ sơ bộ'
          : 'Phương án và báo giá',
    ),
    content: SizedBox(
      width: 560,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _leadId,
              decoration: const InputDecoration(labelText: 'Khách hàng / Lead'),
              items: [
                for (final lead in widget.leads)
                  DropdownMenuItem(
                    value: WorkspaceData.firstValue(lead, ['id', 'leadId']),
                    child: Text(
                      WorkspaceData.firstValue(lead, ['fullName', 'name']),
                    ),
                  ),
              ],
              onChanged: (value) => setState(() => _leadId = value),
            ),
            TextField(
              controller: _address,
              decoration: const InputDecoration(
                labelText: 'Địa chỉ công trình',
              ),
            ),
            DropdownButtonFormField<String>(
              initialValue: _houseType,
              decoration: const InputDecoration(labelText: 'Loại công trình'),
              items: const [
                DropdownMenuItem(value: 'NEW', child: Text('Nhà xây mới')),
                DropdownMenuItem(value: 'RENOVATION', child: Text('Cải tạo')),
              ],
              onChanged: (value) => setState(() => _houseType = value ?? 'NEW'),
            ),
            if (widget.priceItems.isEmpty) ...[
              const SizedBox(height: 8),
              const Text(
                'Bản vẽ được tạo để tham khảo cấu hình và kích thước, không '
                'dùng để thi công. Báo giá cần bảng giá đang hiệu lực.',
              ),
            ],
            const SizedBox(height: 12),
            for (var index = 0; index < _lifts.length; index++) ...[
              _liftForm(index),
              const SizedBox(height: 8),
            ],
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _lifts.length >= 20 ? null : _addLift,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Thêm thang'),
              ),
            ),
            if (widget.priceItems.isNotEmpty) ...[
              TextField(
                controller: _discount,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Chiết khấu (VND)',
                ),
              ),
              TextField(
                controller: _discountReason,
                decoration: const InputDecoration(
                  labelText: 'Lý do chiết khấu',
                ),
              ),
            ],
            if (_validationError != null) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _validationError!,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Hủy'),
      ),
      FilledButton(
        onPressed: _submit,
        child: Text(
          widget.priceItems.isEmpty ? 'Tạo phương án' : 'Tạo và trình duyệt',
        ),
      ),
    ],
  );

  /// Dựng cấu hình thang riêng cùng các hạng mục giá có thể chọn.
  Widget _liftForm(int index) {
    final lift = _lifts[index];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(child: Text('Thang ${index + 1}')),
                if (_lifts.length > 1)
                  IconButton(
                    tooltip: 'Xóa thang',
                    onPressed: () => setState(() {
                      _lifts.removeAt(index).dispose();
                    }),
                    icon: const Icon(Icons.delete_outline_rounded),
                  ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: lift.code,
                    decoration: const InputDecoration(labelText: 'Mã thang'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: lift.type,
                    decoration: const InputDecoration(labelText: 'Loại'),
                    items: const [
                      DropdownMenuItem(value: 'GLASS', child: Text('Kính')),
                      DropdownMenuItem(
                        value: 'MASONRY',
                        child: Text('Hố gạch'),
                      ),
                    ],
                    onChanged: (value) => setState(() {
                      lift.type = value ?? 'GLASS';
                      _syncSelectedItems(lift);
                    }),
                  ),
                ),
              ],
            ),
            TextField(
              controller: lift.name,
              decoration: const InputDecoration(
                labelText: 'Tên / vị trí thang',
              ),
            ),
            Wrap(
              spacing: 8,
              children: [
                for (final field in lift.numericFields)
                  SizedBox(
                    width: 145,
                    child: TextField(
                      controller: field.controller,
                      keyboardType: TextInputType.number,
                      onChanged: (_) {
                        if (identical(field, lift.numericFields.first)) {
                          setState(() => _syncSelectedItems(lift));
                        }
                      },
                      decoration: InputDecoration(labelText: field.label),
                    ),
                  ),
              ],
            ),
            if (widget.priceItems.isNotEmpty) ...[
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Hạng mục giá',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
              for (final item in widget.priceItems)
                if (_priceItemApplies(item, lift))
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: lift.selectedPriceItemIds.contains(
                      item['id'].toString(),
                    ),
                    title: Text('${item['label']} · ${item['unitPrice']} đ'),
                    subtitle: item['required'] == true
                        ? const Text('Bắt buộc')
                        : null,
                    onChanged: item['required'] == true
                        ? null
                        : (value) => setState(() {
                            if (value == true) {
                              lift.selectedPriceItemIds.add(
                                item['id'].toString(),
                              );
                            } else {
                              lift.selectedPriceItemIds.remove(
                                item['id'].toString(),
                              );
                            }
                          }),
                  ),
            ],
          ],
        ),
      ),
    );
  }

  /// Chỉ hiện dòng giá tương thích loại thang và tải trọng đang nhập.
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

/// Giữ dữ liệu nhập của một thang trong phương án.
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

  /// Đọc số đo và thông số kỹ thuật thang; 5 ô kích thước cuối cho phép trống để lưu nháp.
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

/// Nhãn và ô nhập số của một thông số thang.
class _NumericField {
  _NumericField(this.label, String initial)
    : controller = TextEditingController(text: initial);

  final String label;
  final TextEditingController controller;
}

/// Nhập một phiên bản bảng giá cùng các dòng giá.
class _PriceBookDialog extends StatefulWidget {
  const _PriceBookDialog();

  @override
  State<_PriceBookDialog> createState() => _PriceBookDialogState();
}

class _PriceBookDialogState extends State<_PriceBookDialog> {
  final _name = TextEditingController();
  final _vat = TextEditingController(text: '10');
  final _rows = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _vat.dispose();
    _rows.dispose();
    super.dispose();
  }

  /// Đọc từng dòng giá theo mã, mô tả, đơn giá, đơn vị và quy tắc áp dụng.
  void _save() {
    final vat = int.tryParse(_vat.text) ?? -1;
    final items = <Map<String, Object?>>[];
    for (final line
        in _rows.text.split('\n').where((row) => row.trim().isNotEmpty)) {
      final parts = line.split('|').map((part) => part.trim()).toList();
      if (parts.length < 3 || int.tryParse(parts[2]) == null) return;
      final optionalInt = <int?>[];
      for (final index in [5, 6, 7, 8]) {
        final raw = parts.length > index ? parts[index] : '';
        optionalInt.add(raw.isEmpty ? null : int.tryParse(raw));
        if (raw.isNotEmpty && int.tryParse(raw) == null) return;
      }
      final elevatorType = parts.length > 4 && parts[4].isNotEmpty
          ? parts[4]
          : null;
      if (elevatorType != null &&
          elevatorType != 'GLASS' &&
          elevatorType != 'MASONRY') {
        return;
      }
      final required = parts.length <= 9 || parts[9].isEmpty
          ? true
          : parts[9].toLowerCase() == 'true';
      if (parts.length > 9 &&
          parts[9].isNotEmpty &&
          parts[9].toLowerCase() != 'true' &&
          parts[9].toLowerCase() != 'false') {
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
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Phiên bản bảng giá'),
    content: SizedBox(
      width: 500,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Tên bảng giá'),
            ),
            TextField(
              controller: _vat,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'VAT (%)'),
            ),
            TextField(
              controller: _rows,
              minLines: 3,
              maxLines: 8,
              decoration: const InputDecoration(
                labelText: 'mã|hạng mục|VND|đơn vị|GLASS/MASONRY|tải min|max|điểm chuẩn|giá/tầng thêm|bắt buộc',
                helperText: 'THANG-KINH|Thang kính|420000000|bộ|GLASS|450|1000|3|2000000|true',
              ),
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Hủy'),
      ),
      FilledButton(onPressed: _save, child: const Text('Lưu nháp')),
    ],
  );
}

/// Editor for company identity and receiving bank fields.
class _ProfileDialog extends StatefulWidget {
  const _ProfileDialog({required this.initial});

  final Map<String, Object?> initial;

  @override
  State<_ProfileDialog> createState() => _ProfileDialogState();
}

class _ProfileDialogState extends State<_ProfileDialog> {
  late final Map<String, TextEditingController> _fields = {
    for (final entry in const {
      'companyName': 'Tên pháp nhân',
      'companyAddress': 'Địa chỉ',
      'taxCode': 'Mã số thuế',
      'representative': 'Người đại diện',
      'bankName': 'Ngân hàng',
      'bankAccountName': 'Tên tài khoản',
      'bankAccountNumber': 'Số tài khoản',
    }.entries)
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
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Hồ sơ công ty'),
    content: SizedBox(
      width: 480,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final entry in _fields.entries)
              TextField(
                controller: entry.value,
                decoration: InputDecoration(
                  labelText: _profileLabels[entry.key],
                ),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Hủy'),
      ),
      FilledButton(
        onPressed: () => Navigator.of(context).pop({
          for (final entry in _fields.entries)
            entry.key: entry.value.text.trim(),
        }),
        child: const Text('Lưu'),
      ),
    ],
  );
}

/// Thu thập thông tin định danh bắt buộc trước khi tạo yêu cầu hợp đồng.
class _ContractRequestDialog extends StatefulWidget {
  const _ContractRequestDialog({required this.quote, required this.lead});

  final Map<String, Object?> quote;
  final Map<String, Object?> lead;

  @override
  State<_ContractRequestDialog> createState() => _ContractRequestDialogState();
}

class _ContractRequestDialogState extends State<_ContractRequestDialog> {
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

  @override
  void dispose() {
    _name.dispose();
    _age.dispose();
    _nationalId.dispose();
    _address.dispose();
    _service.dispose();
    super.dispose();
  }

  /// Kiểm tra thông tin khách hàng theo contract hiện hành.
  void _submit() {
    final age = int.tryParse(_age.text);
    if (_name.text.trim().isEmpty ||
        age == null ||
        age < 1 ||
        age > 120 ||
        !RegExp(r'^(\d{9}|\d{12})$').hasMatch(_nationalId.text.trim()) ||
        _address.text.trim().isEmpty ||
        _service.text.trim().isEmpty) {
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
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Thông tin hợp đồng'),
    content: SizedBox(
      width: 480,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Họ tên'),
            ),
            TextField(
              controller: _age,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Tuổi'),
            ),
            TextField(
              controller: _nationalId,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'CCCD (9 hoặc 12 số)',
              ),
            ),
            TextField(
              controller: _address,
              decoration: const InputDecoration(labelText: 'Địa chỉ'),
            ),
            TextField(
              controller: _service,
              decoration: const InputDecoration(labelText: 'Dịch vụ'),
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Hủy'),
      ),
      FilledButton(onPressed: _submit, child: const Text('Tạo yêu cầu')),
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
