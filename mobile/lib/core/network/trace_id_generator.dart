import 'package:uuid/uuid.dart';

/// Generates correlation and idempotency identifiers accepted by Meta Lift APIs.
class TraceIdGenerator {
  const TraceIdGenerator({Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final Uuid _uuid;

  /// Generates a UUID v4 string matching `[A-Za-z0-9._-]{1,128}`.
  String nextTraceId() => _uuid.v4();

  /// Generates a unique UUID v4 idempotency key for write commands.
  String nextIdempotencyKey() => _uuid.v4();
}
