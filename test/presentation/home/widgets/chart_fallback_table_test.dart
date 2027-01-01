/// Widget tests — `ChartFallbackTable` (§2.1 · Φάση 5 Βήμα 4 · v6).
///
/// Dumb widget (έτοιμα slices): γραμμές dot + label + €/% · 320px +
/// textScaler 2.0 (χωρίς overflow) · dark V12 · κενή λίστα → άδειο Column.
/// Pattern `theme_mode_selector_test` (pump helper + 3 μεγέθη + semantics).
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:times/core/constants/app_strings.dart';
import 'package:times/core/theme/app_colors.dart';
import 'package:times/core/theme/app_theme.dart';
import 'package:times/data/models/chart_totals.dart';
import 'package:times/presentation/home/widgets/chart_fallback_table.dart';

void main() {
  List<ChartSlice> sampleSlices() => const [
        (label: 'Μάρκος', totalCents: 398),
        (label: 'Προμηθευτής με πολύ μακρύ όνομα για ellipsis', totalCents: 100),
      ];

  Finder findColorDots() => find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.decoration is BoxDecoration &&
            (widget.decoration! as BoxDecoration).shape == BoxShape.circle,
      );

  List<Color> dotColors(WidgetTester tester) => tester
      .widgetList<Container>(findColorDots())
      .map((c) => (c.decoration! as BoxDecoration).color!)
      .toList();

  Future<void> pumpTable(
    WidgetTester tester,
    List<ChartSlice> slices, {
    ThemeData? theme,
    Size size = const Size(800, 600),
    TextScaler textScaler = TextScaler.noScaling,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: MediaQuery(
          data: MediaQueryData(size: size, textScaler: textScaler),
          child: Scaffold(body: ChartFallbackTable(slices: slices)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('ChartFallbackTable', () {
    testWidgets('γραμμές dot + label + € (SPoT formatCents) + % + σύνολο', (tester) async {
      await pumpTable(tester, sampleSlices());
      expect(find.text('Μάρκος', skipOffstage: false), findsOneWidget);
      expect(find.textContaining('3,98'), findsOneWidget);
      // Ποσοστά (v6): μόνο στις φέτες, όχι στη γραμμή συνόλου.
      expect(find.text('79,9%'), findsOneWidget);
      expect(find.text('20,1%'), findsOneWidget);
      expect(find.textContaining('%'), findsNWidgets(2));
      expect(findColorDots(), findsNWidgets(2));
      expect(
        dotColors(tester),
        [
          AppColors.pieSliceColor(Brightness.light, 0),
          AppColors.pieSliceColor(Brightness.light, 1),
        ],
      );
      expect(find.text(AppStrings.chartTotalLabel), findsOneWidget);
      expect(find.text('4,98 €'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('κενή λίστα → άδειο (χωρίς γραμμές)', (tester) async {
      await pumpTable(tester, const []);
      expect(find.byType(Row), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('320/800/1200 + scaler 2.0 — κανένα overflow', (tester) async {
      for (final size in const [
        Size(320, 568),
        Size(800, 600),
        Size(1200, 800),
      ]) {
        await pumpTable(tester, sampleSlices(), size: size);
        expect(tester.takeException(), isNull, reason: 'overflow σε $size');
      }
      await pumpTable(
        tester,
        sampleSlices(),
        size: const Size(320, 568),
        textScaler: const TextScaler.linear(2.0),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('dark: dot παλέτας dark + ποσοστά χωρίς σφάλματα', (tester) async {
      await pumpTable(tester, sampleSlices(), theme: AppTheme.dark);
      expect(find.text('Μάρκος', skipOffstage: false), findsOneWidget);
      expect(find.text('79,9%'), findsOneWidget);
      expect(
        dotColors(tester),
        [
          AppColors.pieSliceColor(Brightness.dark, 0),
          AppColors.pieSliceColor(Brightness.dark, 1),
        ],
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('τελευταία «Λοιπά» → ουδέτερο χρώμα κουκκίδας', (tester) async {
      await pumpTable(
        tester,
        const [
          (label: 'Μάρκος', totalCents: 300),
          (label: AppStrings.othersSliceLabel, totalCents: 100),
        ],
      );
      expect(
        dotColors(tester).last,
        AppColors.pieOthersSliceColor,
      );
      expect(find.text('75,0%'), findsOneWidget);
      expect(find.text('25,0%'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
