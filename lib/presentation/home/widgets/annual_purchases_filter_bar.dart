/// Μπάρα φίλτρων «Ετήσιας πορείας αγορών ανά μήνα» (§2.1 · 31-10-2026,
/// reset-fix 01-11-2026 — 7ο γράφημα Κεντρικής).
///
/// 4 `SearchableDropdownField` σε σταδιακή αλυσίδα:
///   Προμηθευτής → Κατηγορία → Υποκατηγορία → Τμήμα.
/// Κενό πεδίο = «όλα» στο επίπεδο (απόφαση). Η επιλογή γονέα μηδενίζει τα
/// παιδιά (controller) και το `key` κάθε παιδιού αλλάζει ώστε το dropdown να
/// ξαναχτιστεί άδειο (pattern `_supplierFieldEpoch` — το widget δεν στηρίζει
/// εξωτερικό καθάρισμα κειμένου).
///
/// **Reset epoch** (01-11-2026, bug report): το `SearchableDropdownField` κρατά
/// δικό του `TextEditingController`, άρα το «Καθαρισμός φίλτρων»/
/// «Όλοι οι προμηθευτές» καθάριζε το state αλλά το κείμενο έμενε στα πεδία των
/// οποίων το key δεν άλλαζε από μόνο του (π.χ. επιλογή μόνο Τμήματος:
/// `null-null` → `null-null`, ή Κατηγορία που δεν είχε key). Λύση: όταν το
/// state γίνεται ΑΔΕΙΟ από μη-άδειο, αυξάνεται το [_epoch] που συμμετέχει σε
/// ΟΛΑ τα keys → ξαναχτίζονται και τα 4 πεδία άδεια.
///
/// Ενέργειες καθαρισμού (απόφαση Ε):
///   * Επιλεγμένος προμηθευτής → «Όλοι οι προμηθευτές» (πλήρες reset).
///   * Χωρίς προμηθευτή αλλά με φίλτρο καταλόγου → «Καθαρισμός φίλτρων».
/// Χρώματα μόνο από `ColorScheme` (§1.5), dumb ως προς τα δεδομένα: η
/// αναζήτηση γίνεται στους SPoT providers, εδώ μόνο σύνθεση.
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_strings.dart';
import '../../../data/local/app_database.dart';
import '../../../data/providers/annual_purchases_providers.dart';
import '../../../data/providers/stream_providers.dart';
import '../../shared/searchable_dropdown_field.dart';
import '../controllers/annual_purchases_filter_controller.dart';

/// Οι 4 επιλογές φίλτρων + ενέργεια καθαρισμού.
class AnnualPurchasesFilterBar extends ConsumerStatefulWidget {
  const AnnualPurchasesFilterBar({super.key});

  @override
  ConsumerState<AnnualPurchasesFilterBar> createState() =>
      _AnnualPurchasesFilterBarState();
}

class _AnnualPurchasesFilterBarState
    extends ConsumerState<AnnualPurchasesFilterBar> {
  /// Μετρητής «reset» (βλ. doc αρχείου): αλλάζει ΜΟΝΟ σε μετάβαση
  /// μη-άδειο → άδειο, δηλ. σε πλήρη καθαρισμό — ΠΟΤΕ σε επιμέρους επιλογή
  /// (αλλιώς θα έχανε το κείμενο της ίδιας της επιλογής).
  int _epoch = 0;

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(annualPurchasesFilterProvider);
    final notifier = ref.read(annualPurchasesFilterProvider.notifier);
    // Πλήρες reset (κουμπί «Καθαρισμός φίλτρων» / «Όλοι οι προμηθευτές») →
    // νέα keys → τα 4 πεδία ξαναχτίζονται άδεια.
    ref.listen(annualPurchasesFilterProvider, (previous, next) {
      if (previous != null && !previous.isEmpty && next.isEmpty) {
        setState(() => _epoch++);
      }
    });
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SearchableDropdownField<Supplier>(
          key: ValueKey('annual-supplier-$_epoch'),
          labelText: AppStrings.fieldSupplier,
          hintText: AppStrings.annualPurchasesSupplierHint,
          searchProvider: supplierSearchProvider.call,
          labelOf: (supplier) => supplier.name,
          onSelected: (supplier) => notifier.selectSupplier(supplier.id),
          onCleared: () => notifier.selectSupplier(null),
          prefixIcon: const Icon(Icons.store_outlined),
          resultLeadingIcon: const Icon(Icons.business_outlined),
        ),
        const SizedBox(height: AppConstants.spacingS),
        SearchableDropdownField<Category>(
          key: ValueKey('annual-category-$_epoch'),
          labelText: AppStrings.fieldCategory,
          hintText: AppStrings.annualPurchasesCategoryHint,
          searchProvider: categorySearchProvider.call,
          labelOf: (category) => category.name,
          onSelected: (category) => notifier.selectCategory(category.id),
          onCleared: () => notifier.selectCategory(null),
          prefixIcon: const Icon(Icons.category_outlined),
          resultLeadingIcon: const Icon(Icons.category_outlined),
        ),
        const SizedBox(height: AppConstants.spacingS),
        // Key = (epoch, τρέχουσα κατηγορία): αλλαγή γονέα ή reset → νέο πεδίο.
        SearchableDropdownField<SubCategory>(
          key: ValueKey('annual-sub-$_epoch-${filter.categoryId}'),
          labelText: AppStrings.fieldSubCategory,
          hintText: AppStrings.annualPurchasesSubCategoryHint,
          searchProvider: (query) => annualSubCategoryOptionsProvider(
            (categoryId: filter.categoryId, query: query),
          ),
          labelOf: (subCategory) => subCategory.name,
          onSelected: (subCategory) =>
              notifier.selectSubCategory(subCategory.id),
          onCleared: () => notifier.selectSubCategory(null),
          prefixIcon: const Icon(Icons.account_tree_outlined),
          resultLeadingIcon: const Icon(Icons.account_tree_outlined),
        ),
        const SizedBox(height: AppConstants.spacingS),
        // Key = (epoch, κατηγορία, υποκατηγορία): γονέας ή reset → άδειο.
        SearchableDropdownField<ItemGroup>(
          key: ValueKey(
            'annual-group-$_epoch-${filter.categoryId}-${filter.subCategoryId}',
          ),
          labelText: AppStrings.fieldItemGroup,
          hintText: AppStrings.annualPurchasesItemGroupHint,
          searchProvider: (query) => annualItemGroupOptionsProvider(
            (subCategoryId: filter.subCategoryId, query: query),
          ),
          labelOf: (itemGroup) => itemGroup.name,
          onSelected: (itemGroup) => notifier.selectItemGroup(itemGroup.id),
          onCleared: () => notifier.selectItemGroup(null),
          prefixIcon: const Icon(Icons.inventory_2_outlined),
          resultLeadingIcon: const Icon(Icons.inventory_2_outlined),
        ),
        if (filter.supplierId != null) ...[
          const SizedBox(height: AppConstants.spacingS),
          _ResetAction(
            label: AppStrings.annualPurchasesAllSuppliers,
            onPressed: notifier.clearAll,
          ),
        ] else if (filter.hasCatalogFilter) ...[
          const SizedBox(height: AppConstants.spacingS),
          _ResetAction(
            label: AppStrings.annualPurchasesClearFilters,
            onPressed: notifier.clearAll,
          ),
        ],
      ],
    );
  }
}

/// Μικρό κουμπί καθαρισμού (αριστερά, διακριτικό — όχι primary action).
class _ResetAction extends StatelessWidget {
  const _ResetAction({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.filter_alt_off_outlined),
        label: Text(label),
      ),
    );
  }
}
