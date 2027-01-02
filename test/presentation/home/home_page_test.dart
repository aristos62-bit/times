/// Widget tests — `HomePage` (§2.1 · Φάση 5 Βήμα 5 · 4 επίπεδα 27-09-2026).
///
/// Real σελίδα (ConsumerWidget): prefs mock (config, Βήμα 3) + overrides
/// των 5 families με canned streams (hermetic, ΚΑΝΕΝΑ DB — idiom λίστας
/// Βήματος 7). Καλύπτονται: 6 τίτλοι (5 πίτες + πορεία 28-09-2026) +
/// Προσαρμογή (6 γραμμές) · κενά → empty msgs · data → πίτες ·
/// responsive 3 μεγέθη · dark · semantics.
/// Pattern `theme_mode_selector_test` (pump helper + scaler + dispose).
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:times/core/constants/app_constants.dart';
import 'package:times/core/constants/app_strings.dart';
import 'package:times/core/theme/app_theme.dart';
import 'package:times/data/models/chart_totals.dart';
import 'package:times/data/providers/annual_purchases_providers.dart';
import 'package:times/data/providers/backup_reminder_providers.dart';
import 'package:times/data/providers/settings_providers.dart';
import 'package:times/data/providers/stream_providers.dart';
import 'package:times/presentation/home/home_page.dart';
import 'package:times/presentation/home/widgets/annual_purchases_chart.dart';
import 'package:times/presentation/home/widgets/backup_reminder_card.dart';
import 'package:times/presentation/home/widgets/home_chart_card.dart';
import 'package:times/presentation/home/widgets/pie_3d_chart.dart';
import 'package:times/presentation/home/widgets/top_items_card.dart';

/// 12 μήνες χωρίς αγορές — κενή κατάσταση της ετήσιας πορείας (απόφαση Β).
const List<MonthlyPurchaseTotal> _emptyYear = [
  (month: 1, totalCents: 0),
  (month: 2, totalCents: 0),
  (month: 3, totalCents: 0),
  (month: 4, totalCents: 0),
  (month: 5, totalCents: 0),
  (month: 6, totalCents: 0),
  (month: 7, totalCents: 0),
  (month: 8, totalCents: 0),
  (month: 9, totalCents: 0),
  (month: 10, totalCents: 0),
  (month: 11, totalCents: 0),
  (month: 12, totalCents: 0),
];

void main() {
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  /// Wrap με prefs + canned streams (κενά default — ΞΕΧΩΡΙΣΤΟ stream ανά
  /// family: το `Stream.value` είναι single-subscription, 4 κάρτες).
  Widget wrap({
    List<ChartSlice> slices = const [],
    List<MonthlyPurchaseTotal> annualSeries = _emptyYear,
    ThemeData? theme,
    Size size = const Size(800, 600),
    TextScaler textScaler = TextScaler.noScaling,
    bool hasReceipts = false,
  }) {
    return ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        // Υπενθύμιση αντιγράφου (#4β): ελεγχόμενη ύπαρξη αποδείξεων —
        // χωρίς άνοιγμα DB stream εδώ (τα chart families είναι canned).
        hasReceiptsProvider.overrideWithValue(hasReceipts),
        // Σταθερή ημέρα — χωρίς real Timer (no leak στα widget tests).
        todayProvider.overrideWithBuild((ref, self) => DateTime(2026, 9, 27)),
        supplierTotalsProvider.overrideWith(
          (ref, query) => Stream.value(slices),
        ),
        categoryTotalsProvider.overrideWith(
          (ref, query) => Stream.value(slices),
        ),
        subCategoryTotalsProvider.overrideWith(
          (ref, query) => Stream.value(slices),
        ),
        itemGroupTotalsProvider.overrideWith(
          (ref, query) => Stream.value(slices),
        ),
        topItemsTotalsProvider.overrideWith(
          (ref, query) => Stream.value(slices),
        ),
        // 7ο γράφημα: 12 σημεία (κενό έτος by default — καμία DB).
        annualPurchasesSeriesProvider.overrideWith(
          (ref, query) => Stream.value(annualSeries),
        ),
      ],
      child: MaterialApp(
        theme: theme,
        home: MediaQuery(
          data: MediaQueryData(size: size, textScaler: textScaler),
          child: const HomePage(),
        ),
      ),
    );
  }

/// Ψηλό viewport για τα count asserts: το SliverList χτίζει παιδιά ΜΟΝΟ
/// εντός cache-extent — με 600px ύψος η 4η κάρτα δεν χτίζεται καν (ούτε
/// με skipOffstage:false βρίσκεται).
const Size tallSize = Size(800, 2500);

  Future<void> pumpPage(
    WidgetTester tester,
    Widget widget,
    Size size,
  ) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(widget);
    await tester.pumpAndSettle();
  }

  group('HomePage (Βήμα 5)', () {
    testWidgets('AppBar «Τιμές» + 7 τίτλοι + Προσαρμογή', (tester) async {
      await pumpPage(tester, wrap(), tallSize);
      expect(find.byType(AppBar), findsOneWidget);
      expect(find.text(AppStrings.appTitle), findsOneWidget);
      // skipOffstage: οι κάτω κάρτες είναι εκτός οθόνης (ListView scroll).
      expect(
        find.text(AppStrings.chartSupplierTitle, skipOffstage: false),
        findsOneWidget,
      );
      expect(
        find.text(AppStrings.chartCategoryTitle, skipOffstage: false),
        findsOneWidget,
      );
      expect(
        find.text(AppStrings.chartSubCategoryTitle, skipOffstage: false),
        findsOneWidget,
      );
      expect(
        find.text(AppStrings.chartItemGroupTitle, skipOffstage: false),
        findsOneWidget,
      );
      expect(
        find.text(AppStrings.chartTopItemsTitle, skipOffstage: false),
        findsOneWidget,
      );
      expect(
        find.text(AppStrings.chartItemTrendTitle, skipOffstage: false),
        findsOneWidget,
      );
      expect(
        find.text(AppStrings.chartAnnualPurchasesTitle, skipOffstage: false),
        findsOneWidget,
      );
      expect(
        find.text(AppStrings.homeCustomizationTitle, skipOffstage: false),
        findsOneWidget,
      );
      // Χωρίς αποδείξεις → καμία κάρτα υπενθύμισης αντιγράφου (#4β).
      expect(
        find.byType(BackupReminderCard, skipOffstage: false),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('κενά streams → 5 empty msgs + κενή ετήσια πορεία', (tester) async {
      await pumpPage(tester, wrap(), tallSize);
      expect(
        find.text(AppStrings.noPricesForPeriod, skipOffstage: false),
        findsNWidgets(5),
      );
      // 7ο γράφημα: δικό του μήνυμα κενού (όχι επίπεδη γραμμή στο 0).
      expect(
        find.text(AppStrings.annualPurchasesEmpty, skipOffstage: false),
        findsOneWidget,
      );
      expect(find.byType(Pie3dChart), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('data → 5 πίτες (η πορεία μένει idle)', (tester) async {
      await pumpPage(
        tester,
        wrap(slices: const [(label: 'Μάρκος', totalCents: 398)]),
        tallSize,
      );
      expect(
        find.byType(Pie3dChart, skipOffstage: false),
        findsNWidgets(5),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('Προσαρμογή: expand → 7 γραμμές (με «Ετήσια πορεία»)',
        (tester) async {
      await pumpPage(tester, wrap(), tallSize);
      await tester.tap(
        find.text(AppStrings.homeCustomizationTitle, skipOffstage: false),
      );
      await tester.pumpAndSettle();
      // Μία γραμμή ανά γράφημα (switch ορατότητας το καθένα).
      expect(
        find.byType(SwitchListTile, skipOffstage: false),
        findsNWidgets(7),
      );
      // Το «Ανά τμήμα» εμφανίζεται 2 φορές: κάρτα + γραμμή προσαρμογής.
      expect(
        find.text(AppStrings.chartItemGroupTitle, skipOffstage: false),
        findsNWidgets(2),
      );
      // Το «Ανά υποκατηγορία» εμφανίζεται 2 φορές: κάρτα + γραμμή προσαρμογής.
      expect(
        find.text(AppStrings.chartSubCategoryTitle, skipOffstage: false),
        findsNWidgets(2),
      );
      expect(
        find.text(AppStrings.chartSupplierTitle, skipOffstage: false),
        findsNWidgets(2),
      );
      // Η «Πορεία τιμής» εμφανίζεται 2 φορές: κάρτα + γραμμή προσαρμογής.
      expect(
        find.text(AppStrings.chartItemTrendTitle, skipOffstage: false),
        findsNWidgets(2),
      );
      // Η «Ετήσια πορεία» επίσης 2 φορές (κάρτα + γραμμή προσαρμογής).
      expect(
        find.text(AppStrings.chartAnnualPurchasesTitle, skipOffstage: false),
        findsNWidgets(2),
      );
      // Υπότιτλος ΣΤΑΘΕΡΟΥ έτους στη γραμμή προσαρμογής (χωρίς selector).
      expect(
        find.text(AppStrings.annualPurchasesPeriodSubtitle,
            skipOffstage: false),
        findsWidgets,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('ετήσια δεδομένα → γράφημα + σύνολο έτους', (tester) async {
      await pumpPage(
        tester,
        wrap(
          annualSeries: [
            for (var month = 1; month <= 12; month++)
              (month: month, totalCents: month == 3 ? 1234 : 0),
          ],
        ),
        tallSize,
      );
      expect(
        find.byType(AnnualPurchasesChart, skipOffstage: false),
        findsOneWidget,
      );
      // Σύνολο έτους (exact int → «12,34 €»).
      expect(
        find.text('12,34 €', skipOffstage: false),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    // ─── Υπενθύμιση αντιγράφου (#4β · 02-01-2027) ─────────────────────────
    testWidgets('αποδείξεις + ποτέ εξαγωγή → κάρτα υπενθύμισης στην κορυφή', (
      tester,
    ) async {
      await pumpPage(tester, wrap(hasReceipts: true), tallSize);
      expect(
        find.byType(BackupReminderCard, skipOffstage: false),
        findsOneWidget,
      );
      expect(
        find.text(
          '${AppStrings.backupReminderNever} '
          '${AppStrings.backupReminderHomeHint}',
          skipOffstage: false,
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('αποδείξεις + 14 ημέρες → κάρτα με ημέρες', (tester) async {
      await prefs.setString(
        AppConstants.lastBackupExportKey,
        DateTime(2026, 9, 13, 10).toIso8601String(),
      );
      await pumpPage(tester, wrap(hasReceipts: true), tallSize);
      expect(
        find.text(
          '${AppStrings.backupReminderOverdue(14)} '
          '${AppStrings.backupReminderHomeHint}',
          skipOffstage: false,
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('αποδείξεις + 13 ημέρες → καμία κάρτα', (tester) async {
      await prefs.setString(
        AppConstants.lastBackupExportKey,
        DateTime(2026, 9, 14, 10).toIso8601String(),
      );
      await pumpPage(tester, wrap(hasReceipts: true), tallSize);
      expect(
        find.byType(BackupReminderCard, skipOffstage: false),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('χωρίς αποδείξεις + ποτέ εξαγωγή → καμία κάρτα', (tester) async {
      await pumpPage(tester, wrap(), tallSize);
      expect(
        find.byType(BackupReminderCard, skipOffstage: false),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('κάρτα υπενθύμισης: mobile 320px — κανένα overflow', (
      tester,
    ) async {
      await pumpPage(tester, wrap(hasReceipts: true), const Size(320, 600));
      expect(find.byType(BackupReminderCard), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('320/800/1200 + scaler — κανένα overflow', (tester) async {
      for (final size in const [
        Size(320, 568),
        Size(800, 600),
        Size(1200, 800),
      ]) {
        await pumpPage(tester, wrap(), size);
        expect(tester.takeException(), isNull, reason: 'overflow σε $size');
      }
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        wrap(
          size: const Size(320, 568),
          textScaler: const TextScaler.linear(2.0),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('dark: αποδίδεται χωρίς σφάλματα', (tester) async {
      await pumpPage(tester, wrap(theme: AppTheme.dark), tallSize);
      // 4 πίτες + TopItemsCard + πορεία (29-09-2026: η Top-10 έχει δική της).
      expect(
        find.byType(HomeChartCard, skipOffstage: false),
        findsNWidgets(4),
      );
      expect(find.byType(TopItemsCard, skipOffstage: false), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('semantics: τίτλοι προσβάσιμοι (§1.6)', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpPage(
        tester,
        wrap(slices: const [(label: 'Μάρκος', totalCents: 398)]),
        tallSize,
      );
      // Τίτλος κάρτας + pie-group label (container boundary) — τουλάχιστον
      // 1 ανά κάρτα (ο τίτλος-Text έχει δικό του node).
      expect(
        find.bySemanticsLabel(AppStrings.chartSupplierTitle),
        findsWidgets,
      );
      expect(
        find.bySemanticsLabel(AppStrings.chartItemGroupTitle),
        findsWidgets,
      );
      expect(
        find.bySemanticsLabel(AppStrings.chartTopItemsTitle),
        findsWidgets,
      );
      handle.dispose();
    });
  });
}
