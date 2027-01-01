import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/admin/admin_models.dart';
import 'package:metalift_mobile/modules/admin/shared/widgets.dart';

/// Hành động trả về từ sheet quản lý lịch sử phiên chat AI.
sealed class AiHistorySheetAction {
  const AiHistorySheetAction();
}

/// Chọn mở một phiên chat cũ.
class AiSelectSessionAction extends AiHistorySheetAction {
  const AiSelectSessionAction(this.sessionId);
  final String sessionId;
}

/// Bắt đầu phiên chat AI mới.
class AiNewSessionAction extends AiHistorySheetAction {
  const AiNewSessionAction();
}

/// Sheet Liquid Glass tìm kiếm, ghim, đổi tên và xóa lịch sử trò chuyện AI.
class AiHistorySheet extends StatefulWidget {
  /// Tạo sheet quản lý toàn bộ các phiên chat AI của Admin.
  const AiHistorySheet({
    required this.sessions,
    required this.activeSessionId,
    required this.onTogglePin,
    required this.onRename,
    required this.onDelete,
    super.key,
  });

  final List<AdminAiChatSessionModel> sessions;
  final String? activeSessionId;
  final Future<AdminAiChatSessionModel?> Function(
    AdminAiChatSessionModel session,
  )
  onTogglePin;
  final Future<AdminAiChatSessionModel?> Function(
    AdminAiChatSessionModel session,
    String title,
  )
  onRename;
  final Future<bool> Function(AdminAiChatSessionModel session) onDelete;

  @override
  State<AiHistorySheet> createState() => _AiHistorySheetState();
}

class _AiHistorySheetState extends State<AiHistorySheet> {
  final _searchController = TextEditingController();
  late List<AdminAiChatSessionModel> _items = List.of(widget.sessions);
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _sortItems() {
    _items.sort((a, b) {
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      return (b.updatedAt ?? '').compareTo(a.updatedAt ?? '');
    });
  }

  Future<void> _renameSession(AdminAiChatSessionModel session) async {
    final newTitle = await showDialog<String>(
      context: context,
      builder: (_) => _RenameSessionDialog(initialTitle: session.title),
    );
    if (newTitle == null || newTitle.trim().isEmpty || !mounted) return;
    final updated = await widget.onRename(session, newTitle.trim());
    if (updated != null && mounted) {
      setState(() {
        _items = _items
            .map(
              (item) => item.sessionId == session.sessionId
                  ? item.copyWith(title: updated.title)
                  : item,
            )
            .toList();
        _sortItems();
      });
    }
  }

  Future<void> _togglePin(AdminAiChatSessionModel session) async {
    final updated = await widget.onTogglePin(session);
    if (updated != null && mounted) {
      setState(() {
        _items = _items
            .map(
              (item) => item.sessionId == session.sessionId
                  ? item.copyWith(isPinned: updated.isPinned)
                  : item,
            )
            .toList();
        _sortItems();
      });
    }
  }

  Future<void> _deleteSession(AdminAiChatSessionModel session) async {
    final confirmed = await showMlConfirmDialog(
      context: context,
      title: 'Xóa phiên trò chuyện?',
      message: 'Toàn bộ tin nhắn trong "${session.title}" sẽ bị xóa vĩnh viễn.',
      confirmLabel: 'Xóa phiên',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final deleted = await widget.onDelete(session);
    if (deleted && mounted) {
      setState(() {
        _items.removeWhere((item) => item.sessionId == session.sessionId);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final filtered = _items
        .where((s) {
          if (q.isEmpty) return true;
          return s.title.toLowerCase().contains(q) ||
              (s.lastMessage?.toLowerCase().contains(q) ?? false);
        })
        .toList(growable: false);

    final pinned = filtered.where((s) => s.isPinned).toList(growable: false);
    final unpinned = filtered.where((s) => !s.isPinned).toList(growable: false);
    final now = DateTime.now();
    final today = <AdminAiChatSessionModel>[];
    final earlier = <AdminAiChatSessionModel>[];
    for (final s in unpinned) {
      final dt = DateTime.tryParse(s.updatedAt ?? '')?.toLocal();
      final isToday =
          dt != null &&
          dt.year == now.year &&
          dt.month == now.month &&
          dt.day == now.day;
      if (isToday) {
        today.add(s);
      } else {
        earlier.add(s);
      }
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MlButton(
          label: 'Cuộc trò chuyện mới',
          icon: Icons.add_comment_outlined,
          variant: MlButtonVariant.primary,
          expand: true,
          onPressed: () =>
              Navigator.of(context).pop(const AiNewSessionAction()),
        ),
        const SizedBox(height: MlSpacing.md),
        MlSearchField(
          controller: _searchController,
          hintText: 'Tìm theo tiêu đề hoặc nội dung…',
          value: _query,
          onChanged: (value) => setState(() => _query = value),
          onClear: () => setState(() => _query = ''),
        ),
        const SizedBox(height: MlSpacing.md),
        if (filtered.isEmpty)
          const MlEmptyState(
            title: 'Không tìm thấy phiên phù hợp',
            message: 'Thử từ khóa khác hoặc bắt đầu cuộc trò chuyện mới.',
            icon: Icons.search_off_rounded,
          )
        else ...[
          if (pinned.isNotEmpty) ...[
            const MlSectionHeader('Đã ghim'),
            _buildGroup(context, pinned),
            const SizedBox(height: MlSpacing.md),
          ],
          if (today.isNotEmpty) ...[
            const MlSectionHeader('Hôm nay'),
            _buildGroup(context, today),
            const SizedBox(height: MlSpacing.md),
          ],
          if (earlier.isNotEmpty) ...[
            const MlSectionHeader('Trước đó'),
            _buildGroup(context, earlier),
          ],
        ],
      ],
    );
  }

  Widget _buildGroup(
    BuildContext context,
    List<AdminAiChatSessionModel> items,
  ) {
    final colors = context.ml.colors;
    return MlInsetGroup(
      children: [
        for (final session in items)
          MlListRow(
            title: session.title,
            subtitle:
                '${session.messageCount} tin • '
                '${adminFormatDate(session.updatedAt, pattern: 'dd/MM HH:mm')}',
            icon: session.isPinned
                ? Icons.push_pin_rounded
                : Icons.chat_bubble_outline_rounded,
            iconColor: session.sessionId == widget.activeSessionId
                ? colors.accent
                : session.isPinned
                ? colors.gold
                : colors.secondaryLabel,
            iconBackground: session.sessionId == widget.activeSessionId
                ? colors.accentSoft
                : session.isPinned
                ? colors.goldSoft
                : colors.fillSecondary,
            showChevron: false,
            onTap: () =>
                Navigator.of(context)
                    .pop(AiSelectSessionAction(session.sessionId)),
            trailing: PopupMenuButton<String>(
              tooltip: 'Tùy chọn phiên',
              icon: Icon(
                Icons.more_horiz_rounded,
                color: colors.secondaryLabel,
              ),
              onSelected: (value) async {
                if (value == 'pin') await _togglePin(session);
                if (value == 'rename') await _renameSession(session);
                if (value == 'delete') await _deleteSession(session);
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'pin',
                  child: Row(
                    children: [
                      Icon(
                        session.isPinned
                            ? Icons.push_pin_outlined
                            : Icons.push_pin_rounded,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Text(session.isPinned ? 'Bỏ ghim' : 'Ghim lên đầu'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'rename',
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined, size: 18),
                      SizedBox(width: 10),
                      Text('Đổi tên'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(
                        Icons.delete_outline_rounded,
                        size: 18,
                        color: colors.error,
                      ),
                      const SizedBox(width: 10),
                      Text('Xóa phiên', style: TextStyle(color: colors.error)),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _RenameSessionDialog extends StatefulWidget {
  const _RenameSessionDialog({required this.initialTitle});

  final String initialTitle;

  @override
  State<_RenameSessionDialog> createState() => _RenameSessionDialogState();
}

class _RenameSessionDialogState extends State<_RenameSessionDialog> {
  late final _controller = TextEditingController(text: widget.initialTitle);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MlAlertDialog(
      title: 'Đổi tên phiên chat',
      content: MlTextField(
        controller: _controller,
        label: 'Tiêu đề mới',
        hint: 'Nhập tên dễ nhớ cho phiên trò chuyện',
        textInputAction: TextInputAction.done,
        onFieldSubmitted: (value) => Navigator.of(context).pop(value.trim()),
      ),
      actions: [
        MlButton(
          label: 'Hủy',
          variant: MlButtonVariant.secondary,
          size: MlButtonSize.compact,
          onPressed: () => Navigator.of(context).pop(),
        ),
        MlButton(
          label: 'Lưu',
          size: MlButtonSize.compact,
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
        ),
      ],
    );
  }
}

/// Lệnh mẫu được chọn từ Thư viện lệnh nhanh.
class AiPromptTemplate {
  const AiPromptTemplate({
    required this.title,
    required this.prompt,
    required this.scope,
    required this.icon,
  });

  final String title;
  final String prompt;
  final String scope;
  final IconData icon;
}

/// Sheet Liquid Glass hiển thị Thư viện lệnh nhanh theo từng mảng nghiệp vụ Meta Lift.
class AiPromptLibrarySheet extends StatelessWidget {
  /// Khởi tạo thư viện câu lệnh phân nhóm sẵn cho Sếp.
  const AiPromptLibrarySheet({super.key});

  static const _groups = <(String, List<AiPromptTemplate>)>[
    (
      'Điều hành nhanh',
      [
        AiPromptTemplate(
          title: 'Báo cáo tổng quan hôm nay',
          prompt: 'Tổng quan hệ thống hôm nay và 1 việc ưu tiên nhất',
          scope: 'all',
          icon: Icons.insights_rounded,
        ),
        AiPromptTemplate(
          title: 'Các hạng mục đang chờ duyệt',
          prompt: 'Tất cả mục đang chờ Sếp duyệt (GPS, đăng ký, HĐ, đổi lịch)',
          scope: 'approvals',
          icon: Icons.fact_check_rounded,
        ),
      ],
    ),
    (
      'Kinh doanh & Lead',
      [
        AiPromptTemplate(
          title: 'Khách tự đăng ký & Lead chưa giao',
          prompt: 'Khách tự đăng ký mới và Lead chưa phân công cho Sale',
          scope: 'leads',
          icon: Icons.people_alt_rounded,
        ),
        AiPromptTemplate(
          title: 'Đánh giá hiệu suất đội Sale',
          prompt: 'Hiệu suất chăm sóc của đội Sale và ai đang trễ lịch',
          scope: 'sales',
          icon: Icons.trending_up_rounded,
        ),
      ],
    ),
    (
      'Dự án & Bảo trì',
      [
        AiPromptTemplate(
          title: 'Tiến độ dự án & phát sinh mở',
          prompt: 'Tiến độ các dự án đang thi công và phát sinh mở',
          scope: 'projects',
          icon: Icons.apartment_rounded,
        ),
        AiPromptTemplate(
          title: 'Lịch bảo trì quá hạn & 7 ngày tới',
          prompt: 'Lịch bảo trì nào đang quá hạn hoặc sắp tới trong 7 ngày?',
          scope: 'maintenance',
          icon: Icons.event_repeat_rounded,
        ),
        AiPromptTemplate(
          title: 'Đánh giá hài lòng của khách hàng',
          prompt: 'Tổng hợp đánh giá hài lòng của khách hàng gần đây',
          scope: 'all',
          icon: Icons.star_outline_rounded,
        ),
      ],
    ),
    (
      'Tài chính & Nhân sự',
      [
        AiPromptTemplate(
          title: 'Hợp đồng & đối soát thanh toán',
          prompt:
              'Tình hình hợp đồng đã ký, khoản thực thu và báo giá chờ duyệt',
          scope: 'finance',
          icon: Icons.request_quote_rounded,
        ),
        AiPromptTemplate(
          title: 'Danh sách nhân sự & hoạt động',
          prompt: 'Tóm tắt nhân sự hệ thống và thời điểm đăng nhập gần nhất',
          scope: 'employees',
          icon: Icons.groups_rounded,
        ),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < _groups.length; i++) ...[
          MlSectionHeader(_groups[i].$1),
          MlInsetGroup(
            children: [
              for (final tpl in _groups[i].$2)
                MlListRow(
                  title: tpl.title,
                  subtitle: tpl.prompt,
                  icon: tpl.icon,
                  showChevron: true,
                  onTap: () => Navigator.of(context).pop(tpl),
                ),
            ],
          ),
          if (i < _groups.length - 1) const SizedBox(height: MlSpacing.md),
        ],
      ],
    );
  }
}
