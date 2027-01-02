/// Section «Αντίγραφα ασφαλείας» (§2.3 DESIGN / Φάση 4 Βήμα 5).
///
/// Data-less `ConsumerWidget` (pattern Theme section + `SaveReceiptButton`):
/// ΚΑΝΕΝΑ stream/`AsyncValue.when` — μόνο το `isWorking` flag του
/// `BackupRestoreController` (disabled + spinner όσο τρέχει export/restore,
/// §2.4 guard) + κατάσταση τελευταίας εξαγωγής/υπενθύμιση (#4β · 02-01-2027,
/// από `lastBackupExportProvider`/`backupReminderStatusProvider` — sync
/// reads, χωρίς UI state εδώ). Export → `runControllerOp` (`backupCreated`)·
/// restore → pick → validate (ΠΡΙΝ το confirm, κλειδωμένη σειρά Δ) →
/// `ConfirmDialog` (destructive) → `runControllerOp` (`restoreSuccess`).
/// Feedback ΜΟΝΟ από εδώ μέσω `AppFeedback` — ποτέ μέσα σε dialogs (§2.4).
/// Responsive §1.4: `Wrap` (320px, κανένα fixed ύψος)· dark/light από theme·
/// semantics από τα text labels (§1.6).
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_messages.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/errors/app_exceptions.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/utils/app_feedback.dart';
import '../../../data/providers/backup_reminder_providers.dart';
import '../../../data/providers/settings_providers.dart';
import '../../../data/providers/stream_providers.dart';
import '../../shared/confirm_dialog.dart';
import '../../shared/controller_op_runner.dart';
import '../controllers/backup_restore_controller.dart';

/// Section εξαγωγής/επαναφοράς αντιγράφου (§2.3 · Βήμα 5).
class BackupRestoreSection extends ConsumerWidget {
  const BackupRestoreSection({super.key});

  /// Εξαγωγή: controller → feedback (ακύρωση = no-op, χωρίς snackbar).
  Future<void> _export(BuildContext context, WidgetRef ref) async {
    await runControllerOp(
      context,
      () => ref.read(backupRestoreControllerProvider.notifier).exportBackup(),
      AppMessages.backupCreated,
    );
  }

  /// Εξαγωγή καταλόγου: controller → feedback (ακύρωση = no-op).
  /// 3ο κουμπί του Wrap (§2.3 · 30-09-2026) — ίδιο guard/feedback pattern.
  Future<void> _exportCatalog(BuildContext context, WidgetRef ref) async {
    await runControllerOp(
      context,
      () => ref.read(backupRestoreControllerProvider.notifier).exportCatalog(),
      AppMessages.catalogExported,
    );
  }

  /// Επαναφορά: pick → validate → confirm → controller → feedback.
  /// Ακύρωση pick/dialog → no-op. Άκυρο αρχείο → error, καμία αλλαγή.
  Future<void> _restore(BuildContext context, WidgetRef ref) async {
    final controller = ref.read(backupRestoreControllerProvider.notifier);
    AppLogger.info(LogTag.ui, 'Άνοιγμα επιλογής αντιγράφου');
    final path = await ref.read(backupFilePickerProvider).pickSingleFile();
    if (path == null || !context.mounted) return;
    try {
      final check = await controller.validateCandidate(path);
      if (!context.mounted) return;
      if (!check.ok) {
        if (check.error != null) AppFeedback.showError(context, check.error!);
        return;
      }
    } on AppException catch (e) {
      if (!context.mounted) return;
      AppFeedback.showError(context, e.userMessage);
      return;
    }
    if (!context.mounted) return;
    final confirmed = await showConfirmDialog(
      context,
      message: AppMessages.restoreConfirmWithBackup,
      isDestructive: true,
    );
    if (confirmed != true || !context.mounted) return;
    AppLogger.info(LogTag.backup, 'Restore: confirm Ναι — κλήση controller');
    await runControllerOp(
      context,
      () => controller.restoreBackup(path),
      AppMessages.restoreSuccess,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Busy-flag: απενεργοποιεί και τα τρία κουμπιά όσο τρέχει op (§2.4 guard).
    final working = ref.watch(
      backupRestoreControllerProvider.select((s) => s.isWorking),
    );
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // Κατάσταση τελευταίας εξαγωγής + υπενθύμιση (#4β · 02-01-2027).
    final lastExport = ref.watch(lastBackupExportProvider);
    final reminder = ref.watch(backupReminderStatusProvider);
    final lastExportText = lastExport == null
        ? AppStrings.backupNeverExported
        : MaterialLocalizations.of(context).formatMediumDate(lastExport);
    final reminderMessage = switch (reminder) {
      BackupReminderStatus.neverExported => AppStrings.backupReminderNever,
      BackupReminderStatus.overdue => AppStrings.backupReminderOverdue(
        backupDaysSince(lastExport!, ref.watch(todayProvider)),
      ),
      BackupReminderStatus.none => null,
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${AppStrings.backupLastExportLabel}: $lastExportText',
          style: theme.textTheme.bodyMedium,
        ),
        if (reminderMessage != null) ...[
          const SizedBox(height: AppConstants.spacingM),
          Container(
            padding: const EdgeInsets.all(AppConstants.spacingM),
            decoration: BoxDecoration(
              color: scheme.errorContainer,
              borderRadius: BorderRadius.circular(AppConstants.radiusS),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, color: scheme.onErrorContainer),
                const SizedBox(width: AppConstants.spacingM),
                Expanded(
                  child: Text(
                    reminderMessage,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onErrorContainer,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppConstants.spacingM),
        Wrap(
          spacing: AppConstants.spacingM,
          runSpacing: AppConstants.spacingM,
          children: [
            FilledButton.icon(
              onPressed: working ? null : () => _export(context, ref),
              icon: working
                  ? const SizedBox(
                      width: AppConstants.smallSpinnerSize,
                      height: AppConstants.smallSpinnerSize,
                      child: CircularProgressIndicator(
                        strokeWidth: AppConstants.spinnerStrokeWidth,
                      ),
                    )
                  : const Icon(Icons.upload_outlined),
              label: const Text(AppStrings.backupExportAction),
            ),
            OutlinedButton.icon(
              onPressed: working ? null : () => _restore(context, ref),
              icon: const Icon(Icons.download_outlined),
              label: const Text(AppStrings.backupRestoreAction),
            ),
            OutlinedButton.icon(
              onPressed: working ? null : () => _exportCatalog(context, ref),
              icon: const Icon(Icons.table_chart_outlined),
              label: const Text(AppStrings.backupExportCatalogAction),
            ),
          ],
        ),
      ],
    );
  }
}
