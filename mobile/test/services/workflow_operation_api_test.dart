import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/core/service_api.dart';
import 'package:metalift_mobile/services/metalift_backend/workflow_operation_api.dart';

void main() {
  test(
    'resolves camelCase workflow parameters to backend path names',
    () async {
      final adapter = _RecordingAdapter();
      final client = Dio(BaseOptions(baseUrl: 'https://metalift.s2w.click'))
        ..httpClientAdapter = adapter;
      final serviceApi = ServiceApi(
        setting: Setting(environment: _validEnvironment()),
        clients: {'metalift': client},
      );
      final operation = WorkflowOperationApi(
        serviceApi: serviceApi,
        path: '/api/v1/sites/{site_id}/workflow/forms/{form_code}',
        method: 'PUT',
      );

      await operation.call(
        pathParameters: {'siteId': 'site-123', 'formCode': 'BM-01'},
        data: const {'submit': true},
      );

      expect(
        adapter.requests.single.uri.path,
        '/api/v1/sites/site-123/workflow/forms/BM-01',
      );
      serviceApi.close();
    },
  );
}

class _RecordingAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode({'success': true}),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, String> _validEnvironment() => {
  'APP_ENV': 'test',
  'API_BASE_URL': 'https://metalift.s2w.click',
  'CONNECT_TIMEOUT_MS': '2500',
  'RECEIVE_TIMEOUT_MS': '4000',
};
