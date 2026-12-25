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
    });
  });
}
