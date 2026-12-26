import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metalift_mobile/modules/admin/lead_management/lead_potential_field.dart';

void main() {
  group('LeadPotentialField', () {
    test('recognizes only supported API values', () {
      expect(LeadPotentialField.isSupported('HOT'), isTrue);
      expect(LeadPotentialField.isSupported('HIGH'), isFalse);
      expect(LeadPotentialField.isSupported(''), isFalse);
      expect(LeadPotentialField.isSupported(null), isFalse);
    });

    testWidgets(
      'shows an unsupported imported value without crashing and can be corrected',
      (tester) async {
        var value = 'HIGH';
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) => LeadPotentialField(
                  value: value,
                  onChanged: (nextValue) => setState(() => value = nextValue),
                ),
              ),
            ),
          ),
        );

        expect(find.text('Không hỗ trợ: HIGH'), findsOneWidget);
        expect(
          find.text('Giá trị "HIGH" chưa được hỗ trợ. Hãy chọn mức khác.'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Không hỗ trợ: HIGH'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Rất tiềm năng').last);
        await tester.pumpAndSettle();

        expect(value, 'HOT');
        expect(
          find.text('Giá trị "HIGH" chưa được hỗ trợ. Hãy chọn mức khác.'),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('prompts for an empty value without crashing', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LeadPotentialField(value: '', onChanged: (_) {}),
          ),
        ),
      );

      expect(find.text('Chưa chọn mức tiềm năng'), findsOneWidget);
      expect(
        find.text('Chọn mức tiềm năng được hỗ trợ trước khi thêm Lead.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
