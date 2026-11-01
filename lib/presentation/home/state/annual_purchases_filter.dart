/// SPoT state — φίλτρα της «Ετήσιας πορείας αγορών ανά μήνα» (§2.1 ·
/// 31-10-2026 — 7ο γράφημα Κεντρικής).
///
/// Freezed immutable state (pattern `HomeChartConfig`): τα 4 nullable ids είναι
/// τα φίλτρα της κάρτας — `null` = «όλα» στο επίπεδο. ΚΑΜΙΑ persistence:
/// τα φίλτρα είναι προσωρινή προβολή και μηδενίζονται σε κάθε launch
/// (απόφαση — δεν γράφονται σε SharedPreferences).
///
/// Αλυσίδα καταλόγου: category → subCategory → itemGroup (κάθε επιλογή
/// γονέα μηδενίζει τα παιδιά — ευθύνη του controller). Ο supplier είναι
/// ορθογώνιος (δεν επηρεάζει την αλυσίδα).
library;

import 'package:freezed_annotation/freezed_annotation.dart';

part 'annual_purchases_filter.freezed.dart';

/// Φίλτρα κάρτας: προμηθευτής + αλυσίδα καταλόγου (`null` = όλα).
@freezed
abstract class AnnualPurchasesFilter with _$AnnualPurchasesFilter {
  const AnnualPurchasesFilter._();

  const factory AnnualPurchasesFilter({
    int? supplierId,
    int? categoryId,
    int? subCategoryId,
    int? itemGroupId,
  }) = _AnnualPurchasesFilter;

  /// Κανένα φίλτρο — η κάρτα δείχνει το πλήρες σύνολο του έτους.
  bool get isEmpty =>
      supplierId == null &&
      categoryId == null &&
      subCategoryId == null &&
      itemGroupId == null;

  /// Φίλτρο καταλόγου (οτιδήποτε βαθύτερο από τον προμηθευτή) — καθορίζει
  /// πότε εμφανίζεται το «Καθαρισμός φίλτρων» όταν δεν υπάρχει προμηθευτής.
  bool get hasCatalogFilter =>
      categoryId != null || subCategoryId != null || itemGroupId != null;
}
