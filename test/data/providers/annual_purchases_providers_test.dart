/// Tests — providers «Ετήσιας πορείας αγορών ανά μήνα» (§2.1 · 31-10-2026).
///
/// 1. [annualPurchasesSeriesProvider]: autoDispose family → `toMonthlySeries`
///    (12 σημεία) πάνω από το repo (stub — καμία DB).
/// 2. [annualSubCategoryOptionsProvider] / [annualItemGroupOptionsProvider]:
///    in-memory Drift (pattern DAO tests) — nullable parent constraint.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:times/data/local/app_database.dart';
import 'package:times/data/local/daos/category_dao.dart';
import 'package:times/data/local/daos/item_group_dao.dart';
import 'package:times/data/local/daos/sub_category_dao.dart';
import 'package:times/data/models/chart_totals.dart';
import 'package:times/data/providers/annual_purchases_providers.dart';
import 'package:times/data/providers/database_providers.dart';
import 'package:times/data/repositories/receipt_repository.dart';

import '../local/helpers/in_memory_db.dart';

/// Stub repository: μόνο το `watchMonthlyPurchases` χρησιμοποιείται εδώ.
/// `noSuchMethod` καλύπτει τα υπόλοιπα μέλη του interface (ποτέ δεν καλούνται).
class _StubReceiptRepository implements ReceiptRepository {
  _StubReceiptRepository(this.rows);

  final List<MonthlyPurchaseTotal> rows;
  AnnualPurchasesQuery? lastQuery;

  @override
  Stream<List<MonthlyPurchaseTotal>> watchMonthlyPurchases(
    AnnualPurchasesQuery query,
  ) {
    lastQuery = query;
    return Stream.value(rows);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  /// Διαβάζει StreamProvider κρατώντας ΟΝΤΩΣ ζωντανή τη συνδρομή (Riverpod 3:
  /// το σκέτο `read(...future)` μπορεί να αποδεσμεύσει το element πριν emit).
  Future<List<T>> readProvider<T>(
    ProviderContainer container,
    StreamProvider<List<T>> provider,
  ) async {
    final sub = container.listen(provider, (_, _) {});
    addTearDown(sub.close);
    return container.read(provider.future);
  }

  group('annualPurchasesSeriesProvider', () {
    test('σπάνια rows → 12 σημεία + πέρασμα του query στο repo', () async {
      final repo = _StubReceiptRepository(const [(month: 2, totalCents: 500)]);
      final container = ProviderContainer(
        overrides: [receiptRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);
      final query = (
        from: DateTime(2026, 1, 1),
        to: DateTime(2027, 1, 1),
        supplierId: 4,
        categoryId: null,
        subCategoryId: null,
        itemGroupId: null,
      );
      final series = await readProvider(
        container,
        annualPurchasesSeriesProvider(query),
      );
      expect(series, hasLength(12));
      expect(series[1], (month: 2, totalCents: 500));
      expect(series[0], (month: 1, totalCents: 0));
      expect(repo.lastQuery, query);
    });
  });

  group('annualSubCategoryOptionsProvider', () {
    late AppDatabase db;
    late ProviderContainer container;
    late CategoryDao categoryDao;
    late SubCategoryDao subCategoryDao;

    setUp(() async {
      db = inMemoryDb();
      addTearDown(db.close);
      categoryDao = CategoryDao(db);
      subCategoryDao = SubCategoryDao(db);
      container = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(container.dispose);
    });

    test('κενό query → [] (χωρίς αποτελέσματα, όχι loading)', () async {
      await subCategoryDao.insert(
          categoryId: await categoryDao.insert(name: 'Α'), name: 'Γάλα');
      final result = await readProvider(
        container,
        annualSubCategoryOptionsProvider((categoryId: null, query: '  ')),
      );
      expect(result, isEmpty);
    });

    test('categoryId null → αναζήτηση σε ΟΛΕΣ τις κατηγορίες', () async {
      final a = await categoryDao.insert(name: 'ΤΡΟΦΙΜΑ');
      final b = await categoryDao.insert(name: 'ΠΟΤΑ');
      await subCategoryDao.insert(categoryId: a, name: 'Γάλα');
      await subCategoryDao.insert(categoryId: b, name: 'Γάλα σόγιας');
      await subCategoryDao.insert(categoryId: a, name: 'Ψωμί');
      final result = await readProvider(
        container,
        annualSubCategoryOptionsProvider((categoryId: null, query: 'γαλ')),
      );
      expect(result.map((s) => s.name), containsAll(['Γάλα', 'Γάλα σόγιας']));
      expect(result, hasLength(2));
    });

    test('categoryId ορισμένο → μόνο οι υποκατηγορίες της', () async {
      final a = await categoryDao.insert(name: 'ΤΡΟΦΙΜΑ');
      final b = await categoryDao.insert(name: 'ΠΟΤΑ');
      await subCategoryDao.insert(categoryId: a, name: 'Γάλα');
      await subCategoryDao.insert(categoryId: b, name: 'Γάλα σόγιας');
      final result = await readProvider(
        container,
        annualSubCategoryOptionsProvider((categoryId: a, query: 'γαλ')),
      );
      expect(result, hasLength(1));
      expect(result.single.name, 'Γάλα');
    });
  });

  group('annualItemGroupOptionsProvider', () {
    late AppDatabase db;
    late ProviderContainer container;
    late ItemGroupDao itemGroupDao;
    late SubCategoryDao subCategoryDao;

    setUp(() async {
      db = inMemoryDb();
      addTearDown(db.close);
      final categoryId = await CategoryDao(db).insert(name: 'ΤΡΟΦΙΜΑ');
      subCategoryDao = SubCategoryDao(db);
      itemGroupDao = ItemGroupDao(db);
      final dairyId =
          await subCategoryDao.insert(categoryId: categoryId, name: 'Γαλακτοκομικά');
      final bakeryId =
          await subCategoryDao.insert(categoryId: categoryId, name: 'Αρτοποιία');
      await itemGroupDao.insert(subCategoryId: dairyId, name: 'Φρέσκα');
      await itemGroupDao.insert(subCategoryId: bakeryId, name: 'Φρέσκα ψωμιά');
      container = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(container.dispose);
    });

    test('subCategoryId null → όλα τα τμήματα που ταιριάζουν', () async {
      final result = await readProvider(
        container,
        annualItemGroupOptionsProvider((subCategoryId: null, query: 'φρεσ')),
      );
      expect(result, hasLength(2));
    });

    test('subCategoryId ορισμένο → μόνο τα δικά της τμήματα', () async {
      final subCategories = await subCategoryDao.watchAll().first;
      final dairy = subCategories.firstWhere((s) => s.name == 'Γαλακτοκομικά');
      final result = await readProvider(
        container,
        annualItemGroupOptionsProvider((subCategoryId: dairy.id, query: 'φρεσ')),
      );
      expect(result, hasLength(1));
      expect(result.single.name, 'Φρέσκα');
    });
  });
}
