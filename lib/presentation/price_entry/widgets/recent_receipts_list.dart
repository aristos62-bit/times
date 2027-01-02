/// Λίστα των τελευταίων αποδείξεων (§2.2 DESIGN · Φάση 3 Βήμα 7 + Φάση Α).
///
/// Προβολή των `AppConstants.recentReceiptsLimit` τελευταίων αποδείξεων
/// (ReceiptSummary projection, §3): κάθε γραμμή εμφανίζει αριθμό απόδειξης,
/// ημερομηνία (formatShortDate — «Ιαν 1, 2026», με έτος: το formatMediumDate
/// σε αυτή την έκδοση Flutter βγάζει «Πέμ, Ιαν 1» χωρίς έτος, απόφαση
/// χρήστη), προμηθευτή, πλήθος γραμμών και σύνολο ευρώ.
/// Φάση Α (24-09-2026): κάθε γραμμή έχει μολύβι (φόρτωση στη φόρμα,
/// `editingId`) + κόκκινο κάδο (διαγραφή με confirm, CASCADE §3).
/// Σύμφωνα με την Α1: πάντα ορατή στην
/// PriceEntry (η βάση είναι ανοιχτή στο launch, IndexedStack §2.0).
///
/// Πηγή: `recentReceiptsStreamProvider` (NON-autoDispose, §2.0.1). Η λίστα
/// ανανεώνεται ΜΟΝΗ της μετά από save/update/delete (§2.2:212) — ο customSelectStream
/// re-emit την αλλαγή, χωρίς ref.invalidate/χειροκίνητο refresh.
/// Καταστάσεις (Γ1 — απλό `when`, το AsyncValueView έρχεται ξεχωριστό):
/// loading → spinner · error → AppErrors.loadDataFailed + «Επανάληψη»
/// (ref.invalidate) · κενή → AppStrings.recentReceiptsEmpty · δεδομένα → Card.
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_enums.dart';
import '../../../core/constants/app_errors.dart';
import '../../../core/constants/app_messages.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/errors/app_exceptions.dart';
import '../../../core/utils/app_feedback.dart';
import '../../../data/models/receipt_summary.dart';
import '../../../data/providers/stream_providers.dart';
import '../../shared/confirm_dialog.dart';
import '../../shared/controller_op_runner.dart';
import '../../shared/receipt_summary_tile.dart';
import '../controllers/item_search_controller.dart';
import '../controllers/receipt_form_controller.dart';

/// Λίστα πρόσφατων αποδείξεων (§2.2 · Βήμα 7 + Φάση Α actions + φίλτρο Η/Ε/Μ).
class RecentReceiptsList extends ConsumerWidget {
  const RecentReceiptsList({super.key});

  /// Φίλτρο περιόδου (Η/Ε/Μ, §2.2): `SegmentedButton` single-choice πάνω από
  /// τη λίστα (M3, semantics/tooltip δωρεάν §1.6· labels SPoT `periodDay/Week/
  /// Month`, 0 νέα strings). Default ημέρα (`recentPeriodFilterProvider`).
  Widget _filterSegments(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(recentPeriodFilterProvider);
    return SegmentedButton<PeriodType>(
      segments: const [
        ButtonSegment(
          value: PeriodType.day,
          label: Text(AppStrings.periodDay),
          tooltip: AppStrings.periodDay,
        ),
        ButtonSegment(
          value: PeriodType.week,
          label: Text(AppStrings.periodWeek),
          tooltip: AppStrings.periodWeek,
        ),
        ButtonSegment(
          value: PeriodType.month,
          label: Text(AppStrings.periodMonth),
          tooltip: AppStrings.periodMonth,
        ),
      ],
      selected: {selected},
      onSelectionChanged: (selection) => ref
          .read(recentPeriodFilterProvider.notifier)
          .select(selection.first),
    );
  }

  /// Διαγραφή απόδειξης: confirm (destructive) → controller → feedback.
  /// Pattern `_deleteSupplier` (§2.3): feedback ΜΟΝΟ εδώ, ποτέ στο dialog.
  Future<void> _deleteReceipt(
    BuildContext context,
    WidgetRef ref,
    ReceiptSummary summary,
  ) async {
    final confirmed = await showConfirmDialog(
      context,
      message: AppMessages.deleteReceiptConfirm(
        summary.id,
        summary.supplierName,
      ),
      isDestructive: true,
    );
    if (confirmed != true || !context.mounted) return;
    await runControllerOp(
      context,
      () => ref
          .read(receiptFormControllerProvider.notifier)
          .deleteReceipt(summary.id),
      AppMessages.receiptDeleted,
    );
  }

  /// Φόρτωση απόδειξης στη φόρμα για επεξεργασία (Φάση Α).
  /// Με γεμάτα drafts (άλλης απόδειξης) → confirm απόρριψης πρώτα
  /// (πνεύμα exit-confirm §2.2:244 — όχι σιωπηλή απώλεια).
  /// Ίδια απόδειξη ήδη υπό επεξεργασία (#8): καμία επαναφόρτωση (θα έσβηνε
  /// τις αλλαγές) — SnackBar `receiptAlreadyEditing`, οι αλλαγές μένουν και
  /// για απόρριψη υπάρχει το «Ακύρωση» στο banner.
  /// Επιτυχία → καθάρισμα επιλογής είδους (banner `editingId` εμφανίζεται
  /// στη σελίδα)· σφάλμα → snackbar (record error ή DataLoadException).
  Future<void> _editReceipt(
    BuildContext context,
    WidgetRef ref,
    ReceiptSummary summary,
  ) async {
    final form = ref.read(receiptFormControllerProvider);
    if (form.isSaving) return;
    // Ήδη υπό επεξεργασία: η επαναφόρτωση θα έσβηνε τις αλλαγές.
    if (form.editingId == summary.id) {
      AppFeedback.showSuccess(context, AppMessages.receiptAlreadyEditing);
      return;
    }
    if (form.draftLines.isNotEmpty) {
      final discard = await showConfirmDialog(
        context,
        message: AppMessages.editDiscardDraftsConfirm,
      );
      if (discard != true || !context.mounted) return;
    }
    try {
      final result = await ref
          .read(receiptFormControllerProvider.notifier)
          .loadReceiptForEdit(summary.id);
      if (!context.mounted) return;
      if (!result.ok) {
        if (result.error != null) AppFeedback.showError(context, result.error!);
        return;
      }
      ref.read(itemSearchControllerProvider.notifier).clearSelection();
    } on DataLoadException catch (e) {
      if (!context.mounted) return;
      AppFeedback.showError(context, e.userMessage);
    }
  }

  /// Μία απόδειξη — SPoT tile (§2.4 shared · Φάση Β) με τα actions Φάσης Α.
  Widget _buildRow(
    BuildContext context,
    WidgetRef ref,
    ReceiptSummary summary,
    bool busy,
  ) {
    return ReceiptSummaryTile(
      summary: summary,
      busy: busy,
      onEdit: () => _editReceipt(context, ref, summary),
      onDelete: () => _deleteReceipt(context, ref, summary),
    );
  }

  /// Card με τις γραμμές (divider μεταξύ τους) — ίδιο idiom με το DraftLinesList.
  Widget _buildList(
    BuildContext context,
    WidgetRef ref,
    List<ReceiptSummary> summaries,
    bool busy,
  ) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppConstants.spacingL,
          vertical: AppConstants.spacingS,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < summaries.length; i++) ...[
              if (i > 0)
                const Divider(height: AppConstants.listDividerHeight),
              _buildRow(context, ref, summaries[i], busy),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final async = ref.watch(recentReceiptsStreamProvider);
    // Busy-flag (pattern editors §2.3): απενεργοποιεί μολύβι/κάδο όσο
    // τρέχει save/update/delete (§2.4 guard).
    final busy = ref.watch(
      receiptFormControllerProvider.select((s) => s.isSaving),
    );
    final period = ref.watch(recentPeriodFilterProvider);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          AppStrings.recentReceiptsTitle,
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: AppConstants.spacingS),
        _filterSegments(context, ref),
        const SizedBox(height: AppConstants.spacingS),
        // Καταστάσεις (Γ1): loading spinner · error + retry · empty · data.
        // Κενό ανά φίλτρο: ημέρα → `noReceiptsForDay` (όπως Φάση Β) ·
        // εβδομάδα/μήνας → `noPricesForPeriod` (ακριβές περιόδου, §2.1).
        async.when(
          data: (summaries) => summaries.isEmpty
              ? Text(
                  period == PeriodType.day
                      ? AppStrings.noReceiptsForDay
                      : AppStrings.noPricesForPeriod,
                  style: theme.textTheme.bodyMedium,
                )
              : _buildList(context, ref, summaries, busy),
          loading: () => const Padding(
            padding: EdgeInsets.all(AppConstants.spacingL),
            child: Center(
              // smallSpinnerSize: κοινό μέγεθος μικρών spinners (§1.1).
              child: SizedBox(
                width: AppConstants.smallSpinnerSize,
                height: AppConstants.smallSpinnerSize,
                child: CircularProgressIndicator(
                  strokeWidth: AppConstants.spinnerStrokeWidth,
                ),
              ),
            ),
          ),
          error: (_, _) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppErrors.loadDataFailed,
                style: theme.textTheme.bodyMedium,
              ),
              // «Επανάληψη» → invalidate: ο provider ξανατρέχει τον customSelect.
              TextButton(
                onPressed: () => ref.invalidate(recentReceiptsStreamProvider),
                child: const Text(AppStrings.retryButton),
              ),
            ],
          ),
        ),
      ],
    );
  }
}