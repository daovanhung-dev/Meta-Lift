import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/admin/admin_models.dart';
import 'package:metalift_mobile/modules/admin/ai/widgets/ai_chat_bubble.dart';

/// Màn khởi đầu Executive AI Copilot với KPI sống và gợi ý động từ dữ liệu thật.
class AiWelcomeView extends StatelessWidget {
  /// Dựng trạng thái trống giàu ngữ cảnh khi bắt đầu một phiên chat AI mới.
  const AiWelcomeView({
    required this.briefing,
    required this.loading,
    required this.onAskPrompt,
    super.key,
  });

  final AdminAiBriefingModel? briefing;
  final bool loading;
  final void Function(String prompt, {String scope}) onAskPrompt;

  static const _fallbackPrompts = <AdminAiSuggestedPromptModel>[
    AdminAiSuggestedPromptModel(
      title: 'Tổng quan hệ thống hôm nay',
      subtitle: 'Nhân sự, dự án, lead và mục cần ưu tiên',
      prompt: 'Tổng quan hệ thống hôm nay',
      scope: 'all',
      icon: 'summary',
    ),
    AdminAiSuggestedPromptModel(
      title: 'Khách đăng ký & Lead mới',
      subtitle: 'Kiểm tra đăng ký chờ duyệt và lead chưa giao',
      prompt: 'Khách tự đăng ký mới và Lead chưa phân công',
      scope: 'leads',
      icon: 'leads',
    ),
    AdminAiSuggestedPromptModel(
      title: 'Lịch bảo trì & Khảo sát',
      subtitle: 'Phát hiện lịch quá hạn và sắp đến hạn',
      prompt: 'Lịch bảo trì nào đang quá hạn hoặc sắp tới?',
      scope: 'maintenance',
      icon: 'schedule',
    ),
    AdminAiSuggestedPromptModel(
      title: 'Hiệu suất đội Sale',
      subtitle: 'Lead đang chăm sóc và hợp đồng đã ký',
      prompt: 'Hiệu suất chăm sóc của đội Sale',
      scope: 'sales',
      icon: 'sales',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final data = briefing;
    final aiOnline = data?.aiStatus.online == true;
    final prompts = data != null && data.suggestedPrompts.isNotEmpty
        ? data.suggestedPrompts
        : _fallbackPrompts;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MlCard(
          padding: const EdgeInsets.all(MlSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colors.goldSoft,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      Icons.auto_awesome_rounded,
                      color: colors.gold,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: MlSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          data?.greeting ?? 'Dạ chào Sếp',
                          style: theme.typography.title3Emphasized.copyWith(
                            color: colors.label,
                          ),
                        ),
                        const SizedBox(height: 2),
                        MlStatusBadge(
                          label: data == null
                              ? 'Bảo mật dữ liệu hệ thống'
                              : aiOnline
                              ? 'AI sẵn sàng • Bảo mật'
                              : 'Tổng hợp nhanh • Bảo mật',
                          kind: data == null
                              ? MlStatusKind.info
                              : aiOnline
                              ? MlStatusKind.success
                              : MlStatusKind.warning,
                          icon: data == null
                              ? Icons.shield_outlined
                              : aiOnline
                              ? Icons.bolt_rounded
                              : Icons.insights_rounded,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: MlSpacing.md),
              Text(
                data?.subtitle.isNotEmpty == true
                    ? data!.subtitle
                    : 'Em tổng hợp trực tiếp số liệu Meta Lift mới nhất và '
                          'bảo mật tuyệt đối thông tin tài khoản.',
                style: theme.typography.footnote.copyWith(
                  color: colors.secondaryLabel,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        if (loading && data == null) ...[
          const SizedBox(height: MlSpacing.md),
          const MlLoadingState(
            label: 'Đang lấy chỉ số điều hành trực tiếp…',
            skeletonCount: 1,
          ),
        ] else if (data != null && data.metrics.isNotEmpty) ...[
          const SizedBox(height: MlSpacing.md),
          LayoutBuilder(
            builder: (context, constraints) {
              final tileWidth = (constraints.maxWidth - 10) / 2;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final metric in data.metrics)
                    SizedBox(
                      width: tileWidth,
                      child: MlCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        onTap: () => onAskPrompt(
                          metric.prompt?.isNotEmpty == true
                              ? metric.prompt!
                              : 'Phân tích ${metric.label}',
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              metric.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.caption1.copyWith(
                                color: colors.secondaryLabel,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    metric.value,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme
                                        .typography
                                        .title2Emphasized
                                        .tabular
                                        .copyWith(
                                          color: aiKindForeground(
                                            colors,
                                            metric.kind,
                                          ),
                                        ),
                                  ),
                                ),
                                Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 16,
                                  color: colors.tertiaryLabel,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
        const SizedBox(height: MlSpacing.lg),
        const MlSectionHeader('Gợi ý cho Sếp ngay lúc này'),
        MlInsetGroup(
          children: [
            for (final item in prompts)
              MlListRow(
                title: item.title,
                subtitle: item.subtitle,
                icon: aiDomainIcon(item.icon),
                showChevron: true,
                onTap: () => onAskPrompt(item.prompt, scope: item.scope),
              ),
          ],
        ),
      ],
    );
  }
}
