import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metalift_mobile/design_system/design_system.dart';

double _contrastRatio(Color a, Color b) {
  final l1 = a.computeLuminance();
  final l2 = b.computeLuminance();
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('MlColorTokens contrast & Apple HIG compliance', () {
    for (final entry in <String, MlColorTokens>{
      'light': MlColorTokens.light,
      'dark': MlColorTokens.dark,
      'highContrastLight': MlColorTokens.highContrastLight,
      'highContrastDark': MlColorTokens.highContrastDark,
    }.entries) {
      test('${entry.key} meets >= 4.5:1 for primary/secondary labels & accent', () {
        final c = entry.value;
        expect(_contrastRatio(c.label, c.surface), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(c.label, c.ground), greaterThanOrEqualTo(4.5));
        expect(
          _contrastRatio(c.secondaryLabel, c.surface),
          greaterThanOrEqualTo(4.5),
        );
        expect(_contrastRatio(c.onAccent, c.accent), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(c.error, c.surface), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(c.success, c.surface), greaterThanOrEqualTo(4.5));
        // Ground và surface phải tách biệt rõ ràng trong cả Light và Dark mode.
        expect(c.ground, isNot(equals(c.surface)));
      });
    }

    test('dark mode separates near-black base from elevated charcoal', () {
      expect(MlColorTokens.dark.ground, isNot(equals(Colors.black)));
      expect(
        MlColorTokens.dark.surface.computeLuminance(),
        greaterThan(MlColorTokens.dark.ground.computeLuminance()),
      );
    });
  });

  group('MlTypography scale floors', () {
    test('enforces >= 11pt floor and Regular..Bold weights only', () {
      final t = MlTypography.fromColors(MlColorTokens.light);
      final styles = [
        t.largeTitle,
        t.title1,
        t.title2,
        t.title3,
        t.headline,
        t.body,
        t.callout,
        t.subhead,
        t.footnote,
        t.caption1,
        t.caption2,
      ];
      for (final s in styles) {
        expect(s.fontSize, greaterThanOrEqualTo(11));
        expect(s.fontWeight!.value, greaterThanOrEqualTo(400));
        expect(s.fontWeight!.value, lessThanOrEqualTo(700));
      }
    });
  });

  group('MlGlassSurface tiers & accessibility fallbacks', () {
    testWidgets(
      'falls back cleanly to opaque surface under reduced transparency',
      (tester) async {
        await tester.pumpWidget(
          MlDesignScope(
            settings: const MlAppearanceSettings(
              glassQuality: MlGlassQuality.reducedTransparency,
            ),
            capabilities: const MlGlassCapabilities.fallback(),
            onSettingsChanged: (_) {},
            child: MaterialApp(
              theme: MlThemeFactory.light(),
              home: const Scaffold(
                body: MlGlassSurface(child: Text('Glass Control')),
              ),
            ),
          ),
        );
        expect(find.text('Glass Control'), findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);
      },
    );

    testWidgets('uses BackdropFilter in blur tier when transparency allowed', (
      tester,
    ) async {
      await tester.pumpWidget(
        MlDesignScope(
          settings: const MlAppearanceSettings(
            glassQuality: MlGlassQuality.auto,
          ),
          capabilities: const MlGlassCapabilities.fallback(),
          onSettingsChanged: (_) {},
          child: MaterialApp(
            theme: MlThemeFactory.dark(),
            home: const Scaffold(
              body: MlGlassSurface(child: Text('Blur Glass')),
            ),
          ),
        ),
      );
      expect(find.text('Blur Glass'), findsOneWidget);
      expect(find.byType(BackdropFilter), findsOneWidget);
    });
  });

  group('Interactive components & tap target guarantees', () {
    testWidgets('MlIconChip meets 44x44pt Apple HIG hit target minimum', (
      tester,
    ) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: MlThemeFactory.light(),
          home: Scaffold(
            body: Center(
              child: MlIconChip(
                icon: Icons.add_rounded,
                tooltip: 'Thêm',
                onPressed: () => tapped = true,
              ),
            ),
          ),
        ),
      );
      final box = tester.getSize(find.byType(MlIconChip));
      expect(box.width, greaterThanOrEqualTo(44));
      expect(box.height, greaterThanOrEqualTo(44));
      await tester.tap(find.byType(MlIconChip));
      expect(tapped, isTrue);
    });

    testWidgets('MlStarRatingInput updates rating via tap', (tester) async {
      var rating = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: MlThemeFactory.light(),
          home: StatefulBuilder(
            builder: (context, setState) => Scaffold(
              body: MlStarRatingInput(
                rating: rating,
                onChanged: (value) => setState(() => rating = value),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.bySemanticsLabel('5 sao'));
      await tester.pump();
      expect(rating, 5);
      expect(find.text('5/5 • Rất hài lòng'), findsOneWidget);
    });

    testWidgets('MlSegmentedControl switches active selection', (tester) async {
      var selected = 'A';
      await tester.pumpWidget(
        MaterialApp(
          theme: MlThemeFactory.light(),
          home: StatefulBuilder(
            builder: (context, setState) => Scaffold(
              body: MlSegmentedControl<String>(
                options: const [
                  MlSegmentOption(value: 'A', label: 'Tất cả'),
                  MlSegmentOption(value: 'B', label: 'Chờ duyệt'),
                ],
                selected: selected,
                onChanged: (value) => setState(() => selected = value),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Chờ duyệt'));
      await tester.pumpAndSettle();
      expect(selected, 'B');
    });

    test('MlBanner blended container maintains >= 4.5:1 contrast in all 4 palettes', () {
      for (final c in const [
        MlColorTokens.light,
        MlColorTokens.dark,
        MlColorTokens.highContrastLight,
        MlColorTokens.highContrastDark,
      ]) {
        final isDark = c.brightness == Brightness.dark;
        final textColor = isDark
            ? c.label.withValues(alpha: 0.88)
            : c.secondaryLabel;
        for (final soft in [
          c.infoSoft,
          c.successSoft,
          c.warningSoft,
          c.errorSoft,
          c.goldSoft,
          c.neutralSoft,
        ]) {
          final bg = Color.alphaBlend(soft, c.surface);
          final resolvedText = Color.alphaBlend(textColor, bg);
          expect(_contrastRatio(resolvedText, bg), greaterThanOrEqualTo(4.5));
          expect(_contrastRatio(c.label, bg), greaterThanOrEqualTo(4.5));
        }
      }
    });

    testWidgets('MlAmbientGround fills entire viewport edge-to-edge', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: MlThemeFactory.dark(),
          home: const Scaffold(
            body: MlAmbientGround(child: Text('Short body')),
          ),
        ),
      );
      final groundSize = tester.getSize(find.byType(MlAmbientGround));
      final screenSize = tester.getSize(find.byType(Scaffold));
      expect(groundSize, equals(screenSize));
    });

    testWidgets('MlMotion collapses durations when disableAnimations is true', (
      tester,
    ) async {
      late Duration resolved;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Builder(
            builder: (context) {
              resolved = MlMotion.resolveDuration(context, MlMotion.normal);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(resolved, Duration.zero);
    });
  });
}
