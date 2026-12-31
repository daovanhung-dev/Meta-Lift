import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metalift_mobile/design_system/design_system.dart';

void main() {
  Widget wrap(Widget child, {ThemeData? theme}) => MaterialApp(
    theme: theme ?? MlThemeFactory.light(),
    home: Scaffold(
      body: Padding(padding: const EdgeInsets.all(16), child: child),
    ),
  );

  testWidgets(
    'MlPickerField opens glass sheet, filters options, and selects value',
    (tester) async {
      String? selected;
      final options = [
        for (var i = 1; i <= 8; i++)
          MlPickerOption<String>(
            value: 'item_$i',
            label: 'Lựa chọn số $i',
            subtitle: 'Mô tả chi tiết $i',
          ),
      ];

      await tester.pumpWidget(
        wrap(
          StatefulBuilder(
            builder: (context, setState) => MlPickerField<String>(
              label: 'Hạng mục',
              value: selected,
              options: options,
              onChanged: (value) => setState(() => selected = value),
            ),
          ),
        ),
      );

      await tester.tap(find.byType(MlPickerField<String>));
      await tester.pumpAndSettle();

      expect(find.byType(MlSearchField), findsOneWidget);
      expect(find.text('Lựa chọn số 1'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'số 7');
      await tester.pumpAndSettle();

      expect(find.text('Lựa chọn số 7'), findsOneWidget);
      expect(find.text('Lựa chọn số 1'), findsNothing);

      await tester.tap(find.text('Lựa chọn số 7'));
      await tester.pumpAndSettle();

      expect(selected, 'item_7');
      expect(find.text('Lựa chọn số 7'), findsOneWidget);
    },
  );

  testWidgets(
    'MlMetricTile displays multi-line label without throwing in narrow width',
    (tester) async {
      await tester.pumpWidget(
        wrap(
          const SizedBox(
            width: 156,
            child: MlMetricTile(
              data: MlMetricData(
                label: 'Hợp đồng chờ duyệt',
                value: '12',
                icon: Icons.description_rounded,
              ),
            ),
          ),
          theme: MlThemeFactory.dark(),
        ),
      );

      expect(find.text('Hợp đồng chờ duyệt'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'MlIconChip tinted renders solid accent underneath specular sheen',
    (tester) async {
      await tester.pumpWidget(
        wrap(
          MlIconChip(
            icon: Icons.add_rounded,
            tooltip: 'Thêm mới',
            tinted: true,
            onPressed: () {},
          ),
        ),
      );

      final boxes = tester.widgetList<DecoratedBox>(find.byType(DecoratedBox));
      final hasAccentFill = boxes.any((box) {
        final dec = box.decoration;
        if (dec is BoxDecoration && dec.color != null) {
          return dec.color ==
              MlColorTokens.light.accent.withValues(alpha: 0.84);
        }
        return false;
      });
      expect(hasAccentFill, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  test('MlAppearanceSettings defaults to ThemeMode.light', () async {
    const defaults = MlAppearanceSettings();
    expect(defaults.themeMode, ThemeMode.light);

    const prefs = MlAppearancePreferences();
    final loaded = await prefs.load();
    expect(loaded.themeMode, ThemeMode.light);
  });
}
