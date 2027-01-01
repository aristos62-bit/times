/// Widget tests — `AnnualPurchasesCard` (§2.1 · 31-10-2026 — 7ο γράφημα).
///
/// Real κάρτα + real `AnnualPurchasesFilterBar` (ConsumerStatefulWidget): prefs
/// δεν χρειάζονται, μόνο override του series family (canned — καμία DB).
/// Ελέγχονται: τίτλος/σταθερός υπότιτλος, empty (απόφαση Β), data + σύνολο
/// έτους, error + retry, φίλτρα → query, ενέργειες καθαρισμού (Ε/ΣΤ) και το
/// **reset bug 01-11-2026**: μετά από «Καθαρισμός φίλτρων»/«Όλοι οι
/// προμηθευτές» τα πεδία πρέπει να ξαναχτίζονται ΑΔΕΙΑ (epoch στα keys) —
/// πριν, το κείμενο ενός πεδίου χωρίς αλλαγή key (π.χ. μόνο Τμήμα:
/// `null-null` → `null-null`) έμενε ορατό ενώ το state είχε καθαρίσει.
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:times/core/constants/app_errors.dart';
import 'package:times/core/constants/app_strings.dart';
import 'package:times/data/models/chart_totals.dart';
import 'package:times/data/providers/annual_purchases_providers.dart';
import 'package:times/data/providers/stream_providers.dart';
import 'package:times/presentation/home/controllers/annual_purchases_filter_controller.dart';
import 'package:times/presentation/home/widgets/annual_purchases_card.dart';
import 'package:times/presentation/home/widgets/annual_purchases_chart.dart';

void main() {
  final range = (from: DateTime(2026, 1, 1), to: DateTime(2027, 1, 1));

  /// 12 μήνες: μόνο ο Μάρτιος έχει 12,34 € (σύνολο έτους = 12,34 €).
  List<MonthlyPurchaseTotal> sampleYear() => [
        for (var month = 1; month <= 12; month++)
          (month: month, totalCents: month == 3 ? 1234 : 0),
      ];

  ProviderContainer? captured;
  AnnualPurchasesQuery? lastQuery;

  Widget wrap({
    List<MonthlyPurchaseTotal> series = const [],
    bool failing = false,
  }) {
    return ProviderScope(
      overrides: [
        annualPurchasesSeriesProvider.overrideWith((ref, query) {
          lastQuery = query;
          if (failing) return Stream.error(Exception('test'));
          return Stream.value(series);
        }),
        // Οι αναζητήσεις των dropdowns ΔΕΝ αγγίζουν βάση (canned, κενά —
        // τα tests πληκτρολογούν μόνο για να ελέγξουν το κείμενο του πεδίου).
        supplierSearchProvider.overrideWith((ref, query) => Stream.value(const [])),
        categorySearchProvider.overrideWith((ref, query) => Stream.value(const [])),
        annualSubCategoryOptionsProvider.overrideWith(
          (ref, params) => Stream.value(const []),
        ),
        annualItemGroupOptionsProvider.overrideWith(
          (ref, params) => Stream.value(const []),
        ),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Consumer(
              builder: (context, ref, _) {
                captured = ProviderScope.containerOf(context);
                return AnnualPurchasesCard(range: range);
              },
            ),
          ),
        ),
      ),
    );
  }

  setUp(() {
    captured = null;
    lastQuery = null;
  });

  Future<void> pump(WidgetTester tester, Widget widget) async {
    await tester.pumpWidget(widget);
    await tester.pumpAndSettle();
  }

  /// Το `TextField` ενός φίλτρου (το label είναι SPoT string του πεδίου).
  Finder fieldWithLabel(String label) => find.byWidgetPredicate(
        (widget) =>
            widget is TextField && widget.decoration?.labelText == label,
      );

  /// Το κείμενο που δείχνει ένα πεδίο (ο εσωτερικός controller του
  /// `SearchableDropdownField` — κενό = «όλα» στο επίπεδο).
  String textOf(WidgetTester tester, Finder field) =>
      tester.widget<TextField>(field).controller!.text;

  group('AnnualPurchasesCard', () {
    testWidgets('τίτλος + σταθερός υπότιτλος + 4 φίλτρα', (tester) async {
      await pump(tester, wrap());
      expect(find.text(AppStrings.chartAnnualPurchasesTitle), findsOneWidget);
      expect(
        find.text(AppStrings.annualPurchasesPeriodSubtitle),
        findsOneWidget,
      );
      expect(find.text(AppStrings.fieldSupplier), findsOneWidget);
      expect(find.text(AppStrings.fieldCategory), findsOneWidget);
      expect(find.text(AppStrings.fieldSubCategory), findsOneWidget);
      expect(find.text(AppStrings.fieldItemGroup), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('κενό έτος → μήνυμα κενού, όχι γράφημα (απόφαση Β)',
        (tester) async {
      await pump(tester, wrap());
      expect(find.text(AppStrings.annualPurchasesEmpty), findsOneWidget);
      expect(find.byType(AnnualPurchasesChart), findsNothing);
      // Καμία ψεύτικη γραμμή στο 0.
      expect(find.text(AppStrings.chartTotalLabel), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('δεδομένα → γράφημα + σύνολο έτους (exact)', (tester) async {
      await pump(tester, wrap(series: sampleYear()));
      expect(find.byType(AnnualPurchasesChart), findsOneWidget);
      expect(find.text(AppStrings.annualPurchasesEmpty), findsNothing);
      expect(find.text(AppStrings.chartTotalLabel), findsOneWidget);
      expect(find.text('12,34 €'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('error → loadDataFailed + «Επανάληψη»', (tester) async {
      await pump(tester, wrap(failing: true));
      expect(find.text(AppErrors.loadDataFailed), findsOneWidget);
      expect(find.text(AppStrings.retryButton), findsOneWidget);
      // Retry δεν σκάει (νέα watch του ίδιου instance).
      await tester.tap(find.text(AppStrings.retryButton));
      await tester.pumpAndSettle();
      expect(find.text(AppErrors.loadDataFailed), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('επιλογή προμηθευτή → query + «Όλοι οι προμηθευτές» reset',
        (tester) async {
      await pump(tester, wrap(series: sampleYear()));
      captured!
          .read(annualPurchasesFilterProvider.notifier)
          .selectSupplier(7);
      await tester.pumpAndSettle();
      expect(lastQuery?.supplierId, 7);
      expect(find.text(AppStrings.annualPurchasesAllSuppliers), findsOneWidget);
      // Πλήρες reset (απόφαση Ε).
      await tester.tap(find.text(AppStrings.annualPurchasesAllSuppliers));
      await tester.pumpAndSettle();
      expect(lastQuery?.supplierId, isNull);
      expect(
        find.text(AppStrings.annualPurchasesAllSuppliers),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('φίλτρο καταλόγου χωρίς προμηθευτή → «Καθαρισμός φίλτρων»',
        (tester) async {
      await pump(tester, wrap(series: sampleYear()));
      captured!
          .read(annualPurchasesFilterProvider.notifier)
          .selectCategory(3);
      await tester.pumpAndSettle();
      expect(lastQuery?.categoryId, 3);
      expect(find.text(AppStrings.annualPurchasesClearFilters), findsOneWidget);
      await tester.tap(find.text(AppStrings.annualPurchasesClearFilters));
      await tester.pumpAndSettle();
      expect(lastQuery?.categoryId, isNull);
      expect(find.text(AppStrings.annualPurchasesClearFilters), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'bug 01-11: reset μετά από επιλογή ΜΟΝΟ Τμήματος → το πεδίο καθαρίζει',
        (tester) async {
      await pump(tester, wrap(series: sampleYear()));
      // Ακριβώς το σενάριο του bug: κανένα φίλτρο καταλόγου/προμηθευτή, μόνο
      // Τμήμα (categoryId/subCategoryId = null → key `...-null-null`).
      captured!
          .read(annualPurchasesFilterProvider.notifier)
          .selectItemGroup(5);
      await tester.pumpAndSettle();
      expect(lastQuery?.itemGroupId, 5);
      expect(find.text(AppStrings.annualPurchasesClearFilters), findsOneWidget);

      final groupField = fieldWithLabel(AppStrings.fieldItemGroup);
      // Ορατό «παλιό» κείμενο στο πεδίο (ό,τι θα είχε μείνει μετά από επιλογή).
      await tester.enterText(groupField, 'Τμήμα δοκιμής');
      await tester.pump();
      expect(textOf(tester, groupField), 'Τμήμα δοκιμής');
      expect(
        find.byKey(const ValueKey('annual-group-0-null-null')),
        findsOneWidget,
      );

      await tester.tap(find.text(AppStrings.annualPurchasesClearFilters));
      await tester.pumpAndSettle();

      // Νέο epoch → νέο State/controller → ΚΕΝΟ πεδίο (όχι μόνο state).
      expect(
        find.byKey(const ValueKey('annual-group-1-null-null')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('annual-group-0-null-null')),
        findsNothing,
      );
      expect(textOf(tester, groupField), isEmpty);
      expect(lastQuery?.itemGroupId, isNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets('bug 01-11: reset μετά από επιλογή ΜΟΝΟ Κατηγορίας → καθαρίζει',
        (tester) async {
      await pump(tester, wrap(series: sampleYear()));
      captured!
          .read(annualPurchasesFilterProvider.notifier)
          .selectCategory(3);
      await tester.pumpAndSettle();

      final categoryField = fieldWithLabel(AppStrings.fieldCategory);
      await tester.enterText(categoryField, 'Κατηγορία δοκιμής');
      await tester.pump();
      expect(textOf(tester, categoryField), 'Κατηγορία δοκιμής');
      // Πριν το fix η Κατηγορία δεν είχε καθόλου key → ίδιο State για πάντα.
      expect(find.byKey(const ValueKey('annual-category-0')), findsOneWidget);

      await tester.tap(find.text(AppStrings.annualPurchasesClearFilters));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('annual-category-1')), findsOneWidget);
      expect(find.byKey(const ValueKey('annual-category-0')), findsNothing);
      expect(textOf(tester, categoryField), isEmpty);
      expect(lastQuery?.categoryId, isNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'bug 01-11: «Όλοι οι προμηθευτές» καθαρίζει ΚΑΙ τα βαθύτερα πεδία',
        (tester) async {
      await pump(tester, wrap(series: sampleYear()));
      final notifier = captured!.read(annualPurchasesFilterProvider.notifier);
      notifier.selectSupplier(7);
      notifier.selectCategory(3);
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.annualPurchasesAllSuppliers), findsOneWidget);

      final supplierField = fieldWithLabel(AppStrings.fieldSupplier);
      final categoryField = fieldWithLabel(AppStrings.fieldCategory);
      await tester.enterText(supplierField, 'Προμηθευτής δοκιμής');
      await tester.enterText(categoryField, 'Κατηγορία δοκιμής');
      await tester.pump();

      await tester.tap(find.text(AppStrings.annualPurchasesAllSuppliers));
      await tester.pumpAndSettle();

      // Πλήρες reset → epoch 1 σε ΟΛΑ τα keys.
      expect(find.byKey(const ValueKey('annual-supplier-1')), findsOneWidget);
      expect(find.byKey(const ValueKey('annual-category-1')), findsOneWidget);
      expect(textOf(tester, supplierField), isEmpty);
      expect(textOf(tester, categoryField), isEmpty);
      expect(lastQuery?.supplierId, isNull);
      expect(lastQuery?.categoryId, isNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets('αλλαγή κατηγορίας (μη-άδειο → μη-άδειο) ΔΕΝ μηδενίζει epoch',
        (tester) async {
      await pump(tester, wrap(series: sampleYear()));
      final notifier = captured!.read(annualPurchasesFilterProvider.notifier);
      notifier.selectCategory(3);
      await tester.pumpAndSettle();
      final categoryField = fieldWithLabel(AppStrings.fieldCategory);
      await tester.enterText(categoryField, 'Κατηγορία δοκιμής');
      await tester.pump();

      // Επιμέρους επιλογή: ίδιο epoch (το κείμενο του πεδίου ΔΕΝ χάνεται).
      notifier.selectCategory(4);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('annual-category-0')), findsOneWidget);
      expect(textOf(tester, categoryField), 'Κατηγορία δοκιμής');
      expect(lastQuery?.categoryId, 4);
      // Καθαρός τερματισμός: το εκκρεμές debounce εκτελείται (κενά canned
      // αποτελέσματα — καμία DB), ώστε να μη μείνει pending timer στο tearDown.
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
