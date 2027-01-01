/// Κάρτα «Ετήσια πορεία αγορών ανά μήνα» (§2.1 · 31-10-2026 — 7ο γράφημα).
///
/// Τίτλος + ΣΤΑΘΕΡΟΣ υπότιτλος περιόδου (τρέχον έτος 01/01–31/12 — κανένας
/// period selector: η κάρτα δεν έχει έννοια περιόδου) + μπάρα φίλτρων
/// (`AnnualPurchasesFilterBar`) + `AsyncValue` states με hasError-priority
/// (εύρημα Ε2 — Riverpod 3 retry, όπως `HomeChartCard`/`ItemTrendCard`).
///
/// Απόφαση Β: έτος χωρίς αγορές (ή φίλτρα χωρίς αποτέλεσμα) → μήνυμα κενού,
/// ΟΧΙ επίπεδη γραμμή στο 0. Σύνολο έτους κάτω από το γράφημα (exact int,
/// helper `annualTotalCents`).
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_strings.dart';
import '../../../data/models/chart_totals.dart';
import '../../../data/providers/annual_purchases_providers.dart';
import '../../../domain/services/chart_helpers.dart';
import '../../shared/currency_text_field.dart';
import '../controllers/annual_purchases_filter_controller.dart';
import 'annual_purchases_chart.dart';
import 'annual_purchases_filter_bar.dart';
import 'chart_state_views.dart';

/// Κάρτα ετήσιας πορείας αγορών ενός έτους (§2.1).
class AnnualPurchasesCard extends ConsumerWidget {
  const AnnualPurchasesCard({super.key, required this.range});

  /// Όρια `[from, to)` του τρέχοντος έτους — ο γονέας τα επιλύει από το
  /// config (`PeriodType.year`, σταθερό για αυτή την κάρτα).
  final ({DateTime from, DateTime to}) range;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(annualPurchasesFilterProvider);
    final query = (
      from: range.from,
      to: range.to,
      supplierId: filter.supplierId,
      categoryId: filter.categoryId,
      subCategoryId: filter.subCategoryId,
      itemGroupId: filter.itemGroupId,
    );
    final seriesProvider = annualPurchasesSeriesProvider(query);
    final async = ref.watch(seriesProvider);
    // Προτεραιότητα σφάλματος (εύρημα Ε2): σε μόνιμη βλάβη το upstream μένει
    // AsyncLoading με συνημμένο σφάλμα → χωρίς αυτό θα έμενε skeleton για πάντα.
    final showError = async.hasError && !async.hasValue;
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacingL),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              AppStrings.chartAnnualPurchasesTitle,
              style: theme.textTheme.titleMedium,
            ),
            Text(
              AppStrings.annualPurchasesPeriodSubtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppConstants.spacingS),
            const AnnualPurchasesFilterBar(),
            const SizedBox(height: AppConstants.spacingS),
            if (showError)
              ChartErrorView(
                onRetry: () => ref.invalidate(seriesProvider),
              )
            else
              async.when(
                data: (series) => !hasAnyPurchase(series)
                    ? Text(
                        AppStrings.annualPurchasesEmpty,
                        style: theme.textTheme.bodyMedium,
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AnnualPurchasesChart(
                            series: series,
                            semanticsLabel:
                                AppStrings.chartAnnualPurchasesTitle,
                          ),
                          const SizedBox(height: AppConstants.spacingS),
                          _AnnualTotalRow(series: series),
                        ],
                      ),
                loading: () => const ChartSkeletonView(),
                error: (_, _) => ChartErrorView(
                  onRetry: () => ref.invalidate(seriesProvider),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Γραμμή «Σύνολο» έτους (exact int — κανένα double ενδιάμεσο, §3).
class _AnnualTotalRow extends StatelessWidget {
  const _AnnualTotalRow({required this.series});

  final List<MonthlyPurchaseTotal> series;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            AppStrings.chartTotalLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall,
          ),
        ),
        const SizedBox(width: AppConstants.spacingS),
        Flexible(
          child: Text(
            '${CurrencyTextField.formatCents(annualTotalCents(series))} '
            '${AppStrings.currencySymbol}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: theme.textTheme.titleSmall,
          ),
        ),
      ],
    );
  }
}
