import 'dart:async';

import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/customer/engineer_contact/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// Liên hệ kỹ thuật viên phụ trách công trình — phong cách Apple Contact Poster.
class CustomerEngineerContactScreen extends StatelessWidget {
  const CustomerEngineerContactScreen({
    required this.controller,
    required this.onOpenProject,
    required this.onCall,
    required this.onChat,
    this.projectId,
    super.key,
  });

  final CustomerEngineerContactController controller;
  final String? projectId;
  final ValueChanged<String> onOpenProject;
  final VoidCallback onCall;
  final VoidCallback onChat;

  @override
  Widget build(BuildContext context) {
    if (projectId == null) {
      return RoleFeatureScreen(
        controller: controller,
        title: 'Liên hệ kỹ thuật',
        subtitle: 'Chọn dự án của bạn để xem kỹ thuật viên đang phụ trách.',
        screenId: 'G03',
        endpointKey: 'guest.projects',
        emptyTitle: 'Chưa có dự án liên kết',
        emptyMessage: 'Dự án của bạn sẽ xuất hiện sau khi hoàn tất bàn giao.',
        onOpenRecord: (row) {
          final id = WorkspaceData.idFrom(row, 'projectId');
          if (id.isNotEmpty) onOpenProject(id);
        },
      );
    }
    return _EngineerContactPosterView(
      controller: controller,
      projectId: projectId!,
      onCall: onCall,
      onChat: onChat,
    );
  }
}

class _EngineerContactPosterView extends StatefulWidget {
  const _EngineerContactPosterView({
    required this.controller,
    required this.projectId,
    required this.onCall,
    required this.onChat,
  });

  final CustomerEngineerContactController controller;
  final String projectId;
  final VoidCallback onCall;
  final VoidCallback onChat;

  @override
  State<_EngineerContactPosterView> createState() =>
      _EngineerContactPosterViewState();
}

class _EngineerContactPosterViewState
    extends State<_EngineerContactPosterView> {
  Map<String, Object?> _data = const {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final model = await widget.controller.loadFeature(
      'guest.project.technician',
      pathParameters: {'projectId': widget.projectId},
    );
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = model.error;
      _data = WorkspaceData.asMap(model.data);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final name = WorkspaceData.firstValue(_data, const [
      'technicianName',
      'displayName',
      'fullName',
      'name',
    ]);
    final phone = WorkspaceData.firstValue(_data, const [
      'phone',
      'phoneMasked',
    ]);
    final projectName = WorkspaceData.firstValue(_data, const [
      'projectName',
      'serviceName',
    ]);
    final assignedAt = WorkspaceData.firstValue(_data, const ['assignedAt']);

    return MlPageScaffold(
      title: 'Kỹ thuật phụ trách',
      subtitle: 'Thông tin kỹ thuật viên đang đảm nhiệm công trình của bạn.',
      onRefresh: _load,
      stickyBottom: _data.isEmpty
          ? null
          : MlGlassSurface(
              variant: MlGlassVariant.text,
              borderRadius: MlShapes.pillRadius,
              padding: const EdgeInsets.all(6),
              child: Row(
                children: [
                  Expanded(
                    child: MlButton(
                      label: 'Gọi kỹ thuật',
                      icon: Icons.call_rounded,
                      onPressed: widget.onCall,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: MlButton(
                      label: 'Nhắn tin',
                      icon: Icons.chat_bubble_outline_rounded,
                      variant: MlButtonVariant.secondary,
                      onPressed: widget.onChat,
                    ),
                  ),
                ],
              ),
            ),
      children: [
        if (_loading)
          const MlLoadingState(label: 'Đang tải thông tin kỹ thuật viên…')
        else if (_error != null)
          MlErrorState(message: _error!, onRetry: _load)
        else if (_data.isEmpty)
          const MlEmptyState(
            title: 'Chưa có kỹ thuật phụ trách',
            message:
                'Thông tin kỹ thuật viên sẽ xuất hiện ngay khi công trình được phân công.',
            icon: Icons.engineering_outlined,
          )
        else ...[
          MlCard(
            radius: MlShapes.radiusPanel,
            padding: const EdgeInsets.symmetric(
              horizontal: MlSpacing.xl,
              vertical: MlSpacing.xxl,
            ),
            child: Column(
              children: [
                MlAvatar(
                  initials: MlAvatar.initialsFrom(
                    name.isEmpty ? 'KT' : name,
                  ),
                  size: 72,
                  backgroundColor: colors.accentSoft,
                  foregroundColor: colors.accent,
                ),
                const SizedBox(height: MlSpacing.md),
                Text(
                  name.isEmpty ? 'Kỹ thuật viên Meta Lift' : name,
                  textAlign: TextAlign.center,
                  style: theme.typography.title2Emphasized.copyWith(
                    color: colors.label,
                  ),
                ),
                const SizedBox(height: 6),
                const MlStatusBadge(
                  label: 'Đang phụ trách công trình',
                  kind: MlStatusKind.success,
                ),
                if (phone.isNotEmpty) ...[
                  const SizedBox(height: MlSpacing.md),
                  Text(
                    phone,
                    style: theme.typography.callout.tabular.copyWith(
                      color: colors.secondaryLabel,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: MlSpacing.lg),
          MlInsetGroup(
            children: [
              if (phone.isNotEmpty)
                MlKeyValueRow(label: 'Số điện thoại', value: phone),
              if (projectName.isNotEmpty)
                MlKeyValueRow(label: 'Hạng mục', value: projectName),
              if (assignedAt.isNotEmpty)
                MlKeyValueRow(
                  label: 'Phân công từ',
                  value: WorkspaceData.humanizeValue(assignedAt),
                ),
              const MlKeyValueRow(
                label: 'Đơn vị',
                value: 'Đội ngũ Kỹ thuật Meta Lift',
              ),
            ],
          ),
        ],
      ],
    );
  }
}
