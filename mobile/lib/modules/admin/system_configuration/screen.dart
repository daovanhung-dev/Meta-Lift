import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/admin/system_configuration/controller.dart';
import 'package:metalift_mobile/modules/shared/meta_lift_components.dart';

/// A10 thể hiện các nhóm cấu hình nhưng không ghi cấu hình chưa có API.
class AdminSystemConfigurationScreen extends StatelessWidget {
  const AdminSystemConfigurationScreen({required this.controller, super.key});

  final AdminSystemConfigurationController controller;

  @override
  Widget build(BuildContext context) {
    final model = controller.state;
    return MetaLiftPage(
      title: 'Cấu hình hệ thống',
      subtitle: 'A10 • Nhật ký cấu hình chỉ bật khi backend cung cấp endpoint.',
      children: [
        MetaLiftNotice(
          title: 'Chế độ chỉ đọc',
          message: model.message,
          kind: MetaLiftStatusKind.warning,
          icon: Icons.lock_outline_rounded,
        ),
        const SizedBox(height: 16),
        for (final section in model.sections) ...[
          const SizedBox(height: 10),
          _ConfigurationUnavailableCard(
            title: section.title,
            subtitle: section.subtitle,
          ),
        ],
      ],
    );
  }
}

/// Mục cấu hình bị khóa cho tới khi có contract server tương ứng.
class _ConfigurationUnavailableCard extends StatelessWidget {
  const _ConfigurationUnavailableCard({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => MetaLiftCard(
    child: Row(
      children: [
        const Icon(Icons.tune_rounded, color: Color(0xFF8A5A00)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(color: Color(0xFF66666B), fontSize: 12),
              ),
            ],
          ),
        ),
        const Icon(Icons.lock_outline_rounded, size: 18),
      ],
    ),
  );
}
