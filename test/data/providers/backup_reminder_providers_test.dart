/// Unit tests — κανόνας υπενθύμισης αντιγράφου (#4β · 02-01-2027).
///
/// Καθαρή λογική (`backupDaysSince`, `resolveBackupReminder`) + wiring
/// providers (`hasReceiptsProvider`, `backupReminderStatusProvider`) με
/// prefs/today/hasReceipts overrides (χωρίς DB).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:times/core/constants/app_constants.dart';
import 'package:times/data/local/app_database.dart';
import 'package:times/data/providers/backup_reminder_providers.dart';
import 'package:times/data/providers/settings_providers.dart';
import 'package:times/data/providers/stream_providers.dart';

void main() {
  group('backupDaysSince', () {
    test('ίδια ημέρα → 0 ανεξάρτητα ώρας', () {
      expect(
        backupDaysSince(DateTime(2027, 1, 2, 23, 59), DateTime(2027, 1, 2)),
        0,
      );
    });

    test('14 ημέρες με διαφορετική ώρα', () {
      expect(
        backupDaysSince(DateTime(2027, 1, 2, 23, 30), DateTime(2027, 1, 16)),
        14,
      );
    });

    test('DST-safe στο άνοιγμα του Μαρτίου (2026-03-29)', () {
      // 28/03 23:00 → 30/03 01:00 = 2 ημερολογιακές ημέρες (25ωρη μέρα).
      expect(
        backupDaysSince(DateTime(2026, 3, 28, 23), DateTime(2026, 3, 30, 1)),
        2,
      );
    });
  });

  group('resolveBackupReminder', () {
    final today = DateTime(2027, 1, 20);

    test('χωρίς αποδείξεις → none (ακόμη κι αν ποτέ εξαγωγή)', () {
      expect(
        resolveBackupReminder(
          lastExport: null,
          today: today,
          hasReceipts: false,
        ),
        BackupReminderStatus.none,
      );
    });

    test('με αποδείξεις, ποτέ εξαγωγή → neverExported', () {
      expect(
        resolveBackupReminder(
          lastExport: null,
          today: today,
          hasReceipts: true,
        ),
        BackupReminderStatus.neverExported,
      );
    });

    test('13 ημέρες → none (κάτω από το όριο)', () {
      expect(
        resolveBackupReminder(
          lastExport: DateTime(2027, 1, 7),
          today: today,
          hasReceipts: true,
        ),
        BackupReminderStatus.none,
      );
    });

    test('14 ημέρες → overdue (όριο συμπεριλαμβάνεται)', () {
      expect(
        resolveBackupReminder(
          lastExport: DateTime(2027, 1, 6),
          today: today,
          hasReceipts: true,
        ),
        BackupReminderStatus.overdue,
      );
    });

    test('20 ημέρες → overdue', () {
      expect(
        resolveBackupReminder(
          lastExport: DateTime(2026, 12, 31),
          today: today,
          hasReceipts: true,
        ),
        BackupReminderStatus.overdue,
      );
    });

    test('μελλοντική ημερομηνία → none', () {
      expect(
        resolveBackupReminder(
          lastExport: DateTime(2027, 2, 1),
          today: today,
          hasReceipts: true,
        ),
        BackupReminderStatus.none,
      );
    });
  });

  group('providers', () {
    Future<ProviderContainer> makeContainer({
      required bool hasReceipts,
      DateTime? lastExport,
      DateTime? today,
    }) async {
      final day = today ?? DateTime(2027, 1, 20);
      SharedPreferences.setMockInitialValues({
        if (lastExport != null)
          AppConstants.lastBackupExportKey: lastExport.toIso8601String(),
      });
      final prefs = await SharedPreferences.getInstance();
      return ProviderContainer.test(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          hasReceiptsProvider.overrideWithValue(hasReceipts),
          todayProvider.overrideWithBuild((ref, self) => day),
        ],
      );
    }

    test('καμία υπενθύμιση χωρίς αποδείξεις', () async {
      final c = await makeContainer(hasReceipts: false);
      expect(
        c.read(backupReminderStatusProvider),
        BackupReminderStatus.none,
      );
    });

    test('αποδείξεις + ποτέ εξαγωγή → neverExported', () async {
      final c = await makeContainer(hasReceipts: true);
      expect(
        c.read(backupReminderStatusProvider),
        BackupReminderStatus.neverExported,
      );
    });

    test('αποδείξεις + 15 ημέρες → overdue', () async {
      final c = await makeContainer(
        hasReceipts: true,
        lastExport: DateTime(2027, 1, 5, 14, 30),
      );
      expect(
        c.read(backupReminderStatusProvider),
        BackupReminderStatus.overdue,
      );
    });

    test('markExported σβήνει άμεσα την υπενθύμιση', () async {
      final c = await makeContainer(hasReceipts: true);
      expect(
        c.read(backupReminderStatusProvider),
        BackupReminderStatus.neverExported,
      );

      await c
          .read(lastBackupExportProvider.notifier)
          .markExported(DateTime(2027, 1, 20, 9));

      expect(c.read(backupReminderStatusProvider), BackupReminderStatus.none);
    });

    test('hasReceiptsProvider: κενή λίστα → false, μία απόδειξη → true',
        () async {
      final cases = <List<Receipt>>[
        const [],
        [Receipt(id: 1, date: DateTime(2027, 1, 1), supplierId: 1)],
      ];
      for (final receipts in cases) {
        final c = ProviderContainer.test(
          overrides: [
            receiptsStreamProvider.overrideWith(
              (ref) => Stream.value(receipts),
            ),
          ],
        );
        c.listen(receiptsStreamProvider, (_, _) {});
        await c.read(receiptsStreamProvider.future);
        expect(c.read(hasReceiptsProvider), receipts.isNotEmpty);
      }
    });
  });
}
