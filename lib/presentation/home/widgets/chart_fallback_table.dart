/// SPoT shared widget: fallback πίνακας γραφήματος (§2.1 · Φάση 5 Βήμα 4).
///
/// Στενό container (`< AppConstants.pieFallbackMaxWidth`, §1.4): αντί για
/// μικροσκοπική πίτα δείχνει τις φέτες ως γραμμές (dot + label + €/ποσοστό).
/// Dumb widget (§2.0): έτοιμα `ChartSlice`, καμία provider-ανάγνωση.
library;

import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/chart_totals.dart';
import '../../shared/currency_text_field.dart';
import '../../shared/percent_formatter.dart';

/// Πίνακας φετών για στενά containers (§1.4 + §2.1:184).
class ChartFallbackTable extends StatelessWidget {
  const ChartFallbackTable({super.key, required this.slices});

  /// Οι φέτες (ήδη top-N + «Λοιπά» από τον provider, Βήμα 3).
  final List<ChartSlice> slices;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (slices.isEmpty) return const SizedBox.shrink();
    final total = slices.fold<int>(0, (acc, s) => acc + s.totalCents);
    final brightness = theme.colorScheme.brightness;
    // Ίδιος κανόνας χρώματος με το legend / painter (`AppColors`, dark-safe).
    final colors = [
      for (var i = 0; i < slices.length; i++)
        AppColors.pieSliceColor(
          brightness,
          i,
          isOthers: i == slices.length - 1 &&
              slices[i].label == AppStrings.othersSliceLabel,
        ),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < slices.length; i++) ...[
          if (i > 0) const Divider(height: AppConstants.listDividerHeight),
          Row(
            children: [
              Container(
                width: AppConstants.spacingM,
                height: AppConstants.spacingM,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors[i],
                ),
              ),
              const SizedBox(width: AppConstants.spacingS),
              Expanded(
                child: Text(
                  slices[i].label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              const SizedBox(width: AppConstants.spacingS),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${CurrencyTextField.formatCents(slices[i].totalCents)} '
                      '${AppStrings.currencySymbol}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: theme.textTheme.titleSmall,
                    ),
                    Text(
                      PercentFormatter.formatShare(
                        slices[i].totalCents,
                        total,
                      ),
                      maxLines: 1,
                      textAlign: TextAlign.end,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
        const Divider(height: AppConstants.spacingL),
        Row(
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
                '${CurrencyTextField.formatCents(total)} '
                '${AppStrings.currencySymbol}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: theme.textTheme.titleSmall,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
