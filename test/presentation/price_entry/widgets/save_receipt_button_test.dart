/// Widget tests — `SaveReceiptButton` (§2.2 · Φάση 3 Βήμα 5δ).
///
/// Κουμπί αποθήκευσης με disabled-OR (κενό «καλάθι» ∨ κανένας προμηθευτής ∨
/// `isSaving`) + feedback (dinner party rule — snackbars ΜΟΝΟ εδώ).
/// DB tests με πραγματική in-memory βάση (μοτίβο Βήματος 4) + failing double
/// για το error path (μοτίβο `_FailingItemRepo`).
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:times/core/constants/app_errors.dart';
import 'package:times/core/constants/app_messages.dart';
import 'package:times/core/constants/app_strings.dart';
import 'package:times/core/errors/app_exceptions.dart';
import 'package:times/core/theme/app_theme.dart';
import 'package:times/data/local/app_database.dart';
import 'package:times/data/local/daos/category_dao.dart';
import 'package:times/data/local/daos/item_dao.dart';
import 'package:times/data/local/daos/item_group_dao.dart';
import 'package:times/data/local/daos/receipt_dao.dart';
import 'package:times/data/local/daos/receipt_line_dao.dart';
import 'package:times/data/local/daos/sub_category_dao.dart';
import 'package:times/data/local/daos/unit_dao.dart';
import 'package:times/data/models/receipt_summary.dart';
import 'package:times/data/models/chart_totals.dart';
import 'package:times/data/providers/database_providers.dart';
import 'package:times/data/repositories/receipt_repository.dart';
import 'package:times/data/repositories/receipt_repository_impl.dart';
import 'package:times/presentation/price_entry/controllers/item_search_controller.dart';
import 'package:times/presentation/price_entry/controllers/receipt_form_controller.dart';
import 'package:times/presentation/price_entry/state/receipt_form_state.dart';
import 'package:times/presentation/price_entry/widgets/save_receipt_button.dart';

import '../../../data/local/helpers/in_memory_db.dart';

/// Shared wrap: ProviderScope (προαιρετικό in-memory DB + extras) +
/// MaterialApp ελληνικά + Scaffold (SnackBar).
Widget wrap({AppDatabase? db, List<dynamic> extra = const [], ThemeData? theme}) {
  return ProviderScope(
    overrides: [
      if (db != null) appDatabaseProvider.overrideWithValue(db),
      ...extra,
    ],
    child: MaterialApp(
      theme: theme,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('el')],
      locale: const Locale('el'),
      home: const Scaffold(
        body: Center(child: SaveReceiptButton()),
      ),
    ),
  );
}

void main() {
  Future<void> pumpIt(
    WidgetTester tester, {
    AppDatabase? db,
    List<dynamic> extra = const [],
    ThemeData? theme,
  }) async {
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(wrap(db: db, extra: extra, theme: theme));
    await tester.pumpAndSettle();
  }

  ProviderContainer containerOf(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(SaveReceiptButton)));

  /// Το κουμπί είναι ενεργό;
  bool buttonEnabled(WidgetTester tester) => tester
      .widget<FilledButton>(
        find.widgetWithText(FilledButton, AppStrings.saveReceipt),
      )
      .enabled;

  /// Seed FK-safe κατάστασης: προμηθευτής + μονάδα + είδος, επιλεγμένα στη
  /// φόρμα + 1 draft γραμμή. Επιστρέφει το είδος (για το item search).
  Future<Item> seedReadyForm(ProviderContainer container) async {
    final db = container.read(appDatabaseProvider);
    final supplierId =
        await container.read(supplierRepositoryProvider).insert(name: 'Μάρκος');
    final supplier =
        await container.read(supplierRepositoryProvider).getById(supplierId);
    final unitId = await UnitDao(db).insert(
      name: 'Κιλό',
      abbreviation: 'κιλ',
      allowsDecimal: true,
    );
    final categoryId = await CategoryDao(db).insert(name: 'ΤΡΟΦΙΜΑ');
    final subId = await SubCategoryDao(db)
        .insert(categoryId: categoryId, name: 'Γαλακτοκομικά');
    // Αλυσίδα 4 επιπέδων (§3 · 27-09-2026): το είδος ανήκει σε τμήμα.
    final groupId = await ItemGroupDao(db)
        .insert(subCategoryId: subId, name: 'Φρέσκα');
    final itemId = await ItemDao(db).insert(itemGroupId: groupId, name: 'Γάλα');
    final item = await ItemDao(db).getById(itemId);

    final form = container.read(receiptFormControllerProvider.notifier);
    form.setSupplier(supplier);
    form.addDraftLine(
      DraftReceiptLine(
        itemId: itemId,
        unitId: unitId,
        quantity: 1.5,
        priceCents: 250,
        itemName: 'Γάλα',
        unitAbbreviation: 'κιλ',
      ),
    );
    container.read(itemSearchControllerProvider.notifier).selectItem(item!);
    return item;
  }

  group('SaveReceiptButton (Βήμα 5δ)', () {
    testWidgets('κενό «καλάθι» (χωρίς DB) → ανενεργό, κανένα crash',
        (tester) async {
      await pumpIt(tester);

      expect(find.text(AppStrings.saveReceipt), findsOneWidget);
      expect(buttonEnabled(tester), isFalse);
      expect(tester.takeException(), isNull);
    });

    testWidgets('έτοιμη φόρμα → ενεργό → tap → success + καθάρισμα',
        (tester) async {
      final db = inMemoryDb();
      addTearDown(db.close);
      await pumpIt(tester, db: db);
      final container = containerOf(tester);
      await seedReadyForm(container);
      await tester.pumpAndSettle();
      expect(buttonEnabled(tester), isTrue);

      await tester.tap(
        find.widgetWithText(FilledButton, AppStrings.saveReceipt),
      );
      await tester.pumpAndSettle();

      // SnackBar επιτυχίας + φόρμα καθάρισε + επιλογή είδους καθάρισε.
      expect(find.text(AppMessages.savedReceipt), findsOneWidget);
      final form = container.read(receiptFormControllerProvider);
      expect(form.draftLines, isEmpty);
      expect(form.supplier, isNull);
      expect(
        container.read(itemSearchControllerProvider).value?.selectedItem,
        isNull,
      );
      // Βάση: η απόδειξη γράφτηκε (refresh λίστας μέσω stream, §2.2:212).
      // Το drift stream χρειάζεται πραγματικό χρόνο → `runAsync` (όπως στο
      // settleSearch του item_search_field_test).
      final receipts = await tester.runAsync(
            () => container.read(receiptRepositoryProvider).watchAll().first,
      );
      expect(receipts?.length, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('σφάλμα DB → error snackbar + drafts ΠΑΡΑΜΕΝΟΥΝ',
        (tester) async {
      await pumpIt(
        tester,
        extra: [
          receiptRepositoryProvider.overrideWithValue(
            const _FailingReceiptRepo(),
          ),
        ],
      );
      final container = containerOf(tester);
      final form = container.read(receiptFormControllerProvider.notifier);
      form
        ..setSupplier(
          Supplier(
            id: 1,
            name: 'Μάρκος',
            normalizedName: 'μαρκοσ',
            createdAt: DateTime(2026, 9, 17),
          ),
        )
        ..addDraftLine(
          const DraftReceiptLine(
            itemId: 1,
            unitId: 2,
            quantity: 1.0,
            priceCents: 100,
            itemName: 'Γάλα',
            unitAbbreviation: 'κιλ',
          ),
        );
      await tester.pumpAndSettle();
      expect(buttonEnabled(tester), isTrue);

      await tester.tap(
        find.widgetWithText(FilledButton, AppStrings.saveReceipt),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppErrors.saveFailed), findsOneWidget);
      expect(
        container.read(receiptFormControllerProvider).draftLines.length,
        1,
        reason: 'Αποτυχία → τα drafts ΠΑΡΑΜΕΝΟΥΝ (§2.2:213)',
      );
      expect(tester.takeException(), isNull);
    });
    testWidgets('απρόβλεπτο σφάλμα → γενικό error snackbar + κουμπί ξανά ενεργό',
            (tester) async {
          await pumpIt(
            tester,
            extra: [
              receiptRepositoryProvider.overrideWithValue(
                _FailingReceiptRepo(StateError('boom')),
              ),
            ],
          );
          final container = containerOf(tester);
          final form = container.read(receiptFormControllerProvider.notifier);
          form
            ..setSupplier(
              Supplier(
                id: 1,
                name: 'Μάρκος',
                normalizedName: 'μαρκοσ',
                createdAt: DateTime(2026, 9, 17),
              ),
            )
            ..addDraftLine(
              const DraftReceiptLine(
                itemId: 1,
                unitId: 2,
                quantity: 1.0,
                priceCents: 100,
                itemName: 'Γάλα',
                unitAbbreviation: 'κιλ',
              ),
            );
          await tester.pumpAndSettle();

          await tester.tap(
            find.widgetWithText(FilledButton, AppStrings.saveReceipt),
          );
          await tester.pumpAndSettle();

          expect(find.text(AppErrors.saveFailed), findsOneWidget);
          expect(container.read(receiptFormControllerProvider).isSaving, isFalse);
          expect(
            container.read(receiptFormControllerProvider).draftLines.length,
            1,
          );
          expect(buttonEnabled(tester), isTrue,
              reason: 'Το κουμπί δεν κολλάει μετά από απρόβλεπτο σφάλμα');
          expect(tester.takeException(), isNull);
        });

    testWidgets('isSaving → spinner + ανενεργό (double-tap guard)',
        (tester) async {
      final db = inMemoryDb();
      addTearDown(db.close);
      final gate = Completer<void>();
      late _BlockingReceiptRepo blocking;
      await pumpIt(
        tester,
        db: db,
        extra: [
          receiptRepositoryProvider.overrideWith((ref) {
            blocking = _BlockingReceiptRepo(
              ReceiptRepositoryImpl(
                ReceiptDao(ref.watch(appDatabaseProvider)),
                ReceiptLineDao(ref.watch(appDatabaseProvider)),
              ),
              gate,
            );
            return blocking;
          }),
        ],
      );
      final container = containerOf(tester);
      await seedReadyForm(container);
      await tester.pumpAndSettle();

      // Πάτημα χωρίς αναμονή → το save κολλάει στην πύλη.
      await tester.tap(
        find.widgetWithText(FilledButton, AppStrings.saveReceipt),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(buttonEnabled(tester), isFalse);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      gate.complete();
      await tester.pumpAndSettle();
      expect(find.text(AppMessages.savedReceipt), findsOneWidget);
      expect(tester.takeException(), isNull);
        });

    // ─── Dark mode §1.5 ───────────────────────────────────────────────────────
    testWidgets('dark mode: έτοιμη φόρμα → ενεργό · χωρίς exception',
            (tester) async {
          final db = inMemoryDb();
          addTearDown(db.close);
          await pumpIt(tester, db: db, theme: AppTheme.dark);
          final container = containerOf(tester);
          await seedReadyForm(container);
          await tester.pumpAndSettle();

          expect(buttonEnabled(tester), isTrue);
          expect(tester.takeException(), isNull);
        });
  });

  group('SaveReceiptButton — hint προμηθευτή (Βήμα 6ε)', () {
    const line = DraftReceiptLine(
      itemId: 1,
      unitId: 2,
      quantity: 1.0,
      priceCents: 100,
      itemName: 'Γάλα',
      unitAbbreviation: 'κιλ',
    );

    testWidgets('H1: κενό «καλάθι» χωρίς προμηθευτή → κανένα hint',
            (tester) async {
          await pumpIt(tester);

          expect(find.text(AppErrors.supplierRequired), findsNothing);
          expect(buttonEnabled(tester), isFalse);
          expect(tester.takeException(), isNull);
        });

    testWidgets('H2: γραμμές χωρίς προμηθευτή → hint + ανενεργό',
            (tester) async {
          await pumpIt(tester);
          containerOf(tester)
              .read(receiptFormControllerProvider.notifier)
              .addDraftLine(line);
          await tester.pumpAndSettle();

          expect(find.text(AppErrors.supplierRequired), findsOneWidget);
          expect(buttonEnabled(tester), isFalse);
          expect(tester.takeException(), isNull);
        });

    testWidgets('H3: επιλογή προμηθευτή → το hint φεύγει, κουμπί ενεργό',
            (tester) async {
          await pumpIt(tester);
          final form =
          containerOf(tester).read(receiptFormControllerProvider.notifier);
          form.addDraftLine(line);
          await tester.pumpAndSettle();
          expect(find.text(AppErrors.supplierRequired), findsOneWidget);

          form.setSupplier(
            Supplier(
              id: 1,
              name: 'Μάρκος',
              normalizedName: 'μαρκοσ',
              createdAt: DateTime(2026, 9, 17),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text(AppErrors.supplierRequired), findsNothing);
          expect(buttonEnabled(tester), isTrue);
          expect(tester.takeException(), isNull);
        });

    testWidgets('H4: hint ορατό σε στενή οθόνη (320×568) χωρίς overflow',
            (tester) async {
          await pumpIt(tester);
          tester.view.physicalSize = const Size(320, 568);
          containerOf(tester)
              .read(receiptFormControllerProvider.notifier)
              .addDraftLine(line);
          await tester.pumpAndSettle();

          expect(find.text(AppErrors.supplierRequired), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
  });
}

/// Σκόπιμα αποτυγχάνων receipt repository — `insertReceiptWithLines` ρίχνει
/// `SaveReceiptException` (μοτίβο `_FailingItemRepo` Βήματος 4).
class _FailingReceiptRepo implements ReceiptRepository {
  @override
  Stream<List<MonthlyPurchaseTotal>> watchMonthlyPurchases(
    AnnualPurchasesQuery query,
  ) =>
      throw UnimplementedError();

  /// [error] = τι ρίχνει το `insertReceiptWithLines` (default: το mapped
  /// `SaveReceiptException`· π.χ. `StateError` προσομοιώνει μη-mapped σφάλμα).
  const _FailingReceiptRepo([this.error = const SaveReceiptException()]);

  final Object error;

  @override
  Stream<List<Receipt>> watchAll() => throw const DataLoadException();
  @override
  Stream<List<ReceiptSummary>> watchRecentSummaries({required int limit}) =>
      throw const DataLoadException();
  @override
  Future<Receipt?> getById(int id) => throw const DataLoadException();
  @override
  Future<int> countBySupplierId(int supplierId) =>
      throw const DataLoadException();
  @override
  Future<int> countLinesByItemId(int itemId) =>
      throw const DataLoadException();
  @override
  Future<int> insert({required DateTime date, required int supplierId}) =>
      throw const DataLoadException();
  @override
  Future<bool> updateById(int id, {DateTime? date, int? supplierId}) =>
      throw const DataLoadException();
  @override
  Future<bool> deleteById(int id) => throw const DataLoadException();
  @override
  Stream<List<ReceiptLine>> watchLines(int receiptId) =>
      throw const DataLoadException();
  @override
  Future<List<ReceiptLine>> getLines(int receiptId) =>
      throw const DataLoadException();
  @override
  Future<ReceiptLine?> getLatestByItemId(int itemId) =>
      throw const DataLoadException();
  @override
  Stream<List<ItemPricePoint>> watchItemHistory({
    required int itemId,
    required DateTime from,
    required DateTime to,
  }) =>
      throw const DataLoadException();
  @override
  Stream<List<ItemLedgerRow>> watchItemLedger({
    required int itemId,
    required DateTime from,
    required DateTime to,
  }) =>
      throw const DataLoadException();
  @override
  Stream<List<PeriodPurchaseRow>> watchPeriodPurchases({
    required DateTime from,
    required DateTime to,
    required PurchasesSort sort,
    int? categoryId,
    int? subCategoryId,
    int? itemGroupId,
  }) =>
      throw const DataLoadException();
  @override
  Stream<List<ReceiptSummary>> watchSummariesByDay({
    required DateTime day,
    required int limit,
  }) =>
      throw const DataLoadException();
  @override
  Stream<List<ReceiptSummary>> watchSummariesBetween({
    required DateTime from,
    required DateTime to,
    required int limit,
  }) =>
      throw const DataLoadException();
  @override
  Stream<List<SupplierTotal>> watchTotalsBySupplier({
    required DateTime from,
    required DateTime to,
  }) =>
      throw const DataLoadException();
  @override
  Stream<List<CategoryTotal>> watchTotalsByCategory({
    required DateTime from,
    required DateTime to,
  }) =>
      throw const DataLoadException();
  @override
  Stream<List<SubCategoryTotal>> watchTotalsBySubCategory({
    required DateTime from,
    required DateTime to,
  }) =>
      throw const DataLoadException();
  @override
  Stream<List<ItemGroupTotal>> watchTotalsByItemGroup({
    required DateTime from,
    required DateTime to,
  }) =>
      throw const DataLoadException();
  @override
  Stream<List<ItemTotal>> watchTopItems({
    required DateTime from,
    required DateTime to,
  }) =>
      throw const DataLoadException();
  @override
  Stream<List<ItemQtyTotal>> watchTopItemsByUnit({
    required DateTime from,
    required DateTime to,
    required int unitId,
  }) =>
      throw const DataLoadException();
  @override
  Future<int> insertReceiptWithLines({
    required DateTime date,
    required int supplierId,
    required List<ReceiptLineInput> lines,
  }) =>
      throw error;
  @override
  Future<void> updateReceiptWithLines({
    required int id,
    required DateTime date,
    required int supplierId,
    required List<ReceiptLineInput> lines,
  }) =>
      throw error;
}

/// Receipt repository με πύλη (Completer) πριν το πραγματικό insert.
class _BlockingReceiptRepo implements ReceiptRepository {
  @override
  Stream<List<MonthlyPurchaseTotal>> watchMonthlyPurchases(
    AnnualPurchasesQuery query,
  ) =>
      throw UnimplementedError();

  _BlockingReceiptRepo(this.inner, this.gate);

  final ReceiptRepository inner;
  final Completer<void> gate;

  @override
  Stream<List<Receipt>> watchAll() => inner.watchAll();
  @override
  Stream<List<ReceiptSummary>> watchRecentSummaries({required int limit}) =>
      inner.watchRecentSummaries(limit: limit);
  @override
  Future<Receipt?> getById(int id) => inner.getById(id);
  @override
  Future<int> insert({required DateTime date, required int supplierId}) =>
      inner.insert(date: date, supplierId: supplierId);
  @override
  Future<bool> updateById(int id, {DateTime? date, int? supplierId}) =>
      inner.updateById(id, date: date, supplierId: supplierId);
  @override
  Future<bool> deleteById(int id) => inner.deleteById(id);
  @override
  Future<int> countBySupplierId(int supplierId) =>
      inner.countBySupplierId(supplierId);
  @override
  Future<int> countLinesByItemId(int itemId) =>
      inner.countLinesByItemId(itemId);
  @override
  Stream<List<ReceiptLine>> watchLines(int receiptId) =>
      inner.watchLines(receiptId);
  @override
  Future<List<ReceiptLine>> getLines(int receiptId) =>
      inner.getLines(receiptId);
  @override
  Future<ReceiptLine?> getLatestByItemId(int itemId) =>
      inner.getLatestByItemId(itemId);
  @override
  Stream<List<ItemPricePoint>> watchItemHistory({
    required int itemId,
    required DateTime from,
    required DateTime to,
  }) =>
      inner.watchItemHistory(itemId: itemId, from: from, to: to);
  @override
  Stream<List<ItemLedgerRow>> watchItemLedger({
    required int itemId,
    required DateTime from,
    required DateTime to,
  }) =>
      inner.watchItemLedger(itemId: itemId, from: from, to: to);
  @override
  Stream<List<PeriodPurchaseRow>> watchPeriodPurchases({
    required DateTime from,
    required DateTime to,
    required PurchasesSort sort,
    int? categoryId,
    int? subCategoryId,
    int? itemGroupId,
  }) =>
      inner.watchPeriodPurchases(
        from: from,
        to: to,
        sort: sort,
        categoryId: categoryId,
        subCategoryId: subCategoryId,
        itemGroupId: itemGroupId,
      );
  @override
  Stream<List<ReceiptSummary>> watchSummariesByDay({
    required DateTime day,
    required int limit,
  }) =>
      inner.watchSummariesByDay(day: day, limit: limit);
  @override
  Stream<List<ReceiptSummary>> watchSummariesBetween({
    required DateTime from,
    required DateTime to,
    required int limit,
  }) =>
      inner.watchSummariesBetween(from: from, to: to, limit: limit);
  @override
  Stream<List<SupplierTotal>> watchTotalsBySupplier({
    required DateTime from,
    required DateTime to,
  }) =>
      inner.watchTotalsBySupplier(from: from, to: to);
  @override
  Stream<List<CategoryTotal>> watchTotalsByCategory({
    required DateTime from,
    required DateTime to,
  }) =>
      inner.watchTotalsByCategory(from: from, to: to);
  @override
  Stream<List<SubCategoryTotal>> watchTotalsBySubCategory({
    required DateTime from,
    required DateTime to,
  }) =>
      inner.watchTotalsBySubCategory(from: from, to: to);
  @override
  Stream<List<ItemGroupTotal>> watchTotalsByItemGroup({
    required DateTime from,
    required DateTime to,
  }) =>
      inner.watchTotalsByItemGroup(from: from, to: to);
  @override
  Stream<List<ItemTotal>> watchTopItems({
    required DateTime from,
    required DateTime to,
  }) =>
      inner.watchTopItems(from: from, to: to);
  @override
  Stream<List<ItemQtyTotal>> watchTopItemsByUnit({
    required DateTime from,
    required DateTime to,
    required int unitId,
  }) =>
      inner.watchTopItemsByUnit(from: from, to: to, unitId: unitId);
  @override
  Future<int> insertReceiptWithLines({
    required DateTime date,
    required int supplierId,
    required List<ReceiptLineInput> lines,
  }) async {
    await gate.future;
    return inner.insertReceiptWithLines(
      date: date,
      supplierId: supplierId,
      lines: lines,
    );
  }
  @override
  Future<void> updateReceiptWithLines({
    required int id,
    required DateTime date,
    required int supplierId,
    required List<ReceiptLineInput> lines,
  }) async {
    await gate.future;
    return inner.updateReceiptWithLines(
      id: id,
      date: date,
      supplierId: supplierId,
      lines: lines,
    );
  }
}
