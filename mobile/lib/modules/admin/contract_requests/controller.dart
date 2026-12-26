import 'package:metalift_mobile/modules/shared/role_feature_controller.dart';

/// Điều phối hàng chờ và quyết định hợp đồng của Admin.
class AdminContractRequestsController extends RoleFeatureController {
  /// Tạo controller dùng workflow API chung.
  AdminContractRequestsController({required super.api});

  /// Tải các yêu cầu đang chờ quyết định.
  Future<List<Map<String, Object?>>> loadPendingRequests() async => rows(
    await read(
      'admin.contract.requests',
      queryParameters: const {'status': 'PENDING', 'page': 1, 'pageSize': 100},
    ),
  );

  /// Lưu quyết định của Admin và lý do khi cần bổ sung hoặc từ chối.
  Future<void> decide({
    required String requestId,
    required String decision,
    String? reason,
  }) async {
    await submit(
      'admin.contract.request.decision',
      pathParameters: {'requestId': requestId},
      data: {
        'decision': decision,
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      },
    );
  }

  @override
  Set<String> get readEndpointKeys => const {'admin.contract.requests'};

  @override
  Set<String> get writeEndpointKeys => const {
    'admin.contract.request.decision',
  };
}
