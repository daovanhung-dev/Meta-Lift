import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/admin/admin_models.dart';
import 'package:metalift_mobile/modules/admin/ai/widgets/ai_rich_text.dart';
import 'package:metalift_mobile/modules/admin/shared/widgets.dart';

/// Bong bóng hội thoại Admin / Trợ lý AI tách lớp Content đặc chuẩn Apple Liquid Glass.
class AiChatBubble extends StatefulWidget {
  /// Tạo một mục tin nhắn có hỗ trợ KPI inline, deep-link hành động, sao chép, tạo lại và notify.
  const AiChatBubble({
    required this.message,
    required this.isNotifying,
    required this.onNotify,
    required this.onOpenRoute,
    required this.onSelectFollowUp,
    this.isStreaming = false,
    this.streamingStatus,
    this.showFollowUps = false,
    this.onRegenerate,
    super.key,
  });

  final AdminAiChatMessageModel message;
  final bool isNotifying;
  final bool isStreaming;
  final String? streamingStatus;
  final bool showFollowUps;
  final VoidCallback onNotify;
  final VoidCallback? onRegenerate;
  final ValueChanged<String> onOpenRoute;
  final ValueChanged<String> onSelectFollowUp;

  @override
  State<AiChatBubble> createState() => _AiChatBubbleState();
}

class _AiChatBubbleState extends State<AiChatBubble> {
  bool _sourcesExpanded = false;

  @override
  Widget build(BuildContext context) {
    final msg = widget.message;
    if (!msg.isAssistant) {
      return _UserChatBubble(message: msg);
    }
    return _buildAssistantCard(context, msg);
  }

  Widget _buildAssistantCard(
    BuildContext context,
    AdminAiChatMessageModel msg,
  ) {
    final theme = context.ml;
    final colors = theme.colors;
    final latencyMs = msg.latencyMs;
    final speedLabel = widget.isStreaming
        ? 'Đang phản hồi…'
        : msg.usedFallback
        ? 'Tổng hợp nhanh'
        : latencyMs != null
        ? 'Trực tiếp • ${(latencyMs / 1000).toStringAsFixed(1)}s'
        : null;

    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MlCard(
              padding: const EdgeInsets.all(MlSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: colors.goldSoft,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Icon(
                          Icons.auto_awesome_rounded,
                          size: 16,
                          color: colors.gold,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                'Trợ lý AI',
                                style: theme.typography.footnoteEmphasized
                                    .copyWith(color: colors.label),
                              ),
                            ),
                            if (speedLabel != null) ...[
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  speedLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.typography.caption2.tabular
                                      .copyWith(
                                        color: msg.usedFallback
                                            ? colors.warning
                                            : colors.tertiaryLabel,
                                      ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (msg.createdAt != null && !widget.isStreaming)
                        Text(
                          adminFormatDate(msg.createdAt, pattern: 'HH:mm'),
                          style: theme.typography.caption2.tabular.copyWith(
                            color: colors.tertiaryLabel,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (widget.isStreaming && msg.content.trim().isEmpty)
                    Row(
                      children: [
                        SizedBox.square(
                          dimension: 15,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: colors.accent,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            widget.streamingStatus ??
                                'Em đang tổng hợp dữ liệu cho Sếp…',
                            style: theme.typography.footnote.copyWith(
                              color: colors.secondaryLabel,
                            ),
                          ),
                        ),
                      ],
                    )
                  else
                    AiRichText(
                      content: msg.content,
                      isStreaming: widget.isStreaming,
                    ),
                  if (msg.metrics.isNotEmpty) ...[
                    const SizedBox(height: MlSpacing.md),
                    _InlineMetricsGrid(
                      metrics: msg.metrics,
                      onOpenRoute: widget.onOpenRoute,
                    ),
                  ],
                  if (msg.actionLinks.isNotEmpty) ...[
                    const SizedBox(height: MlSpacing.sm),
                    _ActionLinksBlock(
                      links: msg.actionLinks,
                      onOpenRoute: widget.onOpenRoute,
                    ),
                  ],
                  if (msg.dataSources.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    MlPressable(
                      onTap: () =>
                          setState(() => _sourcesExpanded = !_sourcesExpanded),
                      borderRadius: MlShapes.rowRadius,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.verified_user_outlined,
                              size: 14,
                              color: colors.tertiaryLabel,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              '${msg.dataSources.length} nhóm dữ liệu',
                              style: theme.typography.caption2Emphasized.tabular
                                  .copyWith(color: colors.tertiaryLabel),
                            ),
                            const SizedBox(width: 2),
                            Icon(
                              _sourcesExpanded
                                  ? Icons.expand_less_rounded
                                  : Icons.expand_more_rounded,
                              size: 16,
                              color: colors.tertiaryLabel,
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_sourcesExpanded)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(6, 2, 6, 4),
                        child: Text(
                          msg.dataSources.join(' • '),
                          style: theme.typography.caption2.copyWith(
                            color: colors.secondaryLabel,
                          ),
                        ),
                      ),
                  ],
                  if (!widget.isStreaming && msg.messageId.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Container(
                      height: MlSpacing.hairline(context),
                      color: colors.separator,
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 4,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _TinyAction(
                          icon: Icons.copy_rounded,
                          label: 'Sao chép',
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: msg.content));
                            showMlToast(
                              context,
                              'Đã sao chép câu trả lời.',
                              kind: MlStatusKind.success,
                            );
                          },
                        ),
                        if (widget.onRegenerate != null)
                          _TinyAction(
                            icon: Icons.refresh_rounded,
                            label: 'Tạo lại',
                            onTap: widget.onRegenerate,
                          ),
                        if (msg.notifiedAdmins)
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 4),
                            child: MlStatusBadge(
                              label: 'Đã gửi Admin',
                              kind: MlStatusKind.success,
                            ),
                          )
                        else
                          _TinyAction(
                            icon: Icons.notifications_active_outlined,
                            label: widget.isNotifying
                                ? 'Đang gửi…'
                                : 'Gửi Admin',
                            highlighted: true,
                            onTap: widget.isNotifying ? null : widget.onNotify,
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (widget.showFollowUps &&
                !widget.isStreaming &&
                msg.followUps.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final prompt in msg.followUps)
                    MlPressable(
                      onTap: () => widget.onSelectFollowUp(prompt),
                      borderRadius: MlShapes.pillRadius,
                      haptic: true,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: MlShapes.pillRadius,
                          boxShadow: [
                            BoxShadow(
                              color: colors.cardShadowColor,
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.subdirectory_arrow_right_rounded,
                                size: 15,
                                color: colors.accent,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  prompt,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.typography.caption1Emphasized
                                      .copyWith(color: colors.label),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _UserChatBubble extends StatelessWidget {
  const _UserChatBubble({required this.message});

  final AdminAiChatMessageModel message;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final scope = aiScopeLabel(message.scopeTag);

    return Align(
      alignment: Alignment.centerRight,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.80,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: colors.accent,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(18),
              topRight: Radius.circular(18),
              bottomLeft: Radius.circular(18),
              bottomRight: Radius.circular(6),
            ),
            boxShadow: [
              BoxShadow(
                color: colors.cardShadowColor,
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (scope != null) ...[
                Text(
                  '#$scope',
                  style: theme.typography.caption2Emphasized.copyWith(
                    color: colors.onAccent.withValues(alpha: 0.84),
                  ),
                ),
                const SizedBox(height: 2),
              ],
              Text(
                message.content,
                style: theme.typography.subhead.copyWith(
                  color: colors.onAccent,
                ),
              ),
              if (message.createdAt != null) ...[
                const SizedBox(height: 3),
                Text(
                  adminFormatDate(message.createdAt, pattern: 'HH:mm'),
                  style: theme.typography.caption2.tabular.copyWith(
                    color: colors.onAccent.withValues(alpha: 0.78),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _InlineMetricsGrid extends StatelessWidget {
  const _InlineMetricsGrid({required this.metrics, required this.onOpenRoute});

  final List<AdminAiMetricModel> metrics;
  final ValueChanged<String> onOpenRoute;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    return LayoutBuilder(
      builder: (context, constraints) {
        final colWidth = (constraints.maxWidth - 8) / 2;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final metric in metrics)
              SizedBox(
                width: colWidth,
                child: MlPressable(
                  onTap: metric.route != null && metric.route!.isNotEmpty
                      ? () => onOpenRoute(metric.route!)
                      : null,
                  borderRadius: MlShapes.rowRadius,
                  haptic: true,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.surfaceSecondary,
                      borderRadius: MlShapes.rowRadius,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 9,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            metric.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.typography.caption2.copyWith(
                              color: colors.secondaryLabel,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            metric.value,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.typography.headline.tabular.copyWith(
                              color: aiKindForeground(colors, metric.kind),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ActionLinksBlock extends StatelessWidget {
  const _ActionLinksBlock({required this.links, required this.onOpenRoute});

  final List<AdminAiActionLinkModel> links;
  final ValueChanged<String> onOpenRoute;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final hairline = MlSpacing.hairline(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceSecondary,
        borderRadius: MlShapes.rowRadius,
      ),
      child: Column(
        children: [
          for (var i = 0; i < links.length; i++) ...[
            MlPressable(
              onTap: () => onOpenRoute(links[i].route),
              borderRadius: MlShapes.rowRadius,
              haptic: true,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 46),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        aiDomainIcon(links[i].icon),
                        size: 18,
                        color: colors.accent,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              links[i].label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.footnoteEmphasized.tabular
                                  .copyWith(color: colors.label),
                            ),
                            if (links[i].subtitle.isNotEmpty)
                              Text(
                                links[i].subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.typography.caption2.copyWith(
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
                ),
              ),
            ),
            if (i < links.length - 1)
              Padding(
                padding: const EdgeInsets.only(left: 39, right: 11),
                child: SizedBox(
                  height: hairline,
                  width: double.infinity,
                  child: ColoredBox(color: colors.separator),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _TinyAction extends StatelessWidget {
  const _TinyAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.highlighted = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final fg = highlighted ? colors.accent : colors.secondaryLabel;
    return MlPressable(
      onTap: onTap,
      borderRadius: MlShapes.pillRadius,
      minTouchTarget: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: fg),
            const SizedBox(width: 5),
            Text(
              label,
              style: theme.typography.caption1Emphasized.copyWith(color: fg),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ánh xạ nhãn miền dữ liệu tiếng Việt ngắn gọn.
String? aiScopeLabel(String? scope) => switch (scope?.toLowerCase()) {
  'leads' => 'Lead & KH',
  'sales' => 'Sale',
  'projects' => 'Dự án',
  'maintenance' => 'Bảo trì',
  'approvals' => 'Chờ duyệt',
  'finance' => 'Tài chính',
  'employees' => 'Nhân sự',
  _ => null,
};

/// Ánh xạ mã icon nghiệp vụ AI sang icon Material nhất quán.
IconData aiDomainIcon(String? icon) => switch (icon) {
  'location' => Icons.location_searching_rounded,
  'leads' => Icons.people_alt_rounded,
  'sales' => Icons.trending_up_rounded,
  'contract' => Icons.fact_check_rounded,
  'schedule' => Icons.event_repeat_rounded,
  'project' => Icons.apartment_rounded,
  'employee' => Icons.badge_rounded,
  'finance' => Icons.request_quote_rounded,
  'summary' => Icons.insights_rounded,
  _ => Icons.auto_awesome_rounded,
};

/// Chọn màu chữ nổi bật tương phản >= 4.5:1 cho chỉ số KPI inline.
Color aiKindForeground(MlColorTokens colors, String kind) => switch (kind) {
  'success' => colors.success,
  'warning' => colors.warning,
  'error' => colors.error,
  'gold' => colors.gold,
  'info' => colors.accent,
  _ => colors.label,
};
