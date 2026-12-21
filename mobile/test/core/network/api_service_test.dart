import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metalift_mobile/core/constants/api_constants.dart';
import 'package:metalift_mobile/core/constants/business_codes.dart';
import 'package:metalift_mobile/core/logging/app_logger.dart';
import 'package:metalift_mobile/core/network/api_exception.dart';
import 'package:metalift_mobile/core/network/api_service.dart';
import 'package:metalift_mobile/core/network/interceptors/request_headers_interceptor.dart';
import 'package:metalift_mobile/core/storage/token_storage.dart';
import 'package:mocktail/mocktail.dart';

class _MockTokenStorage extends Mock implements TokenStorage {}

class _FakeHttpClientAdapter implements HttpClientAdapter {
  _FakeHttpClientAdapter(this._responder);

  final ResponseBody Function(RequestOptions options) _responder;
  RequestOptions? lastOptions;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastOptions = options;
    return _responder(options);
  }
}

ResponseBody _jsonResponse(
  Map<String, Object?> payload, {
  int statusCode = 200,
  Map<String, List<String>> headers = const <String, List<String>>{},
}) {
  return ResponseBody.fromString(
    jsonEncode(payload),
    statusCode,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      ...headers,
    },
  );
}

void main() {
  late _MockTokenStorage tokenStorage;

  setUp(() {
    tokenStorage = _MockTokenStorage();
    when(() => tokenStorage.readAccessToken())
        .thenAnswer((_) async => 'jwt-token-123');
  });

  ApiService buildService(_FakeHttpClientAdapter adapter) {
    final dio = Dio(BaseOptions(baseUrl: 'https://api.metalift.example'))
      ..httpClientAdapter = adapter
      ..interceptors.add(RequestHeadersInterceptor(tokenStorage: tokenStorage));
    return ApiService(dio: dio, logger: const AppLogger());
  }

  group('ApiService', () {
    test(
      'GET attaches Accept, Authorization, X-Trace-Id and omits Content-Type',
      () async {
        final adapter = _FakeHttpClientAdapter(
          (RequestOptions options) => _jsonResponse(<String, Object?>{
            'success': true,
            'businessCode': BusinessCodes.success,
            'message': 'Ứng dụng đang hoạt động.',
            'data': <String, Object?>{'status': 'live'},
            'meta': <String, Object?>{},
            'traceId': 'tr_srv_001',
            'errors': <Object>[],
          }),
        );
        final client = buildService(adapter);

        final result = await client.get<Map<String, dynamic>>(
          ApiConstants.healthLivePath,
          dataParser: (Object? raw) => raw as Map<String, dynamic>,
        );

        expect(result.success, isTrue);
        expect(result.data?['status'], 'live');

        final sentHeaders = adapter.lastOptions!.headers;
        expect(
          sentHeaders[ApiConstants.acceptHeader],
          ApiConstants.acceptJsonValue,
        );
        expect(
          sentHeaders[ApiConstants.authorizationHeader],
          'Bearer jwt-token-123',
        );
        expect(sentHeaders[ApiConstants.traceIdHeader], isNotEmpty);
        expect(
          sentHeaders.containsKey(ApiConstants.idempotencyKeyHeader),
          isFalse,
        );
        expect(
          sentHeaders.containsKey(ApiConstants.contentTypeHeader),
          isFalse,
        );
      },
    );

    test('POST attaches Idempotency-Key and JSON Content-Type', () async {
      final adapter = _FakeHttpClientAdapter(
        (RequestOptions options) => _jsonResponse(<String, Object?>{
          'success': true,
          'businessCode': BusinessCodes.created,
          'message': 'Đã tạo bản ghi.',
          'data': <String, Object?>{'id': 'res_1'},
          'meta': <String, Object?>{},
          'traceId': 'tr_srv_002',
          'errors': <Object>[],
        }, statusCode: 201),
      );
      final client = buildService(adapter);

      final result = await client.post<Map<String, dynamic>>(
        '/api/v1/demo',
        data: <String, Object?>{'name': 'test'},
        dataParser: (Object? raw) => raw as Map<String, dynamic>,
      );

      expect(result.businessCode, BusinessCodes.created);
      final sentHeaders = adapter.lastOptions!.headers;
      expect(sentHeaders[ApiConstants.idempotencyKeyHeader], isNotEmpty);
      expect(
        sentHeaders[ApiConstants.contentTypeHeader],
        ApiConstants.contentTypeJsonValue,
      );
    });

    test(
      'maps HTTP 422 validation envelope into non-retryable ApiException',
      () async {
        final adapter = _FakeHttpClientAdapter(
          (RequestOptions options) => _jsonResponse(<String, Object?>{
            'success': false,
            'businessCode': BusinessCodes.requiredFieldMissing,
            'message': 'Thiếu một hoặc nhiều trường bắt buộc.',
            'data': null,
            'meta': <String, Object?>{},
            'traceId': 'tr_err_422',
            'errors': <Object>[
              <String, Object?>{
                'field': 'phone',
                'code': BusinessCodes.requiredFieldMissing,
                'message': 'Thiếu trường bắt buộc.',
              },
            ],
          }, statusCode: 422),
        );
        final client = buildService(adapter);

        await expectLater(
          () => client.post<Object?>('/api/v1/demo', data: <String, Object?>{}),
          throwsA(
            isA<ApiException>()
                .having((ApiException e) => e.statusCode, 'statusCode', 422)
                .having(
                  (ApiException e) => e.businessCode,
                  'businessCode',
                  BusinessCodes.requiredFieldMissing,
                )
                .having((ApiException e) => e.traceId, 'traceId', 'tr_err_422')
                .having(
                  (ApiException e) => e.isRetryable,
                  'isRetryable',
                  isFalse,
                )
                .having((ApiException e) => e.errors, 'errors', hasLength(1)),
          ),
        );
      },
    );

    test(
      'maps HTTP 503 with Retry-After into retryable ApiException',
      () async {
        final adapter = _FakeHttpClientAdapter(
          (RequestOptions options) => _jsonResponse(
            <String, Object?>{
              'success': false,
              'businessCode': BusinessCodes.systemUnavailable,
              'message': 'Hệ thống tạm thời chưa sẵn sàng.',
              'data': null,
              'meta': <String, Object?>{},
              'traceId': 'tr_err_503',
              'errors': <Object>[],
            },
            statusCode: 503,
            headers: <String, List<String>>{
              'Retry-After': <String>['30'],
            },
          ),
        );
        final client = buildService(adapter);

        await expectLater(
          () => client.get<Object?>(ApiConstants.healthReadyPath),
          throwsA(
            isA<ApiException>()
                .having((ApiException e) => e.statusCode, 'statusCode', 503)
                .having(
                  (ApiException e) => e.isRetryable,
                  'isRetryable',
                  isTrue,
                )
                .having(
                  (ApiException e) => e.retryAfterSeconds,
                  'retryAfter',
                  30,
                ),
          ),
        );
      },
    );
  });
}
