import 'package:flutter/material.dart';
import 'package:metalift_mobile/modules/customer/engineer_contact/controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_screen.dart';

/// Thông tin kỹ thuật hiện hành lấy từ assignment ACTIVE.
class CustomerEngineerContactScreen extends StatelessWidget {
  const CustomerEngineerContactScreen({
    required this.controller,
    this.projectId,
    required this.onOpenProject,
    required this.onCall,
    required this.onChat,
    super.key,
  });
  final CustomerEngineerContactController controller;
  final String? projectId;
  final ValueChanged<String> onOpenProject;
  final VoidCallback onCall;
  final VoidCallback onChat;

  @override
  Widget build(BuildContext context) => RoleFeatureScreen(
    controller: controller,
    title: 'Liên hệ kỹ thuật',
    subtitle: 'Chỉ hiện người có phân công đang hiệu lực.',
    screenId: 'G03',
    endpointKey: projectId == null
        ? 'guest.projects'
        : 'guest.project.technician',
    pathParameters: projectId == null ? const {} : {'projectId': projectId!},
    emptyTitle: projectId == null ? 'Chọn dự án' : 'Chưa có kỹ thuật phụ trách',
    emptyMessage: projectId == null
        ? 'Mở một dự án đã liên kết để xem thông tin liên hệ.'
        : 'Kỹ thuật sẽ xuất hiện sau khi có phân công ACTIVE.',
    unavailableMessage: projectId == null ? null : 'Guest API chỉ đọc thông tin Kỹ thuật đang ACTIVE; chưa có API xác nhận kết nối, báo chưa liên hệ được hoặc yêu cầu Sale hỗ trợ.',
    onOpenRecord: projectId == null
        ? (row) {
            final id = WorkspaceData.idFrom(row, 'projectId');
            if (id.isNotEmpty) onOpenProject(id);
          }
        : null,
    stickyFooter: projectId == null
        ? null
        : SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: onCall,
                      icon: const Icon(Icons.call_outlined),
                      label: const Text('Gọi kỹ thuật'),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF18181A),
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onChat,
                      icon: const Icon(Icons.chat_bubble_outline_rounded),
                      label: const Text('Nhắn tin'),
                    ),
                  ),
                ],
              ),
            ),
          ),
  );
}

/// Danh sách bảo trì khách hàng có quyền đọc; chưa có endpoint bảo trì Guest.
