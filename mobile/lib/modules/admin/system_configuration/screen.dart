import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/admin/system_configuration/controller.dart';

/// Màn Cấu hình hệ thống chuẩn Apple Settings (Inset Grouped, chế độ chỉ đọc an toàn).
class AdminSystemConfigurationScreen extends StatelessWidget {
  /// Tạo màn cấu hình hệ thống.
  const AdminSystemConfigurationScreen({required this.controller, super.key});

  final AdminSystemConfigurationController controller;

  @override
  Widget build(BuildContext context) {
    final colors = context.ml.colors;
    final model = controller.state;

    return MlPageScaffold(
      title: 'Cấu hình hệ thống',
      subtitle: 'Danh mục chuẩn vận hành và quy chuẩn Meta Lift.',
      children: [
        const MlHeroCard(
          eyebrow: 'Thiết lập vận hành',
          title: 'Danh mục hệ thống Meta Lift',
          subtitle:
              'Các danh mục tiêu chuẩn áp dụng thống nhất cho toàn bộ quy trình Sale, Kỹ thuật và Bảo trì.',
          trailing: MlStatusBadge(
            label: 'Chỉ đọc',
            kind: MlStatusKind.neutral,
          ),
        ),
        const SizedBox(height: MlSpacing.md),
        MlBanner(
          title: 'Chế độ bảo vệ cấu hình',
          message: model.message,
          kind: MlStatusKind.info,
          icon: Icons.verified_user_outlined,
        ),
        const SizedBox(height: MlSpacing.xl),
        const MlSectionHeader('Nhóm loại công trình'),
        const MlInsetGroup(
          children: [
            MlListRow(
              title: 'Nhà ở dân dụng',
              subtitle: 'Thang máy gia đình tiêu chuẩn & hố kính',
              leading: Icon(Icons.home_outlined, size: 20),
              showChevron: false,
            ),
            MlListRow(
              title: 'Chung cư & Căn hộ dịch vụ',
              subtitle: 'Tải trọng trung bình, tần suất vận hành cao',
              leading: Icon(Icons.apartment_outlined, size: 20),
              showChevron: false,
            ),
            MlListRow(
              title: 'Công trình thương mại',
              subtitle: 'Văn phòng, khách sạn và tổ hợp dịch vụ',
              leading: Icon(Icons.business_outlined, size: 20),
              showChevron: false,
            ),
          ],
        ),
        if (model.sections.isNotEmpty) ...[
          const SizedBox(height: MlSpacing.xl),
          const MlSectionHeader('Nhóm quy chuẩn áp dụng'),
          MlInsetGroup(
            children: [
              for (final section in model.sections)
                MlListRow(
                  title: section.title,
                  subtitle: section.subtitle,
                  leading: Icon(
                    Icons.tune_rounded,
                    color: colors.gold,
                    size: 20,
                  ),
                  showChevron: false,
                ),
            ],
          ),
        ],
      ],
    );
  }
}
