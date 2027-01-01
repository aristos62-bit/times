/// Widget tests — `Pie3dChart` (§2.1 · Φάση 5 Βήμα 4 · v6 01-01-2027).
///
/// Φέτες + legend δεξιά (labels + € + %) · κενό/μηδενικό → άδειο box ·
/// στενό (< pieFallbackMaxWidth) → fallback πίνακας με dot/% · dark ·
/// 3 μεγέθη + scaler · semantics label · painter geometry/listEquals/colors.
library;

import 'dart:ui' show PictureRecorder;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:times/core/constants/app_constants.dart';
import 'package:times/core/constants/app_strings.dart';
import 'package:times/core/theme/app_colors.dart';
import 'package:times/core/theme/app_theme.dart';
import 'package:times/data/models/chart_totals.dart';
import 'package:times/presentation/home/widgets/chart_fallback_table.dart';
import 'package:times/presentation/home/widgets/pie_3d_chart.dart';

void main() {
  List<ChartSlice> sampleSlices() => const [
        (label: 'Μάρκος', totalCents: 398),
        (label: 'Ερμής', totalCents: 100),
      ];

  /// [count] ίσες φέτες, με «Λοιπά» στην τελευταία.
  List<ChartSlice> manySlices(int count) => [
        for (var i = 0; i < count - 1; i++)
          (label: 'Είδος $i', totalCents: 100),
        (label: AppStrings.othersSliceLabel, totalCents: 100),
      ];

  /// Βρίσκει ΜΟΝΟ τον δικό μας painter (το Material/Scaffold βάζει δικό του
  /// CustomPaint για ink — `byType` θα έβρισκε 2).
  Finder findPie() => find.byWidgetPredicate(
        (widget) =>
            widget is CustomPaint && widget.painter is Pie3dPainter,
      );

  Pie3dPainter piePainter(WidgetTester tester) =>
      tester.widget<CustomPaint>(findPie()).painter! as Pie3dPainter;

  Future<void> pumpChart(
    WidgetTester tester,
    List<ChartSlice> slices, {
    ThemeData? theme,
    Size size = const Size(800, 600),
    TextScaler textScaler = TextScaler.noScaling,
    String? semanticsLabel,
    double? width,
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
          child: Scaffold(
            body: Center(
              child: SizedBox(
                width: width ?? size.width,
                child: Pie3dChart(
                  slices: slices,
                  semanticsLabel: semanticsLabel,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('Pie3dChart', () {
    testWidgets('φέτες + legend δεξιά (labels + €) + γραμμή συνόλου', (tester) async {
      await pumpChart(tester, sampleSlices());
      expect(findPie(), findsOneWidget);
      expect(find.text('Μάρκος'), findsOneWidget);
      expect(find.text('Ερμής'), findsOneWidget);
      expect(find.textContaining('3,98'), findsOneWidget);
      // Ποσοστά συμμετοχής (v6): 398/498 = 79,9% · 100/498 = 20,1% — μόνο
      // στις φέτες, όχι στη γραμμή συνόλου.
      expect(find.text('79,9%'), findsOneWidget);
      expect(find.text('20,1%'), findsOneWidget);
      expect(find.textContaining('%'), findsNWidgets(2));
      // Γενικό σύνολο: 398 + 100 = 498 → «4,98 €».
      expect(find.text(AppStrings.chartTotalLabel), findsOneWidget);
      expect(find.text('4,98 €'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('κενές φέτες → άδειο box (η κάρτα δείχνει empty)', (tester) async {
      await pumpChart(tester, const []);
      expect(findPie(), findsNothing);
      expect(find.byType(ChartFallbackTable), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('μηδενικό σύνολο → άδειο box (όχι διαίρεση με 0)', (tester) async {
      await pumpChart(tester, const [(label: 'X', totalCents: 0)]);
      expect(findPie(), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('στενό container → fallback πίνακας (§1.4)', (tester) async {
      await pumpChart(
        tester,
        sampleSlices(),
        size: const Size(800, 600),
        width: AppConstants.pieFallbackMaxWidth - 1,
      );
      expect(find.byType(ChartFallbackTable), findsOneWidget);
      expect(findPie(), findsNothing);
      expect(find.text('79,9%'), findsOneWidget);
      expect(find.text('20,1%'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('τεράστια γράμματα (2x) → fallback πίνακας (αναγνωσιμότητα)', (tester) async {
      await pumpChart(
        tester,
        sampleSlices(),
        size: const Size(800, 600),
        textScaler: const TextScaler.linear(2.0),
      );
      expect(find.byType(ChartFallbackTable), findsOneWidget);
      expect(findPie(), findsNothing);
      expect(find.textContaining('%'), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('κινητό 320px (304 διαθέσιμα) → πίτα, όχι πίνακας (fix 26-09)', (tester) async {
      await pumpChart(
        tester,
        sampleSlices(),
        size: const Size(320, 568),
        width: 304,
      );
      expect(find.byType(ChartFallbackTable), findsNothing);
      expect(findPie(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('μία φέτα (100%) → πλήρης κύκλος', (tester) async {
      await pumpChart(tester, const [(label: 'Μάρκος', totalCents: 398)]);
      expect(findPie(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('320/800/1200 + scaler 2.0 — κανένα overflow', (tester) async {
      for (final size in const [
        Size(320, 568),
        Size(800, 600),
        Size(1200, 800),
      ]) {
        await pumpChart(tester, sampleSlices(), size: size);
        expect(tester.takeException(), isNull, reason: 'overflow σε $size');
      }
      await pumpChart(
        tester,
        sampleSlices(),
        size: const Size(320, 568),
        textScaler: const TextScaler.linear(2.0),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('dark: αποδίδεται χωρίς σφάλματα', (tester) async {
      await pumpChart(tester, sampleSlices(), theme: AppTheme.dark);
      expect(findPie(), findsOneWidget);
      expect(find.text('79,9%'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('9 φέτες (8+Λοιπά): μοναδικά χρώματα, τελευταίο ουδέτερο', (tester) async {
      await pumpChart(
        tester,
        manySlices(9),
        size: const Size(800, 900),
      );
      final painter = piePainter(tester);
      expect(painter.colors.length, 9);
      expect(painter.colors.toSet().length, 9);
      expect(painter.colors.last, AppColors.pieOthersSliceColor);
      expect(
        painter.colors.last,
        AppColors.pieSliceColor(Brightness.light, 8, isOthers: true),
      );
      expect(find.textContaining('%'), findsNWidgets(9));
      expect(tester.takeException(), isNull);
    });

    testWidgets('11 φέτες (Top-10+Λοιπά): 11 μοναδικά χρώματα', (tester) async {
      await pumpChart(
        tester,
        manySlices(11),
        size: const Size(800, 1000),
      );
      final painter = piePainter(tester);
      expect(painter.colors.length, 11);
      expect(painter.colors.toSet().length, 11);
      expect(painter.colors.last, AppColors.pieOthersSliceColor);
      expect(find.textContaining('%'), findsNWidgets(11));
      expect(tester.takeException(), isNull);
    });

    testWidgets('9 φέτες dark: τελευταίο ουδέτερο dark', (tester) async {
      await pumpChart(
        tester,
        manySlices(9),
        theme: AppTheme.dark,
        size: const Size(800, 900),
      );
      final painter = piePainter(tester);
      expect(painter.colors.toSet().length, 9);
      expect(painter.colors.last, AppColors.pieOthersSliceColorDark);
      expect(tester.takeException(), isNull);
    });

    testWidgets('semantics label (τίτλος κάρτας, §1.6)', (tester) async {
      // Semantics ΠΡΙΝ το pump (το explicit label χτίζεται στο πρώτο frame).
      final handle = tester.ensureSemantics();
      await pumpChart(
        tester,
        sampleSlices(),
        semanticsLabel: 'Ανά προμηθευτή',
      );
      expect(find.bySemanticsLabel('Ανά προμηθευτή'), findsOneWidget);
      handle.dispose();
    });
  });

  group('Pie3dPainter', () {
    test('shouldRepaint: ίδια δεδομένα με νέες λίστες → false (listEquals)', () {
      final a = Pie3dPainter(
        fractions: [0.7, 0.3],
        colors: <Color>[Colors.blue, Colors.red],
        depthRatio: 0.12,
        tiltRatio: 0.5,
      );
      final b = Pie3dPainter(
        fractions: <double>[0.7, 0.3],
        colors: <Color>[Colors.blue, Colors.red],
        depthRatio: 0.12,
        tiltRatio: 0.5,
      );
      expect(a.shouldRepaint(b), isFalse);
    });

    test('shouldRepaint: διαφορετικά fractions → true', () {
      const colors = [Colors.blue, Colors.red];
      final a = Pie3dPainter(
        fractions: const [0.7, 0.3],
        colors: colors,
        depthRatio: 0.12,
        tiltRatio: 0.5,
      );
      final b = Pie3dPainter(
        fractions: const [0.5, 0.5],
        colors: colors,
        depthRatio: 0.12,
        tiltRatio: 0.5,
      );
      expect(a.shouldRepaint(b), isTrue);
    });

    test('shouldRepaint: διαφορετικά colors → true', () {
      const fractions = [0.7, 0.3];
      final a = Pie3dPainter(
        fractions: fractions,
        colors: const [Colors.blue, Colors.red],
        depthRatio: 0.12,
        tiltRatio: 0.5,
      );
      final b = Pie3dPainter(
        fractions: fractions,
        colors: const [Colors.blue, Colors.green],
        depthRatio: 0.12,
        tiltRatio: 0.5,
      );
      expect(a.shouldRepaint(b), isTrue);
    });

    test('shouldRepaint: διαφορετικό depthRatio/tiltRatio → true', () {
      const fractions = [0.7, 0.3];
      const colors = [Colors.blue, Colors.red];
      final base = Pie3dPainter(
        fractions: fractions,
        colors: colors,
        depthRatio: 0.12,
        tiltRatio: 0.5,
      );
      final depth = Pie3dPainter(
        fractions: fractions,
        colors: colors,
        depthRatio: 0.2,
        tiltRatio: 0.5,
      );
      final tilt = Pie3dPainter(
        fractions: fractions,
        colors: colors,
        depthRatio: 0.12,
        tiltRatio: 0.4,
      );
      expect(base.shouldRepaint(depth), isTrue);
      expect(base.shouldRepaint(tilt), isTrue);
    });

    test('layoutOf: πλατύ canvas (800×220) → περιορισμός από ύψος, εντός canvas', () {
      final layout = Pie3dPainter.layoutOf(
        const Size(800, 220),
        AppConstants.pieDepthRatio,
        AppConstants.pieTiltRatio,
      );
      expect(layout, isNotNull);
      final l = layout!;
      // depth = 26.4 · rx = (211.2 - 26.4) / 1 = 184.8 · ry = 92.4.
      expect(l.rx, closeTo(184.8, 0.001));
      expect(l.ry, closeTo(92.4, 0.001));
      final top = l.topCenter.dy - l.ry;
      final bottom = l.bottomCenter.dy + l.ry;
      expect(top, greaterThanOrEqualTo(0));
      expect(bottom, lessThanOrEqualTo(220));
      expect(top, closeTo(220 - bottom, 0.001));
      expect(l.rx * 2, lessThanOrEqualTo(800 * 0.92));
      expect(l.topCenter.dx, 400);
      expect(l.bottomCenter.dy - l.topCenter.dy, closeTo(26.4, 0.001));
    });

    test('layoutOf: στενό canvas (200×220) → περιορισμός από πλάτος', () {
      final layout = Pie3dPainter.layoutOf(
        const Size(200, 220),
        AppConstants.pieDepthRatio,
        AppConstants.pieTiltRatio,
      );
      expect(layout, isNotNull);
      final l = layout!;
      // rx = min(200*0.92/2 = 92, 184.8) = 92 · ry = 46.
      expect(l.rx, closeTo(92, 0.001));
      expect(l.ry, closeTo(46, 0.001));
      expect(l.topCenter.dx, 100);
      expect(l.rx * 2, closeTo(200 * AppConstants.pieHorizontalFitRatio, 0.001));
    });

    test('layoutOf: tilt <= 0 ή μηδενικό μέγεθος → null (ασφαλής επιστροφή)', () {
      expect(
        Pie3dPainter.layoutOf(const Size(800, 220), 0.12, 0),
        isNull,
      );
      expect(
        Pie3dPainter.layoutOf(const Size(800, 220), 0.12, -0.5),
        isNull,
      );
      expect(Pie3dPainter.layoutOf(Size.zero, 0.12, 0.5), isNull);
      expect(Pie3dPainter.layoutOf(const Size(0, 220), 0.12, 0.5), isNull);
      expect(
        Pie3dPainter.layoutOf(const Size(800, 220), 2.0, 0.5),
        isNull,
      );
    });

    test('paint: λιγότερα colors από fractions → αμυντικό modulo χωρίς σφάλμα', () {
      final painter = Pie3dPainter(
        fractions: const [0.5, 0.3, 0.2],
        colors: const [Colors.blue],
        depthRatio: 0.12,
        tiltRatio: 0.5,
      );
      final recorder = PictureRecorder();
      painter.paint(Canvas(recorder), const Size(300, 220));
      recorder.endRecording().dispose();
    });

    test('darken: πιο σκούρο + clamped', () {
      final dark = Pie3dPainter.darken(Colors.white, 2.0);
      expect(dark, isNot(Colors.white));
    });
  });
}
