/// Providers «Ετήσιας πορείας αγορών ανά μήνα» (§2.1 · 31-10-2026 — 7ο
/// γράφημα Κεντρικής).
///
/// Περιεχόμενο:
///   * [annualPurchasesSeriesProvider] — `autoDispose.family` ανά
///     [AnnualPurchasesQuery]: ζωντανό DB watch που μετατρέπεται σε ΠΛΗΡΗ
///     σειρά 12 σημείων (`toMonthlySeries`, domain helper). autoDispose όπως
///     όλες οι chart families (αποδέσμευση watch σε αλλαγή έτους/φίλτρου —
///     εξαίρεση §2.1, βλ. `stream_providers.dart`).
///   * [annualSubCategoryOptionsProvider] / [annualItemGroupOptionsProvider] —
///     LIVE αναζήτηση για τα dropdowns της κάρτας. Ζουν ΕΔΩ (όχι στο
///     `stream_providers.dart`, ήδη 551 γρ.) και είναι «ανοιχτές» εκδόσεις των
///     `subCategorySearchProvider`/`itemGroupSearchProvider`: το parent id
///     είναι nullable (`null` = αναζήτηση σε ΟΛΑ), γιατί το φίλτρο της κάρτας
///     επιτρέπει επιλογή παιδιού χωρίς επιλεγμένο γονέα.
///
/// Ο προμηθευτής επαναχρησιμοποιεί το υπάρχον `supplierSearchProvider`
/// (ίδιο family `String → List<Supplier>`, κανένα νέο query layer).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/greek_text_normalizer.dart';
import '../../domain/services/chart_helpers.dart';
import '../local/app_database.dart';
import '../models/chart_totals.dart';
import 'database_providers.dart';

/// Σειρά 12 σημείων (μήνας → λεπτά) για την κάρτα — `autoDispose.family` ανά
/// [AnnualPurchasesQuery].
///
/// Η SQL επιστρέφει ΜΟΝΟ μήνες με κίνηση· το `toMonthlySeries` συμπληρώνει
/// τους υπόλοιπους με `0` (μήνες χωρίς αγορές = 0 €, απόφαση Α). Καμία
/// πρόσθετη λογική εδώ (σφάλματα ήδη `DataLoadException` από το repo).
final annualPurchasesSeriesProvider = StreamProvider.autoDispose
    .family<List<MonthlyPurchaseTotal>, AnnualPurchasesQuery>(
  (ref, query) => ref
      .watch(receiptRepositoryProvider)
      .watchMonthlyPurchases(query)
      .map(
        (rows) => toMonthlySeries({
          for (final row in rows) row.month: row.totalCents,
        }),
      ),
);

/// LIVE αναζήτηση υποκατηγοριών για το φίλτρο της κάρτας.
///
/// `categoryId == null` → αναζήτηση σε ΟΛΕΣ τις υποκατηγορίες· αλλιώς μόνο
/// στις υποκατηγορίες της κατηγορίας (in-memory πάνω στο ήδη-φορτωμένο
/// stream — κανένα νέο query layer). Κενό query → `[]` (Stream.value:
/// εκπέμπει άμεσα, όχι αιώνιο loading).
final annualSubCategoryOptionsProvider = StreamProvider.family<List<SubCategory>,
    ({int? categoryId, String query})>(
  (ref, params) {
    final normalized = GreekTextNormalizer.normalize(params.query.trim());
    if (normalized.isEmpty) return Stream.value(const []);
    final repository = ref.watch(subCategoryRepositoryProvider);
    final source = params.categoryId == null
        ? repository.watchAll()
        : repository.watchByCategoryId(params.categoryId!);
    return source.map(
      (list) => list
          .where(
            (s) => GreekTextNormalizer.normalize(s.name).contains(normalized),
          )
          .toList(),
    );
  },
);

/// LIVE αναζήτηση τμημάτων για το φίλτρο της κάρτας.
///
/// `subCategoryId == null` → αναζήτηση σε ΟΛΑ τα τμήματα· αλλιώς μόνο στα
/// τμήματα της υποκατηγορίας. Ίδιο idiom με το
/// [annualSubCategoryOptionsProvider].
final annualItemGroupOptionsProvider = StreamProvider.family<List<ItemGroup>,
    ({int? subCategoryId, String query})>(
  (ref, params) {
    final normalized = GreekTextNormalizer.normalize(params.query.trim());
    if (normalized.isEmpty) return Stream.value(const []);
    final repository = ref.watch(itemGroupRepositoryProvider);
    final source = params.subCategoryId == null
        ? repository.watchAll()
        : repository.watchBySubCategoryId(params.subCategoryId!);
    return source.map(
      (list) => list
          .where(
            (g) => GreekTextNormalizer.normalize(g.name).contains(normalized),
          )
          .toList(),
    );
  },
);
