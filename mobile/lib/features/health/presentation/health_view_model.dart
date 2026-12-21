import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metalift_mobile/core/constants/business_codes.dart';
import 'package:metalift_mobile/core/network/api_exception.dart';
import 'package:metalift_mobile/features/health/data/health_model.dart';
import 'package:metalift_mobile/features/health/data/health_repository.dart';

/// Trạng thái để màn hình hiển thị tiến trình, kết quả và lỗi kiểm tra server.
class HealthState {
  const HealthState({this.isChecking = false, this.result, this.error});

  final bool isChecking;
  final HealthCheckResult? result;
  final ApiException? error;
}

/// Điều phối việc kiểm tra server giữa View và HealthRepository.
class HealthViewModel extends Notifier<HealthState> {
  /// Trạng thái mặc định khi mở màn hình.
  @override
  HealthState build() => const HealthState();

  /// Gọi API health và cập nhật state để View tự hiển thị kết quả.
  Future<void> check({bool readiness = false}) async {
    // Chặn thao tác bấm liên tục khi request trước chưa trả kết quả.
    if (state.isChecking) {
      return;
    }

    // Hiển thị loading và giữ kết quả gần nhất trong lúc chờ server.
    state = HealthState(isChecking: true, result: state.result);

    HealthState nextState;
    try {
      // Gọi repository và nhận model kết quả từ API.
      final repository = ref.read(healthRepositoryProvider);
      final result = await repository.check(readiness: readiness);
      nextState = HealthState(result: result);
    } on ApiException catch (error) {
      // Chuẩn hóa trạng thái lỗi để UI hiển thị thông báo và dừng loading.
      nextState = HealthState(error: error);
    } catch (_) {
      // Xử lý lỗi ngoài dự kiến để màn hình không bị kẹt ở trạng thái loading.
      nextState = const HealthState(
        error: ApiException(
          businessCode: BusinessCodes.systemError,
          message: 'Không thể kiểm tra trạng thái máy chủ.',
        ),
      );
    }

    // View có thể đã đóng trong lúc chờ API, chỉ cập nhật nếu provider còn sống.
    if (ref.mounted) {
      state = nextState;
    }
  }
}

/// ViewModel riêng của màn hình kiểm tra hệ thống.
final healthViewModelProvider =
    NotifierProvider.autoDispose<HealthViewModel, HealthState>(
      HealthViewModel.new,
    );

/// Dùng cùng logic kiểm tra nhưng giữ state riêng cho màn hình đăng nhập.
final loginHealthViewModelProvider =
    NotifierProvider.autoDispose<HealthViewModel, HealthState>(
      HealthViewModel.new,
    );
