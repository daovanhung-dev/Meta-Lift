import 'package:flutter_test/flutter_test.dart';
import 'package:metalift_mobile/modules/shared/workspace_data.dart';

void main() {
  group('Workspace display labels', () {
    test('translates sale metrics and customer age into Vietnamese', () {
      expect(WorkspaceData.labelFor('age'), 'Tuổi');
      expect(
        WorkspaceData.labelFor('pendingContractRequests'),
        'Hợp đồng chờ duyệt',
      );
      expect(
        WorkspaceData.labelFor('needsInfoContractRequests'),
        'Hợp đồng cần bổ sung',
      );
      expect(
        WorkspaceData.labelFor('upcomingSigningRecords'),
        'Lịch ký sắp tới',
      );
      expect(
        WorkspaceData.labelFor('openHandoverSupports'),
        'Bàn giao cần xử lý',
      );
      expect(
        WorkspaceData.labelFor('activeAssignmentCount'),
        'Công trình đang phụ trách',
      );
      expect(
        WorkspaceData.labelFor('constructionReportsRequired'),
        'Báo cáo OH cần thực hiện',
      );
      expect(
        WorkspaceData.labelFor('incompleteMilestones'),
        'Mốc chưa hoàn tất',
      );
    });

    test('translates contract and customer identity fields', () {
      expect(WorkspaceData.labelFor('recordId'), 'Mã lịch ký');
      expect(WorkspaceData.labelFor('requestId'), 'Mã yêu cầu');
      expect(WorkspaceData.labelFor('submittedAt'), 'Ngày gửi');
      expect(WorkspaceData.labelFor('signedAt'), 'Thời điểm ký');
      expect(WorkspaceData.labelFor('nationalIdMasked'), 'CCCD (đã ẩn)');
      expect(WorkspaceData.humanizeValue('INITIAL_SURVEY'), 'Khảo sát ban đầu');
      expect(WorkspaceData.humanizeValue('CONFIRMED'), 'Đã xác nhận');
      expect(WorkspaceData.humanizeValue('PIT'), 'Kiểm tra hố PIT');
      expect(
        WorkspaceData.humanizeValue('VISIT_SCHEDULED'),
        'Lịch công trình mới',
      );
      expect(
        WorkspaceData.humanizeValue('PROJECT_ASSIGNED'),
        'Phân công công trình',
      );
      expect(WorkspaceData.humanizeValue('GLOBAL'), 'Toàn hệ thống');
      expect(WorkspaceData.labelFor('adminScope'), 'Phạm vi quản trị');
      expect(
        WorkspaceData.humanizeValue('2026-12-27T03:00:00+00:00'),
        '27/12/2026 • 10:00',
      );
      expect(
        WorkspaceData.visibleScalarFields(<String, Object?>{
          'technicianId': 'internal-id',
          'projectName': 'QA Project',
        }),
        {'projectName': 'QA Project'},
      );
    });

    test('translates AI care insight fields and sentiment', () {
      expect(WorkspaceData.labelFor('approachAdvice'), 'Gợi ý tiếp cận');
      expect(WorkspaceData.labelFor('analyzedAt'), 'Thời điểm phân tích');
      expect(WorkspaceData.labelFor('lastConversationAt'), 'Liên hệ gần nhất');
      expect(WorkspaceData.labelFor('lastActivityAt'), 'Hoạt động gần nhất');
      expect(WorkspaceData.humanizeValue('NEUTRAL'), 'Trung lập');
    });

    test('does not treat nested detail arrays as top-level record lists', () {
      expect(
        WorkspaceData.hasRecordList(<String, Object?>{
          'changeRequests': <Object?>[],
        }),
        isFalse,
      );
      expect(
        WorkspaceData.hasRecordList(<String, Object?>{'items': <Object?>[]}),
        isTrue,
      );
      expect(WorkspaceData.hasRecordList(<Object?>[]), isTrue);
    });
  });
}
