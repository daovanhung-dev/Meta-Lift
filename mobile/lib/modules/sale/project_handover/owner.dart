import 'package:flutter/material.dart';
import 'package:metalift_mobile/design_system/design_system.dart';
import 'package:metalift_mobile/modules/sale/project_handover/controller.dart';
import 'package:metalift_mobile/modules/sale/project_handover/model.dart';

/// Màn chốt thông tin chủ nhà, tạo tài khoản khách hàng và gửi xác nhận địa chỉ.
class SaleOwnerScreen extends StatefulWidget {
  const SaleOwnerScreen({required this.controller, super.key});

  final SaleProjectHandoverController controller;

  @override
  State<SaleOwnerScreen> createState() => _OwnerState();
}

class _OwnerState extends State<SaleOwnerScreen> {
  final name = TextEditingController();
  final address = TextEditingController();
  final floors = TextEditingController();
  Map<String, Object?>? selected;
  String? message;
  bool isError = false;
  String? username;
  bool busy = false;
  late Future<SaleProjectHandoverModel> projects = widget.controller
      .loadFeature(
        'sale.projects',
        queryParameters: const {'stage': 'HANDOVER', 'pageSize': 100},
      );

  @override
  void dispose() {
    name.dispose();
    address.dispose();
    floors.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final count = int.tryParse(floors.text.trim());
    if (count == null ||
        count < 1 ||
        count > 100 ||
        name.text.trim().isEmpty ||
        address.text.trim().isEmpty) {
      setState(() {
        message = 'Nhập họ tên, địa chỉ và số tầng từ 1 đến 100.';
        isError = true;
      });
      return;
    }
    setState(() {
      busy = true;
      message = null;
      isError = false;
    });
    final result = await widget.controller.submitModel(
      'sale.owner',
      pathParameters: {'projectId': selected!['projectId'].toString()},
      data: {
        'fullName': name.text.trim(),
        'address': address.text.trim(),
        'floorCount': count,
      },
    );
    if (mounted) {
      setState(() {
        busy = false;
        isError = result.error != null;
        message = result.error ?? 'Đã gửi địa chỉ để khách hàng xác nhận.';
        if (result.error == null) {
          username = (result.data as Map)['username'] as String?;
          selected = null;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.ml;
    final colors = theme.colors;

    return MlPageScaffold(
      title: 'Thông tin chủ nhà',
      subtitle: 'Tạo tài khoản khách hàng và chốt địa chỉ lắp đặt công trình.',
      children: [
        if (selected == null && username == null)
          FutureBuilder<SaleProjectHandoverModel>(
            future: projects,
            builder: (context, snapshot) {
              final result = snapshot.data;
              if (result == null) {
                return const MlLoadingState(
                  label: 'Đang tải danh sách hồ sơ bàn giao…',
                );
              }
              final rows = result.records
                  .where(
                    (r) =>
                        r['addressStatus'] == 'PENDING' ||
                        r['addressStatus'] == 'CHANGES_REQUESTED',
                  )
                  .toList();
              if (rows.isEmpty) {
                return MlEmptyState(
                  title: 'Không có hồ sơ chờ chốt địa chỉ',
                  message:
                      result.error ??
                      'Các dự án mới ký hợp đồng cần xác nhận địa chỉ sẽ hiển thị tại đây.',
                  icon: Icons.home_work_outlined,
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MlSectionHeader(
                    'Chọn dự án cần xác nhận',
                    trailingText: '${rows.length} hồ sơ',
                  ),
                  MlInsetGroup(
                    children: [
                      for (final row in rows)
                        MlListRow(
                          title: (row['ownerName'] ?? 'Chủ nhà').toString(),
                          subtitle: (row['address'] ?? '').toString(),
                          leading: MlAvatar(
                            initials: MlAvatar.initialsFrom(
                              (row['ownerName'] ?? 'KH').toString(),
                            ),
                            size: 38,
                          ),
                          trailing: MlStatusBadge(
                            label: row['addressStatus'] == 'CHANGES_REQUESTED'
                                ? 'Cần sửa'
                                : 'Chờ chốt',
                            kind: row['addressStatus'] == 'CHANGES_REQUESTED'
                                ? MlStatusKind.warning
                                : MlStatusKind.info,
                          ),
                          onTap: () {
                            setState(() {
                              selected = row;
                              name.text = (row['ownerName'] ?? '').toString();
                              address.text = (row['address'] ?? '').toString();
                              message = null;
                            });
                          },
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        if (selected != null) ...[
          if (selected!['addressNote'] != null) ...[
            MlBanner(
              title: 'Ghi chú đề nghị chỉnh sửa từ khách',
              message: '${selected!['addressNote']}',
              kind: MlStatusKind.warning,
            ),
            const SizedBox(height: MlSpacing.md),
          ],
          MlCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MlTextField(controller: name, label: 'Họ tên chủ nhà *'),
                const SizedBox(height: MlSpacing.md),
                MlTextField(controller: address, label: 'Địa chỉ công trình *'),
                const SizedBox(height: MlSpacing.md),
                MlTextField(
                  controller: floors,
                  label: 'Số tầng *',
                  hint: 'Từ 1 đến 100',
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: MlSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: MlButton(
                        label: 'Chọn lại',
                        variant: MlButtonVariant.secondary,
                        onPressed: busy
                            ? null
                            : () => setState(() => selected = null),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: MlButton(
                        label: 'Lưu và gửi xác nhận',
                        icon: Icons.check_rounded,
                        isBusy: busy,
                        onPressed: save,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
        if (message != null) ...[
          const SizedBox(height: MlSpacing.md),
          MlBanner(
            message: message!,
            kind: isError ? MlStatusKind.error : MlStatusKind.success,
          ),
        ],
        if (username != null) ...[
          const SizedBox(height: MlSpacing.md),
          MlCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Thông tin bàn giao cho khách hàng',
                  style: theme.typography.headline.copyWith(
                    color: colors.label,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Gửi riêng cho khách tên đăng nhập và mật khẩu khởi tạo bên dưới. Hệ thống sẽ yêu cầu đổi mật khẩu ngay lần đầu đăng nhập.',
                  style: theme.typography.footnote.copyWith(
                    color: colors.secondaryLabel,
                  ),
                ),
                const SizedBox(height: MlSpacing.md),
                MlInsetGroup(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Text(
                            'Tên đăng nhập',
                            style: theme.typography.footnote.copyWith(
                              color: colors.secondaryLabel,
                            ),
                          ),
                          const Spacer(),
                          SelectableText(
                            username!,
                            style: theme.typography.mono.copyWith(
                              color: colors.accent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Text(
                            'Mật khẩu mặc định',
                            style: theme.typography.footnote.copyWith(
                              color: colors.secondaryLabel,
                            ),
                          ),
                          const Spacer(),
                          SelectableText(
                            '1234567890',
                            style: theme.typography.mono.copyWith(
                              color: colors.label,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
