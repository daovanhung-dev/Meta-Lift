import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metalift_mobile/modules/shared/feature_catalog_screen.dart';

void main() {
  test('catalog groups expose only the selected role', () {
    expect(
      RoleFeatureCatalog.groups.keys,
      containsAll(['Admin', 'Sale', 'Kỹ thuật', 'Khách hàng']),
    );
    expect(
      RoleFeatureCatalog.groups['Admin']!.values.expand((items) => items),
      contains(
        predicate<RoleFeatureCatalogItem>(
          (item) => item.title == 'Trợ lý AI' && item.location == '/admin/ai',
        ),
      ),
    );
    expect(
      RoleFeatureCatalog.groups['Sale']!.values.expand((items) => items),
      contains(
        predicate<RoleFeatureCatalogItem>(
          (item) =>
              item.title == 'Tạo khách hàng tiềm năng' &&
              item.location == '/sale/customers/new',
        ),
      ),
    );
  });

  testWidgets('renders role-specific available and unavailable features', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: RoleFeatureCatalogScreen(role: 'Kỹ thuật')),
    );

    expect(find.text('Lịch trình và nhắc lịch'), findsOneWidget);
    expect(find.text('Tạo khách hàng tiềm năng'), findsNothing);
    final engineerItems = RoleFeatureCatalog.groups['Kỹ thuật']!
        .values
        .expand((items) => items);
    expect(
      engineerItems.where((item) => item.status == 'Chưa hỗ trợ').length,
      2,
    );
    expect(
      engineerItems
          .where((item) => item.title == 'Nhắc lịch ba ngày liên tiếp')
          .single
          .location,
      isNull,
    );
  });
}
