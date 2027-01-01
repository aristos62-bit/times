/// Widget + unit tests — `AnnualPurchasesChart` (§2.1 · 31-10-2026,
/// ανασχεδιασμός 01-11-2026 — 7ο γράφημα Κεντρικής).
///
/// Ελέγχονται: ομαλή καμπύλη (pure `bezierControls`/`smoothPath`), οριζόντιο
/// scroll (στενό → scroll, πλατύ → καμία κύλιση), απουσία πίνακα fallback,
/// textScaler 2x (σκρολάρει, δεν αλλάζει σε πίνακα), dark, semantics, κενά.
/// Χωρίς DB (canned series — pattern `item_trend_chart_test`).
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:times/core/constants/app_constants.dart';
import 'package:times/core/constants/app_strings.dart';
import 'package:times/core/theme/app_theme.dart';
import 'package:times/data/models/chart_totals.dart';
import 'package:times/presentation/home/widgets/annual_purchases_chart.dart';
import 'package:times/presentation/home/widgets/chart_fallback_table.dart';

/// 12 μήνες με ποσά (Μάρτιος κορύφωση — ελέγχει και την κλιμάκωση Υ).
List<MonthlyPurchaseTotal> sampleSeries() => [
      for (var month = 1; month <= 12; month++)
        (month: month, totalCents: month == 3 ? 123456 : month * 1000),
    ];

Widget wrap(
  List<MonthlyPurchaseTotal> series, {
  ThemeData? theme,
  double textScale = 1.0,
}) {
  return MaterialApp(
    theme: theme,
    home: MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
      child: Scaffold(
        body: SingleChildScrollView(
          child: AnnualPurchasesChart(
            series: series,
            semanticsLabel: AppStrings.chartAnnualPurchasesTitle,
          ),
        ),
      ),
    ),
  );
}

Future<void> pumpSized(
  WidgetTester tester,
  List<MonthlyPurchaseTotal> series,
  Size size, {
  ThemeData? theme,
  double textScale = 1.0,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    wrap(series, theme: theme, textScale: textScale),
  );
  await tester.pumpAndSettle();
}

/// Το `CustomPaint` ΤΟΥ γραφήματος (predicate — το `Scrollbar` έχει δικό του
/// `CustomPaint`, δεν πρέπει να μπερδεύονται).
final chartPaintFinder = find.byWidgetPredicate(
  (widget) => widget is CustomPaint && widget.painter is AnnualPurchasesPainter,
);

/// Το πλάτος του ζωγραφισμένου περιεχομένου (όχι της οθόνης) — το `CustomPaint`
/// του γραφήματος έχει το πλάτος του scroll περιεχομένου.
double contentWidth(WidgetTester tester) =>
    tester.getSize(chartPaintFinder).width;

/// Το οριζόντιο `Scrollable` ΤΟΥ γραφήματος (όχι το κάθετο του test wrapper).
ScrollableState chartScrollable(WidgetTester tester) =>
    tester.state<ScrollableState>(
      find.descendant(
        of: find.byType(AnnualPurchasesChart),
        matching: find.byType(Scrollable),
      ),
    );

void main() {
  group('AnnualPurchasesPainter.bezierControls (pure)', () {
    test('ομοιόμορφα σημεία → controls στο 1/6 και 5/6 του τμήματος', () {
      final (c1, c2) = AnnualPurchasesPainter.bezierControls(
        const [Offset(0, 0), Offset(60, 0), Offset(120, 0)],
        0,
        minY: 0,
        maxY: 100,
      );
      expect(c1.dx, closeTo(10, 0.001));
      expect(c2.dx, closeTo(40, 0.001));
      expect(c1.dy, 0);
      expect(c2.dy, 0);
    });

    test('control points κλειδώνονται στο [minY, maxY] (καμία έξοδος)', () {
      // Απότομη κορυφή: το overshoot θα έβγαινε κάτω από 0 / πάνω από 50.
      final (c1, c2) = AnnualPurchasesPainter.bezierControls(
        const [Offset(0, 40), Offset(10, 0), Offset(20, 40)],
        0,
        minY: 10,
        maxY: 50,
      );
      expect(c1.dy, greaterThanOrEqualTo(10));
      expect(c2.dy, lessThanOrEqualTo(50));
    });

    test('τελευταίο τμήμα: p3 = p2 (καμία ανάγνωση εκτός λίστας)', () {
      final (c1, c2) = AnnualPurchasesPainter.bezierControls(
        const [Offset(0, 0), Offset(30, 30), Offset(60, 0)],
        1,
        minY: -100,
        maxY: 100,
      );
      expect(c1.dx.isFinite, isTrue);
      expect(c2.dx.isFinite, isTrue);
      // c2 = p2 − (p3 − p1)/6 = 60 − (60 − 30)/6.
      expect(c2.dx, 55);
    });
  });

  group('AnnualPurchasesPainter.smoothPath (pure)', () {
    test('κενή λίστα → κενό path', () {
      final path = AnnualPurchasesPainter.smoothPath(
        const [],
        minY: 0,
        maxY: 100,
      );
      expect(path.computeMetrics().isEmpty, isTrue);
    });

    test('1 σημείο → μόνο moveTo (καμία γραμμή)', () {
      final path = AnnualPurchasesPainter.smoothPath(
        const [Offset(10, 20)],
        minY: 0,
        maxY: 100,
      );
      expect(path.computeMetrics().isEmpty, isTrue);
    });

    test('καμπύλη: τα όρια μένουν μέσα στο [minY, maxY]', () {
      final path = AnnualPurchasesPainter.smoothPath(
        const [
          Offset(0, 90),
          Offset(20, 10),
          Offset(40, 90),
          Offset(60, 30),
        ],
        minY: 0,
        maxY: 100,
      );
      final bounds = path.getBounds();
      expect(bounds.left, 0);
      expect(bounds.right, 60);
      expect(bounds.top, greaterThanOrEqualTo(0));
      expect(bounds.bottom, lessThanOrEqualTo(100));
    });
  });

  group('AnnualPurchasesChart', () {
    testWidgets('στενό (320px): γράφημα με scroll — ΟΧΙ πίνακας fallback',
        (tester) async {
      await pumpSized(tester, sampleSeries(), const Size(320, 600));
      expect(find.byType(ChartFallbackTable), findsNothing);
      expect(find.byType(SingleChildScrollView), findsWidgets);
      expect(contentWidth(tester), greaterThan(320));
      expect(tester.takeException(), isNull);
    });

    testWidgets('drag αριστερά → το γράφημα κυλά (μεγαλύτερες αποστάσεις)',
        (tester) async {
      await pumpSized(tester, sampleSeries(), const Size(320, 600));
      expect(chartScrollable(tester).position.maxScrollExtent, greaterThan(0));
      // Το περιεχόμενο είναι φαρδύτερο από την οθόνη → drag από ορατό σημείο.
      await tester.dragFrom(const Offset(160, 130), const Offset(-150, 0));
      await tester.pumpAndSettle();
      expect(chartScrollable(tester).position.pixels, greaterThan(0));
      expect(tester.takeException(), isNull);
    });

    testWidgets('πολύ πλατύ (1600px): γεμίζει το πλάτος, καμία κύλιση',
        (tester) async {
      await pumpSized(tester, sampleSeries(), const Size(1600, 600));
      expect(find.byType(ChartFallbackTable), findsNothing);
      expect(contentWidth(tester), 1600);
      expect(chartScrollable(tester).position.maxScrollExtent, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('textScaler 2.0 → σκρολάρει (όχι πίνακας)', (tester) async {
      await pumpSized(
        tester,
        sampleSeries(),
        const Size(900, 600),
        textScale: 2.0,
      );
      expect(find.byType(ChartFallbackTable), findsNothing);
      expect(contentWidth(tester), greaterThan(900));
      expect(tester.takeException(), isNull);
    });

    testWidgets('ελάχιστο διάστημα: ≥ annualPurchasesMonthSpacing', (tester) async {
      await pumpSized(tester, sampleSeries(), const Size(320, 600));
      // 12 σημεία → 11 διαστήματα + 2 ακραία περιθώρια.
      expect(
        contentWidth(tester),
        greaterThanOrEqualTo(
          AppConstants.annualPurchasesMonthSpacing * 11,
        ),
      );
    });

    testWidgets('κενή σειρά → τίποτα (η κάρτα δείχνει empty)',
        (tester) async {
      await pumpSized(tester, const [], const Size(900, 600));
      expect(find.byType(ChartFallbackTable), findsNothing);
      expect(chartPaintFinder, findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('dark theme: αποδίδεται χωρίς σφάλματα', (tester) async {
      await pumpSized(
        tester,
        sampleSeries(),
        const Size(900, 600),
        theme: AppTheme.dark,
      );
      expect(find.byType(AnnualPurchasesChart), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('semantics: προσβάσιμο label κάρτας (§1.6)', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpSized(tester, sampleSeries(), const Size(900, 600));
      expect(
        find.bySemanticsLabel(AppStrings.chartAnnualPurchasesTitle),
        findsWidgets,
      );
      handle.dispose();
    });

    testWidgets('όλοι οι μήνες στο 0: ζωγραφίζει χωρίς crash (defensive)',
        (tester) async {
      await pumpSized(
        tester,
        [
          for (var month = 1; month <= 12; month++)
            (month: month, totalCents: 0),
        ],
        const Size(900, 600),
      );
      expect(tester.takeException(), isNull);
    });
  });
}
