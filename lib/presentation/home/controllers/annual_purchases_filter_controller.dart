/// Controller φίλτρων «Ετήσιας πορείας αγορών ανά μήνα» (§2.1 ·
/// 31-10-2026 — 7ο γράφημα Κεντρικής).
///
/// Plain `Notifier<AnnualPurchasesFilter>` (pattern `HomeChartConfigController`):
/// το state είναι σύγχρονο και ΜΟΝΟ μνήμης — κανένα save, καμία ανάγνωση
/// βάσης εδώ. NON-autoDispose: τα φίλτρα ζουν όσο η εφαρμογή (χωρίς
/// persistence → reset στο επόμενο launch).
///
/// Κανόνες αλυσίδας (απόφαση):
///   * Αλλαγή **προμηθευτή** → κρατά τα βαθύτερα φίλτρα (ορθογώνιος άξονας).
///   * Αλλαγή **κατηγορίας** → μηδενίζει υποκατηγορία + τμήμα.
///   * Αλλαγή **υποκατηγορίας** → μηδενίζει τμήμα.
///   * Αλλαγή **τμήματος** → μόνο αυτό.
/// Equality gate: ίδια τιμή → κανένα re-notify.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/annual_purchases_filter.dart';

/// SPoT provider φίλτρων της ετήσιας πορείας αγορών.
final annualPurchasesFilterProvider = NotifierProvider<
    AnnualPurchasesFilterController, AnnualPurchasesFilter>(
  AnnualPurchasesFilterController.new,
);

/// Controller επιλογών των 4 φίλτρων (χωρίς logging — συχνή UI ενέργεια).
class AnnualPurchasesFilterController extends Notifier<AnnualPurchasesFilter> {
  /// Αρχική κατάσταση: κανένα φίλτρο («όλα» σε κάθε επίπεδο).
  @override
  AnnualPurchasesFilter build() => const AnnualPurchasesFilter();

  /// Επιλογή προμηθευτή (null = όλοι) — ΔΕΝ αγγίζει την αλυσίδα καταλόγου.
  void selectSupplier(int? supplierId) {
    if (state.supplierId == supplierId) return;
    state = state.copyWith(supplierId: supplierId);
  }

  /// Επιλογή κατηγορίας (null = όλες) — μηδενίζει υποκατηγορία + τμήμα.
  void selectCategory(int? categoryId) {
    if (state.categoryId == categoryId) return;
    state = state.copyWith(
      categoryId: categoryId,
      subCategoryId: null,
      itemGroupId: null,
    );
  }

  /// Επιλογή υποκατηγορίας (null = όλες) — μηδενίζει τμήμα.
  void selectSubCategory(int? subCategoryId) {
    if (state.subCategoryId == subCategoryId) return;
    state = state.copyWith(
      subCategoryId: subCategoryId,
      itemGroupId: null,
    );
  }

  /// Επιλογή τμήματος (null = όλα).
  void selectItemGroup(int? itemGroupId) {
    if (state.itemGroupId == itemGroupId) return;
    state = state.copyWith(itemGroupId: itemGroupId);
  }

  /// Καθαρισμός ΟΛΩΝ των φίλτρων («Όλοι οι προμηθευτές» / «Καθαρισμός
  /// φίλτρων» — πλήρες reset, απόφαση Ε/ΣΤ).
  void clearAll() {
    if (state.isEmpty) return;
    state = const AnnualPurchasesFilter();
  }
}
