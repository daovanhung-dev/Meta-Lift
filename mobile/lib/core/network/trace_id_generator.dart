import 'package:uuid/uuid.dart';

/// Sinh các ID duy nhất cho việc theo dõi request và nhận diện thao tác ghi lặp.
class TraceIdGenerator {
  const TraceIdGenerator({Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final Uuid _uuid;

  /// Sinh Trace ID để đối chiếu một request giữa app và log backend.
  String nextTraceId() => _uuid.v4();

  /// Sinh Idempotency Key dùng khi gửi một thao tác ghi dữ liệu mới.
  String nextIdempotencyKey() => _uuid.v4();
}
