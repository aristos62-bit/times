/// Unit tests — αλλαγή ημέρας → ημερομηνία φόρμας απόδειξης (#3 · 02-01-2027).
///
/// `ReceiptFormController` ακούει το SPoT `todayProvider` (χωρίς `watch` —
/// δεν ξαναχτίζει τη φόρμα). Μόνο η «καθαρή» φόρμα ακολουθεί τη νέα ημέρα·
/// αν ο χρήστης έχει επιλέξει ημερομηνία ή η φόρμα έχει δεδομένα/edit mode,
/// η ημερομηνία μένει ως έχει. Οι μέρες προκύπτουν από το ίδιο το container
/// (όχι top-level `DateTime.now()`) για αποφυγή time-of-day flake.
library;

import 'package:material_ui/material_ui.dart' show DateUtils;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:times/core/logging/app_logger.dart';
import 'package:times/data/local/app_database.dart';
import 'package:times/data/providers/stream_providers.dart';
import 'package:times/presentation/price_entry/controllers/receipt_form_controller.dart';
import 'package:times/presentation/price_entry/state/receipt_form_state.dart';

void main() {
  setUp(() {
    AppLogger.resetTestSink();
  });
  tearDown(() {
    AppLogger.resetTestSink();
  });

  /// Container με ενεργό listener (αλλιώς ο provider μένει paused).
  ProviderContainer makeContainer() {
    final container = ProviderContainer.test();
    container.listen(receiptFormControllerProvider, (_, _) {});
    return container;
  }

  DateTime formDate(ProviderContainer c) =>
      c.read(receiptFormControllerProvider).date;

  /// Προχωρά το `todayProvider` μία ημέρα μπροστά και επιστρέφει τη νέα.
  DateTime passMidnight(ProviderContainer c) {
    final next = c.read(todayProvider).add(const Duration(days: 1));
    c.read(todayProvider.notifier).checkNow(next);
    return next;
  }

  test('καθαρή φόρμα → νέα ημερομηνία + log [UI]', () {
    final c = makeContainer();
    expect(formDate(c), c.read(todayProvider));
    final logged = StringBuffer();
    AppLogger.testSink = logged.write;

    final tomorrow = passMidnight(c);

    expect(formDate(c), tomorrow);
    expect(logged.toString(), contains('[UI]'));
    expect(logged.toString(), contains('ενημερώθηκε'));
  });

  test('ημερομηνία από τον χρήστη (και ίδια μέρα) → μένει', () {
    final c = makeContainer();
    final today = c.read(todayProvider);
    c.read(receiptFormControllerProvider.notifier).setDate(today);

    passMidnight(c);

    expect(formDate(c), today);
  });

  test('με προμηθευτή → μένει + log «έμεινε ως έχει»', () {
    final c = makeContainer();
    final today = c.read(todayProvider);
    c.read(receiptFormControllerProvider.notifier).setSupplier(
          Supplier(
            id: 1,
            name: 'Μάρκος',
            normalizedName: 'μαρκοσ',
            createdAt: today,
          ),
        );
    final logged = StringBuffer();
    AppLogger.testSink = logged.write;

    passMidnight(c);

    expect(formDate(c), today);
    expect(logged.toString(), contains('[UI]'));
    expect(logged.toString(), contains('έμεινε ως έχει'));
  });

  test('με γραμμή στο καλάθι → μένει', () {
    final c = makeContainer();
    final today = c.read(todayProvider);
    c.read(receiptFormControllerProvider.notifier).addDraftLine(
          const DraftReceiptLine(
            itemId: 1,
            unitId: 1,
            quantity: 1,
            priceCents: 100,
            itemName: 'Γάλα',
            unitAbbreviation: 'τεμ',
          ),
        );

    passMidnight(c);

    expect(formDate(c), today);
  });

  test('σε edit mode (editingId) → μένει', () {
    final c = makeContainer();
    final today = c.read(todayProvider);
    final notifier = c.read(receiptFormControllerProvider.notifier);
    notifier.state = notifier.state.copyWith(editingId: 7);

    passMidnight(c);

    expect(formDate(c), today);
  });

  test('διαδοχικές αλλαγές ημερών → ενημερώνεται κάθε φορά', () {
    final c = makeContainer();

    final first = passMidnight(c);
    expect(formDate(c), first);
    final second = passMidnight(c);

    expect(formDate(c), second);
    expect(second, DateUtils.addDaysToDate(first, 1));
  });

  test('μετά από resetForm η φόρμα ξαναενημερώνεται', () {
    final c = makeContainer();
    final today = c.read(todayProvider);
    final notifier = c.read(receiptFormControllerProvider.notifier);
    notifier.setDate(today.subtract(const Duration(days: 1)));
    notifier.resetForm();
    expect(formDate(c), today);

    final tomorrow = passMidnight(c);

    expect(formDate(c), tomorrow);
  });
}
