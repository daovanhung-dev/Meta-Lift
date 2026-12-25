import 'package:metalift_mobile/modules/shared/role_workspace_controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_state.dart';

/// Controller nền giới hạn API theo ranh giới của một feature.
///
/// Controller con khai báo allowlist đọc/ghi. Mọi request đi qua lớp này trước
/// khi được chuyển tới [RoleWorkspaceController].
abstract class RoleFeatureController extends RoleWorkspaceController {
  /// Gắn API workflow chung và để module khai báo contract được phép gọi.
  RoleFeatureController({required super.api});

  /// Endpoint key mà feature được phép đọc; key ngoài tập sẽ bị từ chối.
  Set<String> get readEndpointKeys;

  /// Endpoint key được phép ghi; mặc định feature không có quyền ghi.
  Set<String> get writeEndpointKeys => const {};

  /// Kiểm tra quyền sở hữu endpoint trước khi đọc response RAW.
  ///
  /// Sau khi qua allowlist, envelope và lỗi mạng được xử lý ở lớp cha.
  @override
  Future<Object?> read(
    String endpointKey, {
    Map<String, String> pathParameters = const {},
    Map<String, Object?>? queryParameters,
  }) {
    if (!readEndpointKeys.contains(endpointKey)) {
      throw WorkspaceApiException(
        'Endpoint $endpointKey không thuộc feature này.',
      );
    }
    return super.read(
      endpointKey,
      pathParameters: pathParameters,
      queryParameters: queryParameters,
    );
  }

  /// Tải data đã unwrap thành state chuẩn hóa cho feature screen.
  ///
  /// Lỗi được trả trong [RoleFeatureState.error] để screen render cùng state.
  Future<RoleFeatureState> loadFeature(
    String endpointKey, {
    Map<String, String> pathParameters = const {},
    Map<String, Object?>? queryParameters,
  }) async {
    try {
      final data = await read(
        endpointKey,
        pathParameters: pathParameters,
        queryParameters: queryParameters,
      );
      return RoleFeatureState(data: data, records: rows(data));
    } catch (error) {
      return RoleFeatureState(error: error.toString());
    }
  }

  /// Kiểm tra contract feature trước khi gửi lệnh ghi.
  ///
  /// Chỉ endpoint trong [writeEndpointKeys] mới được gửi tới API chung.
  @override
  Future<Object?> submit(
    String endpointKey, {
    Map<String, String> pathParameters = const {},
    Map<String, Object?>? queryParameters,
    Object? data,
    bool idempotent = true,
  }) {
    if (!writeEndpointKeys.contains(endpointKey)) {
      throw WorkspaceApiException(
        'Endpoint $endpointKey không được phép ghi trong feature này.',
      );
    }
    return super.submit(
      endpointKey,
      pathParameters: pathParameters,
      queryParameters: queryParameters,
      data: data,
      idempotent: idempotent,
    );
  }
}
