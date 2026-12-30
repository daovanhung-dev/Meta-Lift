import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Tuần tự hóa refresh cookie giữa các tab trong cùng origin.
Future<String?> withWebAuthLock(Future<String?> Function() operation) async {
  final result = await web.window.navigator.locks
      .request(
        'metalift-auth-refresh',
        ((web.Lock? _) async {
          final token = await operation();
          return token?.toJS;
        }).toJS,
      )
      .toDart;
  return result?.dartify() as String?;
}
