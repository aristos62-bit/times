/// Widget tests — `QtyPieChart` (§2.1 · 29-09-2026 · v6 01-01-2027).
///
/// Legend ποσοτήτων + ποσοστά + γραμμή συνόλου · fallback στενού/2x με
/// dot/% · 11 φέτες (Top-10+Λοιπά) · dark · semantics. Χωρίς DB (canned).
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:times/core/constants/app_strings.dart';
import 'package:times/core/theme/app_colors.dart';
import 'package:times/core/theme/app_theme.dart';
import 'package:times/data/models/chart_totals.dart';
import 'package:times/presentation/home/widgets/pie_3d_chart.dart';
import 'package:times/presentation/home/widgets/qty_pie_chart.dart';
import 'package:times/presentation/shared/quantity_text_field.dart';

List<ChartQtySlice> sampleSlices() => const [
      (label: 'Γάλα', qty: 2.5),
      (label: 'Γιαούρτι', qty: 1.0),
    ];

/// [count] ίσες φέτες, με «Λοιπά» στην τελευταία.
List<ChartQtySlice> manySlices(int count) => [
      for (var i = 0; i < count - 1; i++)
        (label: 'Είδος $i', qty: 1.0),
      (label: AppStrings.othersSliceLabel, qty: 1.0),
    ];

Finder findPie() => find.byWidgetPredicate(
      (widget) => widget is CustomPaint && widget.painter is Pie3dPainter,
    );

Finder findColorDots() => find.byWidgetPredicate(
      (widget) =>
          widget is Container &&
          widget.decoration is BoxDecoration &&
          (widget.decoration! as BoxDecoration).shape == BoxShape.circle,
    );

Widget wrap(
  List<ChartQtySlice> slices, {
  Size size = const Size(800, 600),
  ThemeData? theme,
  double textScale = 1.0,
}) {
  return MaterialApp(
    theme: theme,
    home: MediaQuery(
      data: MediaQueryData(
        size: size,
        textScaler: TextScaler.linear(textScale),
      ),
      child: Scaffold(
        body: QtyPieChart(
          slices: slices,
          unitAbbreviation: 'κιλ',
          semanticsLabel: AppStrings.chartTopItemsTitle,
        ),
      ),
    ),
  );
}

Future<void> pumpSized(
  WidgetTester tester,
  List<ChartQtySlice> slices,
  Size size, {
  ThemeData? theme,
  double textScale = 1.0,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    wrap(slices, size: size, theme: theme, textScale: textScale),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('QtyPieChart', () {
    testWidgets('empty → άδειο box (η κάρτα δείχνει empty)', (tester) async {
      await pumpSized(tester, const [], const Size(800, 600));
      expect(find.byType(QtyPieChart), findsOneWidget);
      expect(find.text('Γάλα'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('data → πίτα + legend ποσοτήτων + σύνολο', (tester) async {
      await pumpSized(tester, sampleSlices(), const Size(800, 600));
      expect(find.byType(CustomPaint), findsWidgets);
      expect(find.text('Γάλα'), findsOneWidget);
      // Legend: «2,5 κιλ» · σύνολο «3,5 κιλ».
      expect(
        find.text(
          '${QuantityTextField.formatQuantity(2.5)} κιλ',
        ),
        findsOneWidget,
      );
      // Ποσοστά (v6): 2.5/3.5 = 71,4% · 1.0/3.5 = 28,6% — μόνο στις φέτες.
      expect(find.text('71,4%'), findsOneWidget);
      expect(find.text('28,6%'), findsOneWidget);
      expect(find.textContaining('%'), findsNWidgets(2));
      expect(findColorDots(), findsNWidgets(2));
      expect(find.text(AppStrings.chartTotalLabel), findsOneWidget);
      expect(
        find.text(
          '${QuantityTextField.formatQuantity(3.5)} κιλ',
        ),
        findsOneWidget,
      );
      // Καμία ένδειξη € (μετρική ποσότητας, όχι συνόλου).
      expect(find.textContaining('€'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('στενό (280px) → fallback πίνακας με dot + ποσοστά', (tester) async {
      await pumpSized(tester, sampleSlices(), const Size(280, 600));
      expect(find.text('Γάλα'), findsOneWidget);
      expect(find.text('71,4%'), findsOneWidget);
      expect(find.text('28,6%'), findsOneWidget);
      expect(find.textContaining('%'), findsNWidgets(2));
      expect(findColorDots(), findsNWidgets(2));
      expect(find.text(AppStrings.chartTotalLabel), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('2x κείμενο → fallback με dot + ποσοστά', (tester) async {
      await pumpSized(
        tester,
        sampleSlices(),
        const Size(800, 600),
        textScale: 2.0,
      );
      expect(find.text('Γιαούρτι'), findsOneWidget);
      expect(find.textContaining('%'), findsNWidgets(2));
      expect(findColorDots(), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets('dark — χωρίς exception + ποσοστά', (tester) async {
      await pumpSized(
        tester,
        sampleSlices(),
        const Size(800, 600),
        theme: AppTheme.dark,
      );
      expect(find.byType(CustomPaint), findsWidgets);
      expect(find.text('71,4%'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('11 φέτες (Top-10+Λοιπά): 11 μοναδικά χρώματα, τελευταίο ουδέτερο', (tester) async {
      await pumpSized(tester, manySlices(11), const Size(800, 1000));
      final painter = tester.widget<CustomPaint>(findPie()).painter! as Pie3dPainter;
      expect(painter.colors.length, 11);
      expect(painter.colors.toSet().length, 11);
      expect(painter.colors.last, AppColors.pieOthersSliceColor);
      expect(findColorDots(), findsNWidgets(11));
      expect(find.textContaining('%'), findsNWidgets(11));
      expect(tester.takeException(), isNull);
    });

    testWidgets('9 φέτες dark: τελευταίο ουδέτερο dark', (tester) async {
      await pumpSized(
        tester,
        manySlices(9),
        const Size(800, 900),
        theme: AppTheme.dark,
      );
      final painter = tester.widget<CustomPaint>(findPie()).painter! as Pie3dPainter;
      expect(painter.colors.toSet().length, 9);
      expect(painter.colors.last, AppColors.pieOthersSliceColorDark);
      expect(tester.takeException(), isNull);
    });

    testWidgets('semantics: label προσβάσιμο (§1.6)', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpSized(tester, sampleSlices(), const Size(800, 600));
      expect(
        find.bySemanticsLabel(AppStrings.chartTopItemsTitle),
        findsWidgets,
      );
      handle.dispose();
      expect(tester.takeException(), isNull);
    });
  });
}
