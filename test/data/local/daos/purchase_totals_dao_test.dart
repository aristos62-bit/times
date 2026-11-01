/// Unit tests — `PurchaseTotalsDao.watchMonthlyPurchases` (§2.1 ·
/// 31-10-2026 — 7ο γράφημα «Ετήσια πορεία αγορών ανά μήνα»).
///
/// Πραγματική in-memory Drift βάση (pattern `receipt_period_purchases_test`):
/// επαληθεύεται η ομαδοποίηση ανά ΤΟΠΙΚΟ μήνα (unix seconds + localtime), τα
/// όρια `[from, to)`, τα 4 προαιρετικά φίλτρα και το live re-emit (readsFrom).
library;

import 'package:flutter_test/flutter_test.dart';

import 'package:times/core/constants/app_strings.dart';
import 'package:times/data/local/app_database.dart';
import 'package:times/data/local/daos/category_dao.dart';
import 'package:times/data/local/daos/item_dao.dart';
import 'package:times/data/local/daos/item_group_dao.dart';
import 'package:times/data/local/daos/purchase_totals_dao.dart';
import 'package:times/data/local/daos/receipt_dao.dart';
import 'package:times/data/local/daos/receipt_line_dao.dart';
import 'package:times/data/local/daos/sub_category_dao.dart';
import 'package:times/data/local/daos/supplier_dao.dart';
import 'package:times/data/local/daos/unit_dao.dart';
import 'package:times/data/models/chart_totals.dart';

import '../helpers/in_memory_db.dart';

void main() {
  late AppDatabase db;
  late PurchaseTotalsDao dao;

  late int milkId;
  late int breadId;
  late int kiloId;
  late int pieceId;
  late int markosId;
  late int ermisId;
  late int foodId;
  late int bakeryId;
  late int dairyId;
  late int freshId;
  late int breadSubId;
  late int breadGroupId;

  /// Κατάλογος: ΤΡΟΦΙΜΑ ▸ Γαλακτοκομικά ▸ Φρέσκα ▸ Γάλα (κιλό) και
  /// ΑΡΤΟΣΚΕΥΑΣΜΑΤΑ ▸ Ψωμιά ▸ Φραντζόλες ▸ Ψωμί (τεμάχιο).
  Future<void> seedCatalog() async {
    kiloId = await UnitDao(db).insert(
      name: 'Κιλό',
      abbreviation: 'κιλ',
      allowsDecimal: true,
    );
    pieceId = await UnitDao(db).insert(name: 'Τεμάχιο', abbreviation: 'τεμ');
    foodId = await CategoryDao(db).insert(name: 'ΤΡΟΦΙΜΑ');
    dairyId = await SubCategoryDao(db)
        .insert(categoryId: foodId, name: 'Γαλακτοκομικά');
    freshId =
        await ItemGroupDao(db).insert(subCategoryId: dairyId, name: 'Φρέσκα');
    milkId = await ItemDao(db).insert(
      itemGroupId: freshId,
      name: 'Γάλα',
      defaultUnitId: kiloId,
    );
    bakeryId = await CategoryDao(db).insert(name: 'ΑΡΤΟΣΚΕΥΑΣΜΑΤΑ');
    breadSubId = await SubCategoryDao(db)
        .insert(categoryId: bakeryId, name: 'Ψωμιά');
    breadGroupId =
        await ItemGroupDao(db).insert(subCategoryId: breadSubId, name: 'Φραντζόλες');
    breadId = await ItemDao(db).insert(
      itemGroupId: breadGroupId,
      name: 'Ψωμί',
      defaultUnitId: pieceId,
    );
    markosId = await SupplierDao(db).insert(name: 'Μάρκος');
    ermisId = await SupplierDao(db).insert(name: 'Ερμής');
  }

  /// Απόδειξη + γραμμή (το `lineTotalCents` υπολογίζεται στο DAO — §3).
  Future<void> seedLine({
    required DateTime date,
    required int itemId,
    required int supplierId,
    required int unitId,
    double quantity = 1,
    int priceCents = 100,
  }) async {
    final receiptId = await ReceiptDao(db).insert(
      date: date,
      supplierId: supplierId,
    );
    await ReceiptLineDao(db).insert(
      receiptId: receiptId,
      itemId: itemId,
      unitId: unitId,
      quantity: quantity,
      priceCents: priceCents,
    );
  }

  /// Το έτος 2026 (σταθερό — καμία εξάρτηση από `DateTime.now`).
  final from = DateTime(2026, 1, 1);
  final to = DateTime(2027, 1, 1);

  Future<List<MonthlyPurchaseTotal>> read({
    DateTime? rangeFrom,
    DateTime? rangeTo,
    int? supplierId,
    int? categoryId,
    int? subCategoryId,
    int? itemGroupId,
  }) =>
      dao
          .watchMonthlyPurchases(
            from: rangeFrom ?? from,
            to: rangeTo ?? to,
            supplierId: supplierId,
            categoryId: categoryId,
            subCategoryId: subCategoryId,
            itemGroupId: itemGroupId,
          )
          .first;

  setUp(() async {
    db = inMemoryDb();
    dao = PurchaseTotalsDao(db);
    await seedCatalog();
  });

  tearDown(() async => await db.close());

  group('PurchaseTotalsDao.watchMonthlyPurchases', () {
    test('κενή βάση → [] (όχι 12 μηδενικά — το γέμισμα είναι του domain)',
        () async {
      expect(await read(), isEmpty);
    });

    test('ομαδοποιεί ανά μήνα + αθροίζει γραμμές ίδιου μήνα', () async {
      await seedLine(
        date: DateTime(2026, 1, 5),
        itemId: milkId,
        supplierId: markosId,
        unitId: kiloId,
        quantity: 2,
        priceCents: 100, // 200
      );
      await seedLine(
        date: DateTime(2026, 1, 20),
        itemId: breadId,
        supplierId: ermisId,
        unitId: pieceId,
        quantity: 1,
        priceCents: 200, // 200
      );
      await seedLine(
        date: DateTime(2026, 2, 3),
        itemId: milkId,
        supplierId: markosId,
        unitId: kiloId,
        quantity: 3,
        priceCents: 100, // 300
      );
      final rows = await read();
      expect(rows, [
        (month: 1, totalCents: 400),
        (month: 2, totalCents: 300),
      ]);
    });

    test('όρια [from, to): έξω από το έτος δεν μετράει', () async {
      await seedLine(
        date: DateTime(2025, 12, 31),
        itemId: milkId,
        supplierId: markosId,
        unitId: kiloId,
        priceCents: 900,
      );
      await seedLine(
        date: DateTime(2026, 1, 1),
        itemId: milkId,
        supplierId: markosId,
        unitId: kiloId,
        priceCents: 100,
      );
      // 1η Ιαν 2027 = to (exclusive) → έξω.
      await seedLine(
        date: DateTime(2027, 1, 1),
        itemId: milkId,
        supplierId: markosId,
        unitId: kiloId,
        priceCents: 700,
      );
      final rows = await read();
      expect(rows, [(month: 1, totalCents: 100)]);
    });

    test('φίλτρο προμηθευτή (orthogonal στο κατάλογο)', () async {
      await seedLine(
        date: DateTime(2026, 1, 5),
        itemId: milkId,
        supplierId: markosId,
        unitId: kiloId,
        priceCents: 100,
      );
      await seedLine(
        date: DateTime(2026, 1, 6),
        itemId: breadId,
        supplierId: ermisId,
        unitId: pieceId,
        priceCents: 200,
      );
      expect(await read(supplierId: markosId), [(month: 1, totalCents: 100)]);
      expect(await read(supplierId: ermisId), [(month: 1, totalCents: 200)]);
    });

    test('φίλτρα καταλόγου: category → subCategory → itemGroup', () async {
      await seedLine(
        date: DateTime(2026, 3, 2),
        itemId: milkId,
        supplierId: markosId,
        unitId: kiloId,
        priceCents: 100,
      );
      await seedLine(
        date: DateTime(2026, 3, 3),
        itemId: breadId,
        supplierId: ermisId,
        unitId: pieceId,
        priceCents: 200,
      );
      expect(await read(categoryId: foodId), [(month: 3, totalCents: 100)]);
      expect(await read(subCategoryId: dairyId), [(month: 3, totalCents: 100)]);
      expect(await read(itemGroupId: freshId), [(month: 3, totalCents: 100)]);
      expect(
        await read(itemGroupId: breadGroupId),
        [(month: 3, totalCents: 200)],
      );
      // Ασύμβατος συνδυασμός → κενό (AND σε όλα τα επίπεδα).
      expect(
        await read(categoryId: foodId, supplierId: ermisId),
        isEmpty,
      );
    });

    test('συνδυασμός τριών φίλτρων σε ένα υποδέντρο', () async {
      await seedLine(
        date: DateTime(2026, 5, 9),
        itemId: breadId,
        supplierId: ermisId,
        unitId: pieceId,
        priceCents: 200,
      );
      expect(
        await read(
          categoryId: bakeryId,
          subCategoryId: breadSubId,
          itemGroupId: breadGroupId,
          supplierId: ermisId,
        ),
        [(month: 5, totalCents: 200)],
      );
    });

    test('live: νέα γραμμή ίδιου μήνα → re-emit με το νέο σύνολο', () async {
      await seedLine(
        date: DateTime(2026, 4, 4),
        itemId: milkId,
        supplierId: markosId,
        unitId: kiloId,
        priceCents: 100,
      );
      final stream = dao.watchMonthlyPurchases(from: from, to: to);
      final first = await stream.first;
      expect(first, [(month: 4, totalCents: 100)]);
      await seedLine(
        date: DateTime(2026, 4, 8),
        itemId: milkId,
        supplierId: markosId,
        unitId: kiloId,
        priceCents: 100,
      );
      // Νέα συνδρομή = φρέσκο query (το watch ενημερώνεται από τα readsFrom).
      expect(await stream.first, [(month: 4, totalCents: 200)]);
    });
  });

  group('monthShortLabels (SPoT — δείκτης μήνα στο UI)', () {
    test('12 ετικέτες, index 0 = Ιανουάριος', () {
      expect(AppStrings.monthShortLabels, hasLength(12));
      expect(AppStrings.monthShortLabels[0], 'Ιαν');
      expect(AppStrings.monthShortLabels[11], 'Δεκ');
    });
  });
}
