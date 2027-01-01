/// Test ροής (real DB) — «Ετήσια πορεία αγορών ανά μήνα»: φίλτρο → γράφημα →
/// «Καθαρισμός φίλτρων» → το γράφημα επιστρέφει στο ΠΛΗΡΕΣ έτος.
///
/// Αναπαράγει το πραγματικό wiring (card → `annualPurchasesSeriesProvider` →
/// `PurchaseTotalsDao`), όχι canned series — bug report 01-11-2026: «τα πεδία
/// καθαρίζουν αλλά το γράφημα δεν καθαρίζει».
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:times/core/constants/app_strings.dart';
import 'package:times/data/local/app_database.dart';
import 'package:times/data/local/daos/category_dao.dart';
import 'package:times/data/local/daos/item_dao.dart';
import 'package:times/data/local/daos/item_group_dao.dart';
import 'package:times/data/local/daos/receipt_dao.dart';
import 'package:times/data/local/daos/receipt_line_dao.dart';
import 'package:times/data/local/daos/sub_category_dao.dart';
import 'package:times/data/local/daos/supplier_dao.dart';
import 'package:times/data/local/daos/unit_dao.dart';
import 'package:times/data/providers/database_providers.dart';
import 'package:times/presentation/home/controllers/annual_purchases_filter_controller.dart';
import 'package:times/presentation/home/widgets/annual_purchases_card.dart';

import '../../../data/local/helpers/in_memory_db.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = inMemoryDb();
    addTearDown(db.close);
  });

  /// Κατηγορία → υποκατηγορία → τμήμα → είδος (FK chain του DAO join).
  Future<int> seedItem(int categoryId, int subCategoryId, String name) async {
    final groupId = await ItemGroupDao(db).insert(
      subCategoryId: subCategoryId,
      name: 'Τμήμα $name',
    );
    return ItemDao(db).insert(itemGroupId: groupId, name: name);
  }

  Future<int> seed() async {
    final supplier = await SupplierDao(db).insert(name: 'ΜΑΡΚΕΤ');
    final unit = await UnitDao(db).insert(name: 'Τεμάχιο', abbreviation: 'τεμ');

    final food = await CategoryDao(db).insert(name: 'ΤΡΟΦΙΜΑ');
    final drinks = await CategoryDao(db).insert(name: 'ΠΟΤΑ');
    final foodSub =
        await SubCategoryDao(db).insert(categoryId: food, name: 'Γαλακτοκομικά');
    final drinksSub =
        await SubCategoryDao(db).insert(categoryId: drinks, name: 'Αναψυκτικά');
    final milk = await seedItem(food, foodSub, 'Γάλα');
    final cola = await seedItem(drinks, drinksSub, 'Κόλα');

    // Μάρτιος: 5,00 € (ΤΡΟΦΙΜΑ) · Μάιος: 3,00 € (ΠΟΤΑ).
    final march = await ReceiptDao(db)
        .insert(date: DateTime(2026, 3, 10), supplierId: supplier);
    await ReceiptLineDao(db).insert(
      receiptId: march,
      itemId: milk,
      unitId: unit,
      quantity: 1,
      priceCents: 500,
    );
    final may = await ReceiptDao(db)
        .insert(date: DateTime(2026, 5, 20), supplierId: supplier);
    await ReceiptLineDao(db).insert(
      receiptId: may,
      itemId: cola,
      unitId: unit,
      quantity: 1,
      priceCents: 300,
    );
    return food;
  }

  testWidgets('φίλτρο κατηγορίας → «Καθαρισμός φίλτρων» → πλήρες έτος',
      (tester) async {
    final foodId = await seed();
    final range = (from: DateTime(2026, 1, 1), to: DateTime(2027, 1, 1));

    ProviderContainer? container;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Consumer(
                builder: (context, ref, _) {
                  container = ProviderScope.containerOf(context);
                  return AnnualPurchasesCard(range: range);
                },
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Αφετηρία: όλο το έτος (5,00 + 3,00).
    expect(find.text('8,00 €'), findsOneWidget);
    expect(find.text(AppStrings.annualPurchasesClearFilters), findsNothing);

    // Φίλτρο ΤΡΟΦΙΜΑ → μόνο Μάρτιος.
    container!
        .read(annualPurchasesFilterProvider.notifier)
        .selectCategory(foodId);
    await tester.pumpAndSettle();
    expect(find.text('5,00 €'), findsOneWidget);
    expect(find.text('8,00 €'), findsNothing);

    // Καθαρισμός → ΠΡΕΠΕΙ να επιστρέψει στο πλήρες έτος.
    await tester.tap(find.text(AppStrings.annualPurchasesClearFilters));
    await tester.pumpAndSettle();
    expect(find.text('8,00 €'), findsOneWidget);
    expect(find.text('5,00 €'), findsNothing);
    expect(container!.read(annualPurchasesFilterProvider).isEmpty, isTrue);
    expect(tester.takeException(), isNull);
  });
}
