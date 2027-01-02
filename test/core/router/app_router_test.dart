/// Widget tests — GoRouter config (Φάση 3, Βήμα 1 · app_router.dart).
///
/// Επαληθεύει:
///   * initialLocation = `/` (Home).
///   * 3 branches (Home/PriceEntry/Settings) με σωστά paths+names (§1.1:33).
///   * Κάθε branch renderάρεται μέσω NavigationBar (AppShell).
///   * Πλοήγηση tab μέσω των AppStrings labels (§1.1:33).
///   * NAV logging μέσω `AppLogger.testSink` (LogTag.nav, §1.7).
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:times/core/constants/app_strings.dart';
import 'package:times/core/logging/app_logger.dart';
import 'package:times/core/router/app_router.dart';
import 'package:times/core/router/app_routes.dart';
import 'package:times/data/local/app_database.dart';
import 'package:times/data/models/category_tree_node.dart';
import 'package:times/data/models/chart_totals.dart';
import 'package:times/data/models/receipt_summary.dart';
import 'package:times/data/providers/backup_reminder_providers.dart';
import 'package:times/data/providers/settings_providers.dart';
import 'package:times/data/providers/stream_providers.dart';
import 'package:times/presentation/home/home_page.dart';
import 'package:times/presentation/price_entry/price_entry_page.dart';
import 'package:times/presentation/settings/settings_page.dart';

void main() {
  // Empty sink για NAV logging — αποφεύγει debugPrint στο test output
  // (τόσο για τα plain tests όσο και κατά το φόρτωμα των testWidgets).
  setUp(() {
    AppLogger.testSink = (_) {};
  });
  // Επαναφορά sink μετά από κάθε test — το NAV test το ορίζει δικό του.
  tearDown(AppLogger.resetTestSink);

  // Φάση 4, Βήμα 1: η SettingsPage (ConsumerWidget) χτίζεται σε κάθε pump
  // (IndexedStack — όλες οι branches ζωντανές) → SharedPreferences mock
  // + override, ώστε ο themeModeProvider να λύνεται (χωρίς πραγματική βάση).
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  /// Overrides για κάθε pump: Βήμα 7 — η PriceEntryPage περιέχει τη λίστα
  /// πρόσφατων (`recentReceiptsStreamProvider`) → κενή ροή (hermetic: τα
  /// router tests ΔΕΝ ανοίγουν πραγματική βάση, §2.0.1). Βήμα 4 — η
  /// SettingsPage βλέπει το δέντρο (`categoryTreeStreamProvider`) → κενή ροή.
  // NOTE(Riverpod 3.4.3): το `Override` δεν εξάγεται από το flutter_riverpod —
  // η λίστα δηλώνεται inline ώστε το infer του `ProviderScope(overrides:)`.
  /// Πρότυπο pump helper — κενή recent stream + prefs override (Φάση 4 Β1:
  /// η SettingsPage χτίζεται στο launch λόγω IndexedStack §2.2:222).
  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          recentReceiptsStreamProvider.overrideWith(
            (ref) => Stream.value(const <ReceiptSummary>[]),
          ),
          categoryTreeStreamProvider.overrideWith(
            (ref) => Stream.value(const <CategoryTreeNode>[]),
          ),
          // CRUD προμηθευτών (24-09-2026): η section βλέπει suppliers
          // stream — κενή ροή (hermetic, ίδιο idiom με το δέντρο).
          suppliersStreamProvider.overrideWith(
            (ref) => Stream.value(const <Supplier>[]),
          ),
          // Υπενθύμιση αντιγράφου (#4β · 02-01-2027): η HomePage βλέπει
          // ύπαρξη αποδείξεων — false (hermetic, χωρίς DB).
          hasReceiptsProvider.overrideWithValue(false),
          // Φάση 5: η HomePage βλέπει 5 chart families — κενές ροές.
          supplierTotalsProvider.overrideWith(
            (ref, query) => Stream.value(const <ChartSlice>[]),
          ),
          categoryTotalsProvider.overrideWith(
            (ref, query) => Stream.value(const <ChartSlice>[]),
          ),
          subCategoryTotalsProvider.overrideWith(
            (ref, query) => Stream.value(const <ChartSlice>[]),
          ),
          itemGroupTotalsProvider.overrideWith(
            (ref, query) => Stream.value(const <ChartSlice>[]),
          ),
          topItemsTotalsProvider.overrideWith(
            (ref, query) => Stream.value(const <ChartSlice>[]),
          ),
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: MaterialApp.router(routerConfig: buildAppRouter()),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('AppRouter', () {
    // ─── Initial route ───────────────────────────────────────────────────────
    testWidgets('initialLocation = `/` → HomePage', (tester) async {
      await pumpApp(tester);
      expect(find.byType(HomePage), findsOneWidget);
      // 1η κάρτα (οι κάτω/Προσαρμογή εκτός cache-extent — βλ. home_page_test).
      expect(find.text(AppStrings.chartSupplierTitle), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    // ─── Branches ────────────────────────────────────────────────────────────
    testWidgets('και τα 3 branches renderάρονται μέσω route paths',
        (tester) async {
      final router = buildAppRouter();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            recentReceiptsStreamProvider.overrideWith(
              (ref) => Stream.value(const <ReceiptSummary>[]),
            ),
            categoryTreeStreamProvider.overrideWith(
              (ref) => Stream.value(const <CategoryTreeNode>[]),
            ),
            // CRUD προμηθευτών (24-09-2026): κενή ροή (hermetic).
            suppliersStreamProvider.overrideWith(
              (ref) => Stream.value(const <Supplier>[]),
            ),
            // Υπενθύμιση αντιγράφου (#4β · 02-01-2027): χωρίς αποδείξεις.
            hasReceiptsProvider.overrideWithValue(false),
            // Φάση 5: η HomePage βλέπει 5 chart families — κενές ροές.
            supplierTotalsProvider.overrideWith(
              (ref, query) => Stream.value(const <ChartSlice>[]),
            ),
            categoryTotalsProvider.overrideWith(
              (ref, query) => Stream.value(const <ChartSlice>[]),
            ),
            subCategoryTotalsProvider.overrideWith(
              (ref, query) => Stream.value(const <ChartSlice>[]),
            ),
            itemGroupTotalsProvider.overrideWith(
              (ref, query) => Stream.value(const <ChartSlice>[]),
            ),
            topItemsTotalsProvider.overrideWith(
              (ref, query) => Stream.value(const <ChartSlice>[]),
            ),
            // Στον launch χτίζεται και η SettingsPage (IndexedStack) →
            // themeModeProvider λύνεται με mock prefs (§2.0.1 · Βήμα 1).
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      // Κάθε branch έχει το δικό του route — σωστά paths/names §1.1:33.
      expect(find.byType(HomePage), findsOneWidget);

      router.go(AppRoutes.priceEntryPath);
      await tester.pumpAndSettle();
      expect(find.byType(PriceEntryPage), findsOneWidget);

      router.go(AppRoutes.settingsPath);
      await tester.pumpAndSettle();
      expect(find.byType(SettingsPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    // ─── NavigationBar (AppShell) ───────────────────────────────────────────
    testWidgets('AppShell: NavigationBar με 3 destinations (SPoT labels)',
        (tester) async {
      await pumpApp(tester);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(NavigationDestination), findsNWidgets(3));
      expect(find.text(AppStrings.navHome), findsOneWidget);
      expect(find.text(AppStrings.navPriceEntry), findsOneWidget);
      expect(find.text(AppStrings.navSettings), findsOneWidget);
    });

    testWidgets('tab switching: «Εισαγωγή» → PriceEntryPage', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(AppStrings.navPriceEntry),
      ));
      await tester.pumpAndSettle();
      expect(find.byType(PriceEntryPage), findsOneWidget);
      // Το Home παραμένει ΖΩΝΤΑΝΟ στο IndexedStack (offstage — state
      // preservation §2.2:222). Με skipOffstage:false επιβεβαιώνουμε ότι η
      // branch ΔΕΝ καταστράφηκε κατά το tab switch.
      expect(
        find.text(AppStrings.chartSupplierTitle, skipOffstage: false),
        findsOneWidget,
      );
    });

    // ─── NAV logging (§1.7) ─────────────────────────────────────────────────
    testWidgets('NavLogObserver καταγράφει την πλοήγηση (LogTag.nav)',
        (tester) async {
      final logs = <String>[];
      AppLogger.testSink = logs.add;
      addTearDown(AppLogger.resetTestSink);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            recentReceiptsStreamProvider.overrideWith(
              (ref) => Stream.value(const <ReceiptSummary>[]),
            ),
            categoryTreeStreamProvider.overrideWith(
              (ref) => Stream.value(const <CategoryTreeNode>[]),
            ),
            // CRUD προμηθευτών (24-09-2026): κενή ροή (hermetic).
            suppliersStreamProvider.overrideWith(
              (ref) => Stream.value(const <Supplier>[]),
            ),
            // Υπενθύμιση αντιγράφου (#4β · 02-01-2027): χωρίς αποδείξεις.
            hasReceiptsProvider.overrideWithValue(false),
            // Φάση 5: η HomePage βλέπει 5 chart families — κενές ροές.
            supplierTotalsProvider.overrideWith(
              (ref, query) => Stream.value(const <ChartSlice>[]),
            ),
            categoryTotalsProvider.overrideWith(
              (ref, query) => Stream.value(const <ChartSlice>[]),
            ),
            subCategoryTotalsProvider.overrideWith(
              (ref, query) => Stream.value(const <ChartSlice>[]),
            ),
            itemGroupTotalsProvider.overrideWith(
              (ref, query) => Stream.value(const <ChartSlice>[]),
            ),
            topItemsTotalsProvider.overrideWith(
              (ref, query) => Stream.value(const <ChartSlice>[]),
            ),
            // IndexedStack §2.2:222 — η SettingsPage χτίζεται πάντα → prefs
            // override (Βήμα 1 · profeta database tests).
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp.router(routerConfig: buildAppRouter()),
        ),
      );
      await tester.pumpAndSettle();
      expect(logs, isNotEmpty);
      expect(logs.any((l) => l.startsWith('[NAV]')), isTrue);
      expect(logs.any((l) => l.contains('→ ')), isTrue,
          reason: 'Αρχική πλοήγηση → Home route');
    });
  });
}