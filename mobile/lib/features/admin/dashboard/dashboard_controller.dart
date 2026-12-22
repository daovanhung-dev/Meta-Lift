import 'package:flutter/foundation.dart';
import 'package:metalift_mobile/features/admin/dashboard/dashboard_model.dart';

/// Controller quản lý dữ liệu và trạng thái của màn Tổng quan Admin.
class DashboardController extends ChangeNotifier {
  DashboardController({this.data = DashboardModel.preview});

  final DashboardModel data;
  bool showAiSuggestion = true;

  /// Ẩn đề xuất AI trên giao diện xem trước.
  void dismissAiSuggestion() {
    showAiSuggestion = false;
    notifyListeners();
  }

  /// Khôi phục đề xuất AI vừa ẩn trong phiên xem trước.
  void restoreAiSuggestion() {
    showAiSuggestion = true;
    notifyListeners();
  }
}
