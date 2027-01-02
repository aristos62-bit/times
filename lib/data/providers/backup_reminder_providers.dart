/// SPoT υπενθύμισης αντιγράφου ασφαλείας (#4β · 02-01-2027).
///
/// Καθαρή λογική + derived providers πάνω από:
///   * `lastBackupExportProvider` (πότε έγινε η τελευταία εξαγωγή),
///   * `todayProvider` (τρέχουσα ημέρα — αλλαγή στα μεσάνυχτα),
///   * `receiptsStreamProvider` (ύπαρξη αποδείξεων).
///
/// Κανόνας (#4 · απόφαση χρήστη 02-01-2027): υπενθύμιση ΜΟΝΟ όταν υπάρχουν
/// αποδείξεις και είτε δεν έγινε ποτέ εξαγωγή είτε πέρασαν
/// `AppConstants.backupReminderDays` (14) ημερολογιακές ημέρες.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import 'settings_providers.dart';
import 'stream_providers.dart';

/// Κατάσταση υπενθύμισης αντιγράφου.
enum BackupReminderStatus {
  /// Καμία υπενθύμιση (χωρίς αποδείξεις ή πρόσφατη εξαγωγή).
  none,

  /// Υπάρχουν αποδείξεις αλλά δεν έγινε ποτέ εξαγωγή.
  neverExported,

  /// Υπάρχουν αποδείξεις και η τελευταία εξαγωγή είναι ≥14 ημέρες πίσω.
  overdue,
}

/// Πόσες ημερολογιακές ημέρες πέρασαν από [lastExport] έως [today]
/// (UTC ημερομηνίες — DST-ασφαλές, ίδιο σκεπτικό `dates.dart`).
int backupDaysSince(DateTime lastExport, DateTime today) {
  final from = DateTime.utc(lastExport.year, lastExport.month, lastExport.day);
  final to = DateTime.utc(today.year, today.month, today.day);
  return to.difference(from).inDays;
}

/// Καθαρός κανόνας υπενθύμισης (χωρίς state/IO — testable άμεσα).
BackupReminderStatus resolveBackupReminder({
  required DateTime? lastExport,
  required DateTime today,
  required bool hasReceipts,
}) {
  if (!hasReceipts) return BackupReminderStatus.none;
  if (lastExport == null) return BackupReminderStatus.neverExported;
  final days = backupDaysSince(lastExport, today);
  if (days < AppConstants.backupReminderDays) {
    return BackupReminderStatus.none;
  }
  return BackupReminderStatus.overdue;
}

/// Υπάρχουν αποδείξεις; Loading/error → false (καμία υπενθύμιση μέχρι
/// να επιβεβαιωθεί η ύπαρξη — best-effort, χωρίς throw).
final hasReceiptsProvider = Provider<bool>((ref) {
  final receipts = ref.watch(receiptsStreamProvider).value;
  return receipts?.isNotEmpty ?? false;
});

/// Κατάσταση υπενθύμισης — μία πηγή αλήθειας για Αρχική + Ρυθμίσεις.
final backupReminderStatusProvider = Provider<BackupReminderStatus>((ref) {
  return resolveBackupReminder(
    lastExport: ref.watch(lastBackupExportProvider),
    today: ref.watch(todayProvider),
    hasReceipts: ref.watch(hasReceiptsProvider),
  );
});
