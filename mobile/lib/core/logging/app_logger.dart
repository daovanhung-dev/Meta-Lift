import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Safe structured logger that strips sensitive keys and attaches trace IDs.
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

  void info(
    String message, {
    String? traceId,
    Map<String, Object?> context = const <String, Object?>{},
  }) {
    _emit('INFO', message, traceId: traceId, context: context);
  }

  void warning(
    String message, {
    String? traceId,
    Map<String, Object?> context = const <String, Object?>{},
  }) {
    _emit('WARNING', message, traceId: traceId, context: context);
  }

  void error(
    String message, {
    String? traceId,
    Object? error,
    Map<String, Object?> context = const <String, Object?>{},
  }) {
    _emit('ERROR', message, traceId: traceId, error: error, context: context);
  }

  /// Returns a redacted copy of [context] safe for diagnostic logging.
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

final appLoggerProvider = Provider<AppLogger>((ref) {
  return const AppLogger();
});
