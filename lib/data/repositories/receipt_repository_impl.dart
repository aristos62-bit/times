/// Υλοποίηση `ReceiptRepository` πάνω σε ReceiptDao + ReceiptLineDao —
/// Φάση 2, Βήμα 2.
///
/// Λεπτό repository layer (μηδέν query logic). Εκτός από το standard
/// mapping σε `DataLoadException` (reads), το `insertReceiptWithLines`
/// εκτελεί κεφαλίδα + γραμμές σε ΜΙΑ drift transaction (atomicity §3):
/// αποτυχία → rollback + `SaveReceiptException` (συμβόλαιο Βήμα 1).
///
/// Το lineTotalCents υπολογίζεται στο ReceiptLineDao (SPoT §3) — εδώ
/// περνάνε μόνο τα βασικά πεδία (ReceiptLineInput). Error-mapping μέσω SPoT
/// `guardRepo` (reads) — γράφει ήδη μία φορά ο DAO guard. Χωρίς logging εδώ:
/// οι DAO guards λογκάρουν ήδη τις αποτυχίες μέσα στη transaction.
library;

import '../../core/errors/app_exceptions.dart';
import '../local/daos/purchase_totals_dao.dart';
import '../local/daos/receipt_dao.dart';
import '../local/daos/receipt_line_dao.dart';
import '../local/app_database.dart';
import '../models/chart_totals.dart';
import '../models/receipt_summary.dart';
import 'receipt_repository.dart';
import 'repo_guard.dart';

/// Υλοποίηση με δύο DAOs (κεφαλίδα + γραμμές) και transaction save.
final class ReceiptRepositoryImpl implements ReceiptRepository {
  /// Ο `PurchaseTotalsDao` είναι ΠΡΟΑΙΡΕΤΙΚΟΣ 3ος (31-10-2026): τα tests και
  /// οι fakes που κατασκευάζουν το repo με 2 DAOs συνεχίζουν να δουλεύουν —
  /// μόνο το `database_providers` τον περνά (τα μηνιαία αθροίσματα είναι
  /// read-only analytics του 7ου γραφήματος).
  ReceiptRepositoryImpl(
    this._receiptDao,
    this._lineDao, [
    PurchaseTotalsDao? purchaseTotalsDao,
  ]) : _purchaseTotalsDao = purchaseTotalsDao;

  final ReceiptDao _receiptDao;
  final ReceiptLineDao _lineDao;
  final PurchaseTotalsDao? _purchaseTotalsDao;

  @override
  Stream<List<Receipt>> watchAll() => _receiptDao.watchAll().handleError(
        (Object e, StackTrace s) =>
            Error.throwWithStackTrace(const DataLoadException(), s),
      );

  @override
  Stream<List<ReceiptSummary>> watchRecentSummaries({required int limit}) =>
      _receiptDao.watchRecentSummaries(limit: limit).handleError(
            (Object e, StackTrace s) =>
                Error.throwWithStackTrace(const DataLoadException(), s),
          );

  @override
  Stream<List<ReceiptSummary>> watchSummariesByDay({
    required DateTime day,
    required int limit,
  }) =>
      _receiptDao.watchSummariesByDay(day: day, limit: limit).handleError(
            (Object e, StackTrace s) =>
                Error.throwWithStackTrace(const DataLoadException(), s),
          );

  @override
  Stream<List<ReceiptSummary>> watchSummariesBetween({
    required DateTime from,
    required DateTime to,
    required int limit,
  }) =>
      _receiptDao.watchSummariesBetween(from: from, to: to, limit: limit).handleError(
            (Object e, StackTrace s) =>
                Error.throwWithStackTrace(const DataLoadException(), s),
          );

  @override
  Stream<List<SupplierTotal>> watchTotalsBySupplier({
    required DateTime from,
    required DateTime to,
  }) =>
      _receiptDao.watchTotalsBySupplier(from: from, to: to).handleError(
            (Object e, StackTrace s) =>
                Error.throwWithStackTrace(const DataLoadException(), s),
          );

  @override
  Stream<List<CategoryTotal>> watchTotalsByCategory({
    required DateTime from,
    required DateTime to,
  }) =>
      _receiptDao.watchTotalsByCategory(from: from, to: to).handleError(
            (Object e, StackTrace s) =>
                Error.throwWithStackTrace(const DataLoadException(), s),
          );

  @override
  Stream<List<SubCategoryTotal>> watchTotalsBySubCategory({
    required DateTime from,
    required DateTime to,
  }) =>
      _receiptDao.watchTotalsBySubCategory(from: from, to: to).handleError(
            (Object e, StackTrace s) =>
                Error.throwWithStackTrace(const DataLoadException(), s),
          );

  @override
  Stream<List<ItemGroupTotal>> watchTotalsByItemGroup({
    required DateTime from,
    required DateTime to,
  }) =>
      _receiptDao.watchTotalsByItemGroup(from: from, to: to).handleError(
            (Object e, StackTrace s) =>
                Error.throwWithStackTrace(const DataLoadException(), s),
          );

  @override
  Stream<List<ItemTotal>> watchTopItems({
    required DateTime from,
    required DateTime to,
  }) =>
      _receiptDao.watchTopItems(from: from, to: to).handleError(
            (Object e, StackTrace s) =>
                Error.throwWithStackTrace(const DataLoadException(), s),
          );

  @override
  Stream<List<ItemQtyTotal>> watchTopItemsByUnit({
    required DateTime from,
    required DateTime to,
    required int unitId,
  }) =>
      _receiptDao
          .watchTopItemsByUnit(from: from, to: to, unitId: unitId)
          .handleError(
            (Object e, StackTrace s) =>
                Error.throwWithStackTrace(const DataLoadException(), s),
          );

  @override
  Future<Receipt?> getById(int id) => guardRepo(() => _receiptDao.getById(id));

  @override
  Future<int> countBySupplierId(int supplierId) =>
      guardRepo(() => _receiptDao.countBySupplierId(supplierId));

  @override
  Future<int> countLinesByItemId(int itemId) =>
      guardRepo(() => _lineDao.countByItemId(itemId));

  @override
  Future<int> insert({required DateTime date, required int supplierId}) =>
      guardRepo(() => _receiptDao.insert(date: date, supplierId: supplierId));

  @override
  Future<bool> updateById(int id, {DateTime? date, int? supplierId}) =>
      guardRepo(() => _receiptDao.updateById(id, date: date, supplierId: supplierId));

  @override
  Future<bool> deleteById(int id) => guardRepo(() => _receiptDao.deleteById(id));

  @override
  Stream<List<ReceiptLine>> watchLines(int receiptId) =>
      _lineDao.watchByReceiptId(receiptId).handleError(
            (Object e, StackTrace s) =>
                Error.throwWithStackTrace(const DataLoadException(), s),
          );

  @override
  Future<List<ReceiptLine>> getLines(int receiptId) =>
      guardRepo(() => _lineDao.getByReceiptId(receiptId));

  @override
  Future<ReceiptLine?> getLatestByItemId(int itemId) =>
      guardRepo(() => _lineDao.getLatestByItemId(itemId));

  @override
  Stream<List<ItemPricePoint>> watchItemHistory({
    required int itemId,
    required DateTime from,
    required DateTime to,
  }) =>
      _lineDao
          .watchItemHistory(itemId: itemId, from: from, to: to)
          .handleError(
            (Object e, StackTrace s) =>
                Error.throwWithStackTrace(const DataLoadException(), s),
          );

  @override
  Stream<List<ItemLedgerRow>> watchItemLedger({
    required int itemId,
    required DateTime from,
    required DateTime to,
  }) =>
      _lineDao
          .watchItemLedger(itemId: itemId, from: from, to: to)
          .handleError(
            (Object e, StackTrace s) =>
                Error.throwWithStackTrace(const DataLoadException(), s),
          );

  @override
  Stream<List<PeriodPurchaseRow>> watchPeriodPurchases({
    required DateTime from,
    required DateTime to,
    required PurchasesSort sort,
    int? categoryId,
    int? subCategoryId,
    int? itemGroupId,
  }) =>
      _lineDao
          .watchPeriodPurchases(
            from: from,
            to: to,
            sort: sort,
            categoryId: categoryId,
            subCategoryId: subCategoryId,
            itemGroupId: itemGroupId,
          )
          .handleError(
            (Object e, StackTrace s) =>
                Error.throwWithStackTrace(const DataLoadException(), s),
          );

  @override
  Stream<List<MonthlyPurchaseTotal>> watchMonthlyPurchases(
    AnnualPurchasesQuery query,
  ) =>
      // Lazy fallback: αν το repo κατασκευάστηκε με 2 DAOs (tests/fakes),
      // το analytics DAO φτιάχνεται στην πρώτη κλήση από την ίδια βάση.
      (_purchaseTotalsDao ?? PurchaseTotalsDao(_receiptDao.db))
          .watchMonthlyPurchases(
        from: query.from,
        to: query.to,
        supplierId: query.supplierId,
        categoryId: query.categoryId,
        subCategoryId: query.subCategoryId,
        itemGroupId: query.itemGroupId,
      )
          .handleError(
        (Object e, StackTrace s) =>
            Error.throwWithStackTrace(const DataLoadException(), s),
      );

  @override
  Future<int> insertReceiptWithLines({
    required DateTime date,
    required int supplierId,
    required List<ReceiptLineInput> lines,
  }) async {
    try {
      return await _receiptDao.db.transaction(() async {
        final receiptId =
            await _receiptDao.insert(date: date, supplierId: supplierId);
        for (final line in lines) {
          await _lineDao.insert(
            receiptId: receiptId,
            itemId: line.itemId,
            unitId: line.unitId,
            quantity: line.quantity,
            priceCents: line.priceCents,
            discountCents: line.discountCents,
          );
        }
        return receiptId;
      });
    } on Exception {
      // Rollback automatic (drift) — αναδύεται μόνο το mapped exception.
      throw const SaveReceiptException();
    }
  }

  @override
  Future<void> updateReceiptWithLines({
    required int id,
    required DateTime date,
    required int supplierId,
    required List<ReceiptLineInput> lines,
  }) async {
    try {
      await _receiptDao.db.transaction(() async {
        final updated = await _receiptDao.updateById(
          id,
          date: date,
          supplierId: supplierId,
        );
        if (!updated) throw const DataLoadException();
        await (_receiptDao.db.delete(_receiptDao.db.receiptLines)
              ..where((t) => t.receiptId.equals(id)))
            .go();
        for (final line in lines) {
          await _lineDao.insert(
            receiptId: id,
            itemId: line.itemId,
            unitId: line.unitId,
            quantity: line.quantity,
            priceCents: line.priceCents,
            discountCents: line.discountCents,
          );
        }
      });
    } on DataLoadException {
      rethrow;
    } on Exception {
      // Rollback automatic (drift) — αναδύεται μόνο το mapped exception.
      throw const SaveReceiptException();
    }
  }
}