import 'package:metalift_mobile/modules/shared/role_workspace_controller.dart';
import 'package:metalift_mobile/modules/shared/workspace_feature_state.dart';

/// Controller nền giới hạn API theo ranh giới của một feature.
abstract class RoleFeatureController extends RoleWorkspaceController {
  /// Gắn API workflow chung và để module khai báo contract được phép gọi.
  RoleFeatureController({required super.api});

  /// Các endpoint feature được đọc.
  Set<String> get readEndpointKeys;

  /// Các endpoint feature được ghi.
  Set<String> get writeEndpointKeys => const {};

  /// Kiểm tra quyền sở hữu endpoint trước khi đọc response RAW.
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
