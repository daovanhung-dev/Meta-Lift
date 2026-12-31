import 'dart:async';

import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/common/profile/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';

/// Màn Hồ sơ cá nhân & Hiển thị chuẩn Apple Settings.
///
/// Hiển thị thông tin tài khoản đã xác thực từ máy chủ và cung cấp bộ tùy chỉnh
/// cục bộ (Light/Dark/System + chất lượng Liquid Glass) lưu bằng SharedPreferences.
class CommonProfileScreen extends StatefulWidget {
  /// Tạo màn hồ sơ với controller phiên, endpoint vai trò và callback đăng xuất.
  const CommonProfileScreen({
    required this.controller,
    required this.endpointKey,
    required this.onLogout,
    super.key,
  });

  final CommonProfileController controller;
  final String endpointKey;
  final VoidCallback onLogout;

  @override
  State<CommonProfileScreen> createState() => _CommonProfileScreenState();
}

class _CommonProfileScreenState extends State<CommonProfileScreen> {
  Map<String, Object?> _profile = const {};
  String? _error;
  bool _loading = true;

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
    try {
      final result = await widget.controller.loadFeature(widget.endpointKey);
      if (!mounted) return;
      setState(() {
        _profile = WorkspaceData.asMap(result.data);
        _error = result.error;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;
    final designScope = MlDesignScope.maybeOf(context);
    final appearance = designScope?.settings ?? const MlAppearanceSettings();

    final displayName = WorkspaceData.firstValue(_profile, const [
      'displayName',
      'fullName',
      'username',
    ]);
    final roleRaw = WorkspaceData.firstValue(_profile, const ['role']);
    final phone = WorkspaceData.firstValue(_profile, const ['phone']);
    final username = WorkspaceData.firstValue(_profile, const ['username']);
    final scope = WorkspaceData.firstValue(_profile, const ['adminScope']);

    return MlPageScaffold(
      title: 'Hồ sơ & Hiển thị',
      subtitle: 'Tài khoản phiên hiện tại và tùy chọn giao diện trên thiết bị.',
      onRefresh: _load,
      children: [
        if (_loading)
          const MlLoadingState(
            label: 'Đang tải thông tin tài khoản…',
            skeletonCount: 1,
          )
        else if (_error != null && _profile.isEmpty)
          MlErrorState(message: _error!, onRetry: _load)
        else ...[
          MlCard(
            padding: const EdgeInsets.all(MlSpacing.lg),
            child: Row(
              children: [
                MlAvatar(
                  initials: MlAvatar.initialsFrom(
                    displayName.isEmpty ? 'Meta Lift' : displayName,
                  ),
                  size: 56,
                  backgroundColor: colors.elevatedHero,
                  foregroundColor: colors.gold,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName.isEmpty
                            ? 'Tài khoản Meta Lift'
                            : displayName,
                        style: theme.typography.title3Emphasized.copyWith(
                          color: colors.label,
                        ),
                      ),
                      const SizedBox(height: 5),
                      MlStatusBadge(
                        label: roleRaw.isEmpty
                            ? 'Đã xác thực'
                            : WorkspaceData.humanizeValue(roleRaw),
                        kind: MlStatusKind.info,
                        icon: Icons.verified_user_rounded,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: MlSpacing.lg),
          const MlSectionHeader('Thông tin tài khoản'),
          MlInsetGroup(
            dividerIndent: 16,
            children: [
              if (username.isNotEmpty)
                MlKeyValueRow(label: 'Tên đăng nhập', value: username),
              if (phone.isNotEmpty)
                MlKeyValueRow(
                  label: 'Số điện thoại',
                  value: phone,
                  tabular: true,
                ),
              if (roleRaw.isNotEmpty)
                MlKeyValueRow(
                  label: 'Vai trò',
                  value: WorkspaceData.humanizeValue(roleRaw),
                ),
              if (scope.isNotEmpty)
                MlKeyValueRow(
                  label: 'Phạm vi quản trị',
                  value: WorkspaceData.humanizeValue(scope),
                ),
            ],
          ),
          const SizedBox(height: MlSpacing.xl),
        ],
        const MlSectionHeader(
          'Hiển thị & Hiệu năng',
          subtitle: 'Lưu cục bộ trên thiết bị này, áp dụng ngay lập tức.',
        ),
        MlCard(
          padding: const EdgeInsets.all(MlSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Chế độ màu',
                style: theme.typography.subheadEmphasized.copyWith(
                  color: colors.label,
                ),
              ),
              const SizedBox(height: 8),
              MlSegmentedControl<ThemeMode>(
                options: const [
                  MlSegmentOption(value: ThemeMode.light, label: 'Sáng'),
                  MlSegmentOption(value: ThemeMode.dark, label: 'Tối'),
                  MlSegmentOption(value: ThemeMode.system, label: 'Tự động'),
                ],
                selected: appearance.themeMode,
                onChanged: (mode) => designScope?.onSettingsChanged(
                  appearance.copyWith(themeMode: mode),
                ),
              ),
              const SizedBox(height: MlSpacing.lg),
              Text(
                'Hiệu ứng Liquid Glass',
                style: theme.typography.subheadEmphasized.copyWith(
                  color: colors.label,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Chọn “Giảm kính” để tăng tối đa độ mượt và tiết kiệm pin trên máy cấu hình thấp.',
                style: theme.typography.caption1.copyWith(
                  color: colors.secondaryLabel,
                ),
              ),
              const SizedBox(height: 10),
              MlSegmentedControl<MlGlassQuality>(
                options: const [
                  MlSegmentOption(value: MlGlassQuality.auto, label: 'Tự động'),
                  MlSegmentOption(value: MlGlassQuality.full, label: 'Đầy đủ'),
                  MlSegmentOption(
                    value: MlGlassQuality.reducedTransparency,
                    label: 'Giảm kính',
                  ),
                ],
                selected: appearance.glassQuality,
                onChanged: (quality) => designScope?.onSettingsChanged(
                  appearance.copyWith(glassQuality: quality),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: MlSpacing.xl),
        const MlSectionHeader('Phiên làm việc'),
        MlInsetGroup(
          dividerIndent: 56,
          children: [
            MlListRow(
              title: 'Đăng xuất',
              subtitle: 'Xóa phiên đăng nhập trên thiết bị này',
              icon: Icons.logout_rounded,
              destructive: true,
              showChevron: false,
              onTap: () async {
                final confirmed = await showMlConfirmDialog(
                  context: context,
                  title: 'Đăng xuất?',
                  message: 'Bạn sẽ cần đăng nhập lại để tiếp tục truy cập không gian làm việc.',
                  confirmLabel: 'Đăng xuất',
                  destructive: true,
                );
                if (confirmed) widget.onLogout();
              },
            ),
          ],
        ),
      ],
    );
  }
}
