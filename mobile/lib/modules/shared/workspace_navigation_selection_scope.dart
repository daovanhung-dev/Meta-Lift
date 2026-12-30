import 'package:flutter/widgets.dart';

/// Chia sẻ tab đang mở với các màn được giữ sống trong navigation shell.
class WorkspaceNavigationSelectionScope extends InheritedWidget {
  /// Tạo scope cho các route đang nằm trong role workspace shell.
  const WorkspaceNavigationSelectionScope({
    required this.selectedBranch,
    required super.child,
    super.key,
  });

  /// Tab role hiện được người dùng chọn.
  final int selectedBranch;

  /// Đọc tab đang chọn và đăng ký nhận thay đổi nếu scope tồn tại.
  static int? maybeSelectedBranchOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<WorkspaceNavigationSelectionScope>()
      ?.selectedBranch;

  @override
  bool updateShouldNotify(WorkspaceNavigationSelectionScope oldWidget) =>
      selectedBranch != oldWidget.selectedBranch;
}
