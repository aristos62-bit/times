/// Κάρτα υπενθύμισης αντιγράφου στην Αρχική (#4β · 02-01-2027).
///
/// Εμφανίζεται ΜΟΝΟ όταν το `backupReminderStatusProvider` δείχνει
/// `neverExported`/`overdue` — δηλαδή υπάρχουν αποδείξεις και είτε δεν έγινε
/// ποτέ εξαγωγή είτε πέρασαν ≥14 ημέρες. Όταν `none` → `SizedBox.shrink()`
/// (καμία αλλαγή στη ροή της Αρχικής). Καμία ενέργεια/πλοήγηση εδώ — μόνο
/// ενημέρωση (ο χρήστης πάει Ρυθμίσεις → Αντίγραφα ασφαλείας).
/// Responsive §1.4: πλήρες πλάτος, κείμενο με wrap (κανένα fixed ύψος)·
/// dark/light από `colorScheme`· semantics από τα text labels (§1.6).
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_strings.dart';
import '../../../data/providers/backup_reminder_providers.dart';
import '../../../data/providers/settings_providers.dart';
import '../../../data/providers/stream_providers.dart';

/// Κάρτα υπενθύμισης αντιγράφου ασφαλείας (Αρχική).
class BackupReminderCard extends ConsumerWidget {
  const BackupReminderCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(backupReminderStatusProvider);
    if (status == BackupReminderStatus.none) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final lastExport = ref.watch(lastBackupExportProvider);
    final today = ref.watch(todayProvider);
    final message = switch (status) {
      BackupReminderStatus.neverExported =>
        '${AppStrings.backupReminderNever} ${AppStrings.backupReminderHomeHint}',
      BackupReminderStatus.overdue =>
        '${AppStrings.backupReminderOverdue(backupDaysSince(lastExport!, today))} '
            '${AppStrings.backupReminderHomeHint}',
      BackupReminderStatus.none => '',
    };
    return Card(
      margin: EdgeInsets.zero,
      color: scheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacingL),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.backup_outlined, color: scheme.onErrorContainer),
            const SizedBox(width: AppConstants.spacingM),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.backupReminderTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: scheme.onErrorContainer,
                    ),
                  ),
                  const SizedBox(height: AppConstants.spacingS),
                  Text(
                    message,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onErrorContainer,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
