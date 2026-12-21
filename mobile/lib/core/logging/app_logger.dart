import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Ghi log có Trace ID và che các trường dữ liệu nhạy cảm được nhận diện.
class AppLogger {
  const AppLogger({this.name = 'metalift.mobile'});

  static const Set<String> _redactedKeys = <String>{
    'authorization',
    'accesstoken',
    'refreshtoken',
    'password',
    'secret',
    'otp',
    'downloadurl',
    'nationalid',
  };

  final String name;

  /// Ghi thông tin theo dõi luồng chạy thông thường của ứng dụng.
  void info(
    String message, {
    String? traceId,
    Map<String, Object?> context = const <String, Object?>{},
  }) {
    _emit('INFO', message, traceId: traceId, context: context);
  }

  /// Ghi cảnh báo khi request gặp lỗi mà app có thể xử lý.
  void warning(
    String message, {
    String? traceId,
    Map<String, Object?> context = const <String, Object?>{},
  }) {
    _emit('WARNING', message, traceId: traceId, context: context);
  }

  /// Ghi thông tin lỗi để hỗ trợ tìm nguyên nhân khi debug.
  void error(
    String message, {
    String? traceId,
    Object? error,
    Map<String, Object?> context = const <String, Object?>{},
  }) {
    _emit('ERROR', message, traceId: traceId, error: error, context: context);
  }

  /// Tạo bản sao context và che các giá trị token, mật khẩu, OTP đã nhận diện.
  Map<String, Object?> redactContext(Map<String, Object?> context) {
    final sanitized = <String, Object?>{};
    for (final entry in context.entries) {
      final normalizedKey = entry.key.toLowerCase().replaceAll('_', '');
      if (_redactedKeys.contains(normalizedKey)) {
        sanitized[entry.key] = '[REDACTED]';
      } else {
        sanitized[entry.key] = entry.value;
      }
    }
    return sanitized;
  }

  /// Ghép mức log, Trace ID và context rồi chuyển đến logger của Dart.
  void _emit(
    String level,
    String message, {
    String? traceId,
    Object? error,
    Map<String, Object?> context = const <String, Object?>{},
  }) {
    if (kReleaseMode && level == 'INFO') {
      return;
    }
    final sanitized = redactContext(context);
    final tracePrefix = traceId != null && traceId.isNotEmpty
        ? '[traceId=$traceId] '
        : '';
    final contextSuffix = sanitized.isEmpty ? '' : ' $sanitized';
    developer.log(
      '$level $tracePrefix$message$contextSuffix',
      name: name,
      error: error,
    );
  }
}

/// Cung cấp logger dùng chung cho các lớp xử lý request.
final appLoggerProvider = Provider<AppLogger>((ref) {
  return const AppLogger();
});
