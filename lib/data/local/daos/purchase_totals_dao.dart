/// DAO ανάγνωσης αθροισμάτων αγορών για την «Ετήσια πορεία αγορών ανά μήνα»
/// (§2.1 · 31-10-2026 — 7ο γράφημα Κεντρικής).
///
/// Γιατί ξεχωριστό DAO (απόφαση Ζ′): το `ReceiptLineDao` είναι ήδη 405 γραμμές
/// και το `ReceiptDao` 495 — το analytics query + τεκμηρίωση θα τα περνούσε
/// το όριο των 500 (κανόνας 7). Εδώ ζουν ΜΟΝΟ αναγνώσεις (κανένα write, καμία
/// οντότητα): ο `ReceiptLineDao` παραμένει ο μοναδικός writer των γραμμών.
///
/// Κρίσιμο (Drift 2.35): οι `DateTime` στήλες αποθηκεύονται ως **unix
/// seconds** (INTEGER), άρα το `strftime` ΧΡΕΙΑΖΕΤΑΙ `'unixepoch','localtime'`
/// — χωρίς αυτά ο μήνας βγαίνει λάθος (1970 / UTC μετατόπιση σε DST όρια).
library;

import 'package:drift/drift.dart';

import '../../models/chart_totals.dart';
import '../base_dao.dart';

/// Read-only αθροίσματα αγορών (projections — καμία οντότητα).
class PurchaseTotalsDao extends BaseDao {
  PurchaseTotalsDao(super.db);

  /// Παρακολουθεί τα σύνολα αγορών ΑΝΑ ΜΗΝΑ μέσα στο `[from, to)` (§2.1 ·
  /// 31-10-2026).
  ///
  /// Επιστρέφει **σπάνια** λίστα (μόνο μήνες με κίνηση, 1..12) — το γέμισμα
  /// σε 12 σημεία γίνεται στο domain (`toMonthlySeries`), όχι σε SQL.
  ///
  /// Φίλτρα (όλα προαιρετικά, `null` = «όλα» στο επίπεδο):
  ///   * [supplierId] → `receipts.supplier_id` (orthogonal στο κατάλογο)
  ///   * [categoryId] → `sub_categories.category_id`
  ///   * [subCategoryId] → `item_groups.sub_category_id` (μέσω items)
  ///   * [itemGroupId] → `items.item_group_id`
  ///
  /// `readsFrom` περιλαμβάνει ΟΛΟΥΣ τους πίνακες του join: save/update/delete
  /// απόδειξης ή αλλαγή καταλόγου → αυτόματο re-emit (live watch).
  /// Ομαδοποίηση/ταξινόμηση στη SQL (precedent totals §2.1), ποσά πάντα από
  /// το αποθηκευμένο `lineTotalCents` (§3 — κανένα float).
  Stream<List<MonthlyPurchaseTotal>> watchMonthlyPurchases({
    required DateTime from,
    required DateTime to,
    int? supplierId,
    int? categoryId,
    int? subCategoryId,
    int? itemGroupId,
  }) => guardStream('Ανάγνωση μηνιαίων αγορών', () {
    final filters = <String>['r.date >= ?', 'r.date < ?'];
    final variables = <Variable>[
      Variable.withDateTime(from),
      Variable.withDateTime(to),
    ];
    if (supplierId != null) {
      filters.add('r.supplier_id = ?');
      variables.add(Variable.withInt(supplierId));
    }
    if (categoryId != null) {
      filters.add('sc.category_id = ?');
      variables.add(Variable.withInt(categoryId));
    }
    if (subCategoryId != null) {
      filters.add('ig.sub_category_id = ?');
      variables.add(Variable.withInt(subCategoryId));
    }
    if (itemGroupId != null) {
      filters.add('i.item_group_id = ?');
      variables.add(Variable.withInt(itemGroupId));
    }
    return db
        .customSelect(
          '''
        SELECT CAST(strftime('%m', r.date, 'unixepoch', 'localtime') AS INTEGER)
                 AS month,
               SUM(l.line_total_cents) AS totalCents
        FROM receipts r
        INNER JOIN receipt_lines l   ON l.receipt_id = r.id
        INNER JOIN items i           ON i.id = l.item_id
        INNER JOIN item_groups ig    ON ig.id = i.item_group_id
        INNER JOIN sub_categories sc ON sc.id = ig.sub_category_id
        WHERE ${filters.join(' AND ')}
        GROUP BY month
        ORDER BY month ASC
      ''',
          variables: variables,
          readsFrom: {
            db.receipts,
            db.receiptLines,
            db.items,
            db.itemGroups,
            db.subCategories,
          },
        )
        .watch()
        .map(
          (rows) => rows
              .map(
                (row) => (
                  month: row.read<int>('month'),
                  totalCents: row.read<int>('totalCents'),
                ),
              )
              .toList(),
        );
  });
}
