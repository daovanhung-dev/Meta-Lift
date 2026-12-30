import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metalift_mobile/core/config.dart';
import 'package:metalift_mobile/core/service_api.dart';

void main() {
  group('ServiceApi', () {
    test(
      'routes all HTTP methods through the selected server client',
      () async {
        final adapter = _RecordingAdapter();
        final client = Dio(BaseOptions(baseUrl: 'https://metalift.s2w.click'))
          ..httpClientAdapter = adapter;
        final api = ServiceApi(
          setting: Setting(environment: _validEnvironment()),
          clients: {'metalift': client},
        );

        final getResult = await api.get(
          server: 'metalift',
          path: '/api/v1/projects',
          queryParameters: {'page': 2},
          headers: {'X-Trace-Id': 'test-trace'},
        );
        final postResult = await api.post(
          server: 'metalift',
          path: '/api/v1/projects',
          data: {'name': 'Project A'},
        );
        await api.put(
          server: 'metalift',
          path: '/api/v1/projects/project-1',
          data: {'name': 'Project B'},
        );
        await api.patch(
          server: 'metalift',
          path: '/api/v1/projects/project-1',
          data: {'name': 'Project C'},
        );
        await api.delete(
          server: 'metalift',
          path: '/api/v1/projects/project-1',
        );

        expect(getResult, {'ok': true});
        expect(postResult, {'ok': true});
        expect(adapter.requests.map((request) => request.method), [
          'GET',
          'POST',
          'PUT',
          'PATCH',
          'DELETE',
        ]);
        expect(adapter.requests.first.uri.host, 'metalift.s2w.click');
        expect(adapter.requests.first.uri.queryParameters['page'], '2');
        expect(adapter.requests.first.headers['X-Trace-Id'], 'test-trace');
        expect(adapter.requests[1].data, {'name': 'Project A'});

        api.close();
      },
    );

    test('rejects an alias that has no configured client', () async {
      final api = ServiceApi(
        setting: Setting(environment: _validEnvironment()),
        clients: {},
      );

      await expectLater(
        api.get(server: 'unknown', path: '/health/live'),
        throwsArgumentError,
      );
    });

    test('keeps Dio HTTP errors available to the caller', () async {
      final client = Dio(BaseOptions(baseUrl: 'https://metalift.s2w.click'))
        ..httpClientAdapter = _RecordingAdapter(statusCode: 503);
      final api = ServiceApi(
        setting: Setting(environment: _validEnvironment()),
        clients: {'metalift': client},
      );

      await expectLater(
        api.get(server: 'metalift', path: '/health/ready'),
        throwsA(isA<DioException>()),
      );
      api.close();
    });

    test(
      'attaches the access token and retries once after token refresh',
      () async {
        final adapter = _RefreshAdapter();
        final client = Dio(BaseOptions(baseUrl: 'https://metalift.s2w.click'))
          ..httpClientAdapter = adapter;
        final session = _FakeAuthTokenSession();
        final api = ServiceApi(
          setting: Setting(environment: _validEnvironment()),
          authSession: session,
          clients: {'metalift': client},
        );

        final response = await api.get(
          server: 'metalift',
          path: '/api/v1/admin/session',
        );

        expect(response, {'success': true});
        expect(adapter.requests, hasLength(2));
        expect(adapter.requests[0].headers['Authorization'], 'Bearer expired');
        expect(adapter.requests[1].headers['Authorization'], 'Bearer renewed');
        expect(session.refreshCalls, 1);
        expect(session.expiredNotifications, 0);
        api.close();
      },
    );

    test(
      'notifies session expiry when 401 refresh returns null (X-06)',
      () async {
        final adapter = _RefreshAdapter();
        final client = Dio(BaseOptions(baseUrl: 'https://metalift.s2w.click'))
          ..httpClientAdapter = adapter;
        final session = _FakeAuthTokenSession(refreshResult: null);
        final api = ServiceApi(
          setting: Setting(environment: _validEnvironment()),
          authSession: session,
          clients: {'metalift': client},
        );

        await expectLater(
          api.get(server: 'metalift', path: '/api/v1/admin/session'),
          throwsA(isA<DioException>()),
        );
        expect(session.refreshCalls, 1);
        expect(session.expiredNotifications, 1);
        api.close();
      },
    );
  });
}

class _RecordingAdapter implements HttpClientAdapter {
  _RecordingAdapter({this.statusCode = 200});

  final int statusCode;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode({'ok': true}),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _RefreshAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final isExpiredRequest = requests.length == 1;
    return ResponseBody.fromString(
      jsonEncode(
        isExpiredRequest
            ? {'success': false, 'message': 'Phiên hết hạn.'}
            : {'success': true},
      ),
      isExpiredRequest ? 401 : 200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _FakeAuthTokenSession implements AuthTokenSession {
  _FakeAuthTokenSession({this.refreshResult = 'renewed'});

  final String? refreshResult;
  int refreshCalls = 0;
  int expiredNotifications = 0;

  @override
  Future<String?> currentAccessToken() async =>
      refreshCalls == 0 ? 'expired' : refreshResult;

  @override
  Future<String?> refreshAccessToken() async {
    refreshCalls++;
    return refreshResult;
  }

  @override
  void notifySessionExpired() {
    expiredNotifications++;
  }
}

Map<String, String> _validEnvironment() {
  return {
    'APP_ENV': 'test',
    'API_BASE_URL': 'https://metalift.s2w.click',
    'CONNECT_TIMEOUT_MS': '2500',
    'RECEIVE_TIMEOUT_MS': '4000',
  };
}
