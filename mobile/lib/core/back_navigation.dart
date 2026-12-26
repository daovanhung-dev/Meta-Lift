import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Hành động được gọi khi Back bị chặn tại một route gốc.
typedef BlockedBackAction = FutureOr<void> Function(BuildContext context);

/// Hành động chuyển tab của workspace.
typedef WorkspaceBranchNavigator = void Function(
  int index, {
  required bool initialLocation,
});

/// Tạo PopScope có thể chạy hành động riêng khi route không thể pop.
class BackNavigationScope extends StatefulWidget {
  /// Bọc route và xử lý Back nếu [canPop] là false.
  const BackNavigationScope({
    required this.canPop,
    required this.onBlockedBack,
    required this.child,
    super.key,
  });

  /// Route hiện tại có thể pop theo navigator hay không.
  final bool canPop;

  /// Hành động chạy khi người dùng nhấn Back tại route gốc.
  final BlockedBackAction onBlockedBack;

  /// Nội dung route được bảo vệ.
  final Widget child;

  @override
  State<BackNavigationScope> createState() => _BackNavigationScopeState();
}

class _BackNavigationScopeState extends State<BackNavigationScope> {
  bool _handlingBack = false;

  @override
  Widget build(BuildContext context) => PopScope<void>(
    canPop: widget.canPop,
    onPopInvokedWithResult: (didPop, result) {
      if (didPop || widget.canPop || _handlingBack) return;
      unawaited(_runBlockedBack());
    },
    child: widget.child,
  );

  Future<void> _runBlockedBack() async {
    _handlingBack = true;
    try {
      await widget.onBlockedBack(context);
    } finally {
      _handlingBack = false;
    }
  }
}

/// Quản lý Back và lịch sử tab cho một StatefulNavigationShell.
class WorkspaceBackNavigation extends StatefulWidget {
  /// Tạo điều phối Back cho shell và các route gốc của từng branch.
  const WorkspaceBackNavigation({
    required this.currentIndex,
    required this.onGoBranch,
    required this.currentLocation,
    required this.branchRootPaths,
    required this.builder,
    this.homeBranchIndex = 0,
    super.key,
  }) : assert(branchRootPaths.length > 0),
       assert(homeBranchIndex >= 0),
       assert(homeBranchIndex < branchRootPaths.length);

  /// Tab hiện tại.
  final int currentIndex;

  /// Chuyển tab và tùy chọn reset tab đang mở.
  final WorkspaceBranchNavigator onGoBranch;

  /// Path hiện tại của route.
  final String currentLocation;

  /// Path gốc theo đúng thứ tự branch trong shell.
  final List<String> branchRootPaths;

  /// Dựng shell và nhận callback khi người dùng chọn tab.
  final Widget Function(BuildContext context, ValueChanged<int> onSelectBranch)
  builder;

  /// Chỉ số branch Home, mặc định là branch đầu tiên.
  final int homeBranchIndex;

  @override
  State<WorkspaceBackNavigation> createState() =>
      _WorkspaceBackNavigationState();
}

class _WorkspaceBackNavigationState extends State<WorkspaceBackNavigation> {
  final List<int> _branchHistory = [];
  late int _observedBranchIndex;

  @override
  void initState() {
    super.initState();
    _observedBranchIndex = widget.currentIndex;
  }

  @override
  void didUpdateWidget(covariant WorkspaceBackNavigation oldWidget) {
    super.didUpdateWidget(oldWidget);
    _observeBranchIndex(widget.currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = widget.currentIndex;
    final isAtBranchRoot =
        currentIndex < widget.branchRootPaths.length &&
        widget.currentLocation == widget.branchRootPaths[currentIndex];

    return BackNavigationScope(
      canPop: !isAtBranchRoot,
      onBlockedBack: _handleBackAtBranchRoot,
      child: widget.builder(context, _selectBranch),
    );
  }

  void _observeBranchIndex(int nextIndex) {
    if (nextIndex == _observedBranchIndex) return;
    _branchHistory.add(_observedBranchIndex);
    _observedBranchIndex = nextIndex;
  }

  void _selectBranch(int index) {
    final currentIndex = widget.currentIndex;
    _observeBranchIndex(currentIndex);
    if (index != currentIndex) _observeBranchIndex(index);
    widget.onGoBranch(index, initialLocation: index == currentIndex);
  }

  Future<void> _handleBackAtBranchRoot(BuildContext context) async {
    final currentIndex = widget.currentIndex;
    _observeBranchIndex(currentIndex);
    if (currentIndex == widget.homeBranchIndex) {
      await confirmApplicationExit(context);
      return;
    }

    final destinationIndex = _branchHistory.isEmpty
        ? widget.homeBranchIndex
        : _branchHistory.removeLast();
    _observedBranchIndex = destinationIndex;
    widget.onGoBranch(destinationIndex, initialLocation: false);
  }
}

/// Hiện xác nhận trước khi đóng ứng dụng ở route gốc.
Future<void> confirmApplicationExit(BuildContext context) async {
  final shouldExit = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Thoát ứng dụng?'),
      content: const Text('Bạn có chắc chắn muốn thoát ứng dụng không?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Ở lại'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Thoát'),
        ),
      ],
    ),
  );
  if (shouldExit == true) await SystemNavigator.pop();
}

/// Bọc route cấp cao và chỉ hỏi thoát khi route không có route trước.
Widget guardRootRouteBack(BuildContext context, Widget child) =>
    BackNavigationScope(
      canPop: Navigator.of(context).canPop(),
      onBlockedBack: confirmApplicationExit,
      child: child,
    );
