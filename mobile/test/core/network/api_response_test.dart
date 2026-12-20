import 'package:flutter_test/flutter_test.dart';

import 'package:metalift_mobile/core/constants/business_codes.dart';
import 'package:metalift_mobile/core/network/api_response.dart';

void main() {
  group('ApiEnvelope', () {
    test('parses single resource response envelope', () {
      final json = <String, dynamic>{
        'success': true,
        'businessCode': BusinessCodes.success,
        'message': 'Thành công.',
        'data': <String, dynamic>{'status': 'live'},
        'meta': <String, dynamic>{},
        'traceId': 'tr_01J8K3',
        'errors': <Object>[],
      };

      final envelope = ApiEnvelope<String>.fromJson(
        json,
        (Object? raw) => (raw as Map<String, dynamic>)['status'] as String,
      );

      expect(envelope.success, isTrue);
      expect(envelope.businessCode, BusinessCodes.success);
      expect(envelope.data, 'live');
      expect(envelope.traceId, 'tr_01J8K3');
      expect(envelope.errors, isEmpty);
      expect(envelope.pagination, isNull);
    });

    test('parses paginated list response envelope including empty list', () {
      final json = <String, dynamic>{
        'success': true,
        'businessCode': BusinessCodes.success,
        'message': 'Không có bản ghi phù hợp.',
        'data': <Object>[],
        'meta': <String, dynamic>{
          'pagination': <String, dynamic>{
            'page': 1,
            'pageSize': 20,
            'total': 0,
            'totalPages': 0,
          },
        },
        'traceId': 'tr_01J8K5',
        'errors': <Object>[],
      };

      final envelope = ApiEnvelope<List<Object?>>.fromJson(
        json,
        (Object? raw) => (raw as List<Object?>).toList(),
      );

      expect(envelope.success, isTrue);
      expect(envelope.data, isEmpty);
      expect(envelope.pagination, isNotNull);
      expect(envelope.pagination!.page, 1);
      expect(envelope.pagination!.pageSize, 20);
      expect(envelope.pagination!.total, 0);
      expect(envelope.pagination!.totalPages, 0);
    });

    test('parses field errors array on validation failure', () {
      final json = <String, dynamic>{
        'success': false,
        'businessCode': BusinessCodes.invalidField,
        'message': 'Một hoặc nhiều trường không hợp lệ.',
        'data': null,
        'meta': <String, dynamic>{},
        'traceId': 'tr_01J8K9',
        'errors': <Map<String, dynamic>>[
          <String, dynamic>{
            'field': 'technicianId',
            'code': 'ML-ASSIGN-102',
            'message': 'Tài khoản được chọn không có vai trò Kỹ thuật.',
          },
          <String, dynamic>{
            'field': 'reason',
            'code': BusinessCodes.requiredFieldMissing,
            'message': 'Trường này bắt buộc khi đổi kỹ thuật.',
          },
        ],
      };

      final envelope = ApiEnvelope<Object?>.fromJson(json, null);

      expect(envelope.success, isFalse);
      expect(envelope.businessCode, BusinessCodes.invalidField);
      expect(envelope.data, isNull);
      expect(envelope.errors, hasLength(2));
      expect(envelope.errors[0].field, 'technicianId');
      expect(envelope.errors[0].code, 'ML-ASSIGN-102');
      expect(envelope.errors[1].field, 'reason');
      expect(envelope.errors[1].code, BusinessCodes.requiredFieldMissing);
    });
  });
}
