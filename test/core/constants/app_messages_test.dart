/// Unit tests για το SPoT `AppMessages` (core/constants/app_messages.dart) — §1.1.
///
/// Μόνο απλές σταθερές/μέθοδοι → plain `test()`, χωρίς widget pump (ίδιο στυλ με
/// app_strings_test). Τιμές επαληθευμένες λέξη-προς-λέξη με το DESIGN.md
/// (§2.2, §2.3, §2.4) κατά την υλοποίηση.
library;

import 'package:flutter_test/flutter_test.dart';

import 'package:times/core/constants/app_messages.dart';

void main() {
  group('AppMessages', () {
    // ─── SnackBar success (§2.2, §2.3) ──────────────────────────────────────
    test('savedReceipt = «Αποθήκευση επιτυχής» (§2.2)', () {
      expect(AppMessages.savedReceipt, 'Αποθήκευση επιτυχής');
    });

    test('restoreSuccess = «Η επαναφορά ολοκληρώθηκε» (§2.3)', () {
      expect(AppMessages.restoreSuccess, 'Η επαναφορά ολοκληρώθηκε');
    });

    // ─── Supplier create / dup (§2.4 · Φάση 3 Βήμα 3) ────────────────────────
    test('supplierAdded = «Ο προμηθευτής προστέθηκε» (§2.4)', () {
      expect(AppMessages.supplierAdded, 'Ο προμηθευτής προστέθηκε');
    });

    test('supplierExists = «Ο προμηθευτής υπάρχει ήδη» (§2.4)', () {
      expect(AppMessages.supplierExists, 'Ο προμηθευτής υπάρχει ήδη');
    });

    // ─── Item create / dup (§2.4 · Φάση 3 Βήμα 4) ───────────────────────────
    test('itemAdded = «Το είδος προστέθηκε» (§2.4)', () {
      expect(AppMessages.itemAdded, 'Το είδος προστέθηκε');
    });

    test('itemExists = «Το είδος υπάρχει ήδη» (§2.4)', () {
      expect(AppMessages.itemExists, 'Το είδος υπάρχει ήδη');
    });

    test("itemNotFound('γαλα') — δυναμικό μήνυμα (§2.4)", () {
      expect(AppMessages.itemNotFound('γαλα'), 'Δεν βρέθηκε είδος "γαλα"');
    });

    test('receiptLinesLimitReached(100) — δυναμικό μήνυμα (§2.2 · Β5ε-2)', () {
      expect(
        AppMessages.receiptLinesLimitReached(100),
        'Η απόδειξη έχει φτάσει το όριο των 100 γραμμών',
      );
    });

    test('receiptNumber(12) — label αριθμού απόδειξης (§2.2 · Βήμα 7)', () {
      expect(AppMessages.receiptNumber(12), 'Απόδειξη #12');
    });

    test('receiptLinesLabel(3) — ένδειξη πλήθους γραμμών (§2.2 · Βήμα 7)', () {
      expect(AppMessages.receiptLinesLabel(3), '3 γραμμές');
    });

    // ─── Επεξεργασία / Διαγραφή απόδειξης (§2.2 · Φάση Α 24-09-2026) ─────────
    test('receiptUpdated = «Η απόδειξη ενημερώθηκε» (Φάση Α)', () {
      expect(AppMessages.receiptUpdated, 'Η απόδειξη ενημερώθηκε');
    });

    test('receiptDeleted = «Η απόδειξη διαγράφηκε» (Φάση Α)', () {
      expect(AppMessages.receiptDeleted, 'Η απόδειξη διαγράφηκε');
    });

    test('deleteReceiptConfirm — αριθμός + προμηθευτής (Φάση Α)', () {
      expect(
        AppMessages.deleteReceiptConfirm(12, 'Μάρκος'),
        'Διαγραφή απόδειξης #12 (Μάρκος);',
      );
    });

    test('deleteDraftLineConfirm — όνομα γραμμής (§2.2)', () {
      expect(
        AppMessages.deleteDraftLineConfirm('Γάλα'),
        'Διαγραφή γραμμής "Γάλα";',
      );
    });

    test('editDiscardDraftsConfirm — ακριβές κείμενο (Φάση Α)', () {
      expect(
        AppMessages.editDiscardDraftsConfirm,
        'Υπάρχουν μη αποθηκευμένες γραμμές. Φόρτωση απόδειξης για επεξεργασία;',
      );
    });

    // ─── Confirm dialog defaults (§2.4) ─────────────────────────────────────
    test('confirmDialogTitle = «Επιβεβαίωση» (§2.4)', () {
      expect(AppMessages.confirmDialogTitle, 'Επιβεβαίωση');
    });

    test('confirmDialogConfirm = «Ναι» (§2.4)', () {
      expect(AppMessages.confirmDialogConfirm, 'Ναι');
    });

    test('confirmDialogCancel = «Ακύρωση» (§2.4)', () {
      expect(AppMessages.confirmDialogCancel, 'Ακύρωση');
    });

    // ─── Confirm messages (§2.2.221) ────────────────────────────────────────
    test('exitUnsavedConfirm — ακριβές κείμενο (§2.2.221)', () {
      expect(
        AppMessages.exitUnsavedConfirm,
        'Έχετε μη αποθηκευμένες γραμμές. Έξοδος χωρίς αποθήκευση;',
      );
    });

    // ─── Categories CRUD (§2.3 · Φάση 4 Βήμα 4) ─────────────────────────────
    test('categoryAdded/Updated/Deleted (§2.3 · Βήμα 4)', () {
      expect(AppMessages.categoryAdded, 'Η κατηγορία προστέθηκε');
      expect(AppMessages.categoryUpdated, 'Η κατηγορία ενημερώθηκε');
      expect(AppMessages.categoryDeleted, 'Η κατηγορία διαγράφηκε');
    });

    test('subCategoryAdded/Updated/Deleted (§2.3 · Βήμα 4)', () {
      expect(AppMessages.subCategoryAdded, 'Η υποκατηγορία προστέθηκε');
      expect(AppMessages.subCategoryUpdated, 'Η υποκατηγορία ενημερώθηκε');
      expect(AppMessages.subCategoryDeleted, 'Η υποκατηγορία διαγράφηκε');
    });

    test('itemsInUseTooltip — πλήθος ειδών σε χρήση (Α2-1 · Βήμα 4)', () {
      expect(
        AppMessages.itemsInUseTooltip(3),
        'Δεν μπορεί να διαγραφεί: 3 είδη έχουν καταχωρημένες τιμές',
      );
    });

    test('deleteCategoryConfirm/deleteSubCategoryConfirm (§2.3 · Βήμα 4)', () {
      expect(
        AppMessages.deleteCategoryConfirm('ΤΡΟΦΙΜΑ', 2),
        'Διαγραφή κατηγορίας "ΤΡΟΦΙΜΑ" με 2 είδη; Τα είδη θα διαγραφούν.',
      );
      expect(
        AppMessages.deleteSubCategoryConfirm('Γαλακτοκομικά', 1),
        'Διαγραφή υποκατηγορίας "Γαλακτοκομικά" με 1 είδη; '
        'Τα είδη θα διαγραφούν.',
      );
    });

    // ─── Suppliers CRUD (§2.3 · 24-09-2026) ─────────────────────────────────
    test('supplierUpdated/supplierDeleted (§2.3)', () {
      expect(AppMessages.supplierUpdated, 'Ο προμηθευτής ενημερώθηκε');
      expect(AppMessages.supplierDeleted, 'Ο προμηθευτής διαγράφηκε');
    });

    test('itemUpdated/itemDeleted/deleteItemConfirm/itemLinesTooltip (§2.3)', () {
      expect(AppMessages.itemUpdated, 'Το είδος ενημερώθηκε');
      expect(AppMessages.itemDeleted, 'Το είδος διαγράφηκε');
      expect(
        AppMessages.deleteItemConfirm('Γάλα'),
        'Διαγραφή είδους "Γάλα";',
      );
      expect(
        AppMessages.itemLinesTooltip(2),
        'Δεν μπορεί να διαγραφεί: 2 γραμμές',
      );
    });

    test('deleteSupplierConfirm — χωρίς cascade-διατύπωση (RESTRICT §3)', () {
      expect(
        AppMessages.deleteSupplierConfirm('Μάρκος'),
        'Διαγραφή προμηθευτή "Μάρκος";',
      );
    });

    test('supplierReceiptsTooltip — πλήθος αποδείξεων (§2.3)', () {
      expect(
        AppMessages.supplierReceiptsTooltip(2),
        'Δεν μπορεί να διαγραφεί: 2 αποδείξεις',
      );
    });

    // ─── Backup / Restore (§2.3 · Φάση 4 Βήμα 5) ────────────────────────────
    test('backupCreated = «Το αντίγραφο δημιουργήθηκε» (§2.3 · Βήμα 5)', () {
      expect(AppMessages.backupCreated, 'Το αντίγραφο δημιουργήθηκε');
    });

    test('restoreConfirmWithBackup — προειδοποίηση + auto-backup (§2.3)', () {
      expect(
        AppMessages.restoreConfirmWithBackup,
        'Η επαναφορά θα αντικαταστήσει όλα τα τρέχοντα δεδομένα. '
        'Θα δημιουργηθεί πρώτα αυτόματο αντίγραφο της τρέχουσας βάσης. Συνέχεια;',
      );
    });

    // ─── Πορεία τιμής (§2.1 · 28-09-2026) ───────────────────────────────────
    test('trendItemRemoved — ορφανή επιλογή (§2.1)', () {
      expect(AppMessages.trendItemRemoved, 'Το είδος διαγράφηκε — επιλέξτε ξανά');
    });

    test('trendOtherUnitsNote(count) — σημείωση ξένων μονάδων (§2.1 Q2)', () {
      expect(AppMessages.trendOtherUnitsNote(3), '3 παλιές σε άλλη μονάδα (εκτός)');
    });

    // ─── Statistics export (§2.3 · 28-09-2026) ───────────────────────────────
    test('statsExported = «Η εξαγωγή ολοκληρώθηκε» (§2.3)', () {
      expect(AppMessages.statsExported, 'Η εξαγωγή ολοκληρώθηκε');
    });

    // ─── Εξαγωγή καταλόγου (§2.3 · 30-09-2026) ─────────────────────────────
    test('catalogExported = «Η εξαγωγή καταλόγου ολοκληρώθηκε» (§2.3)', () {
      expect(AppMessages.catalogExported,
          'Η εξαγωγή καταλόγου ολοκληρώθηκε');
    });

    // ─── Κλείδωμα εφαρμογής (§2.3 · 30-09-2026) ─────────────────────────────
    test('appLockEnabled/appLockDisabled (§2.3)', () {
      expect(AppMessages.appLockEnabled, 'Το κλείδωμα ενεργοποιήθηκε');
      expect(AppMessages.appLockDisabled, 'Το κλείδωμα απενεργοποιήθηκε');
    });

    // ─── Προσχέδιο καλαθιού (#5 · 02-01-2027) ───────────────────────────────
    test('cartDraftRestored = «Το καλάθι επανήλθε από το προσχέδιο» (#5)', () {
      expect(
        AppMessages.cartDraftRestored,
        'Το καλάθι επανήλθε από το προσχέδιο',
      );
    });

    test('cartDraftRestoredSkipped(count) / draftLinesRemoved(count) (#5)', () {
      expect(
        AppMessages.cartDraftRestoredSkipped(2),
        'Το καλάθι επανήλθε — αφαιρέθηκαν 2 άκυρες γραμμές',
      );
      expect(
        AppMessages.draftLinesRemoved(1),
        'Αφαιρέθηκαν 1 γραμμές από το καλάθι',
      );
    });

    // ─── Δεύτερο «μολύβι» σε υπό επεξεργασία απόδειξη (#8) ──────────────────
    test('receiptAlreadyEditing = «Η απόδειξη είναι ήδη υπό επεξεργασία» (#8)',
        () {
      expect(
        AppMessages.receiptAlreadyEditing,
        'Η απόδειξη είναι ήδη υπό επεξεργασία',
      );
    });

    // ─── Καθολικός έλεγχος ποιότητας (ίδιο pattern με app_strings_test) ─────
    test('κανένα const string μη-κενό, χωρίς whitespace στα άκρα, χωρίς \\n', () {
      for (final text in _allConstStrings) {
        expect(text, isNotEmpty, reason: 'Βρέθηκε κενό string');
        expect(text, text.trim(), reason: 'Whitespace στα άκρα: «$text»');
        expect(text.contains('\n'), isFalse, reason: 'Αλλαγή γραμμής: «$text»');
      }
    });
  });
}

/// Χειροκίνητα συντηρούμενη λίστα — προστίθεται κάθε νέο const member.
/// Χρησιμοποιείται μόνο από τον καθολικό έλεγχο ποιότητας.
const List<String> _allConstStrings = [
  AppMessages.savedReceipt,
  AppMessages.restoreSuccess,
  AppMessages.supplierAdded,
  AppMessages.supplierExists,
  AppMessages.itemAdded,
  AppMessages.itemExists,
  AppMessages.confirmDialogTitle,
  AppMessages.confirmDialogConfirm,
  AppMessages.confirmDialogCancel,
  AppMessages.exitUnsavedConfirm,
  AppMessages.categoryAdded,
  AppMessages.categoryUpdated,
  AppMessages.categoryDeleted,
  AppMessages.subCategoryAdded,
  AppMessages.subCategoryUpdated,
  AppMessages.subCategoryDeleted,
  AppMessages.supplierUpdated,
  AppMessages.supplierDeleted,
  AppMessages.itemUpdated,
  AppMessages.itemDeleted,
  AppMessages.receiptUpdated,
  AppMessages.receiptDeleted,
  AppMessages.editDiscardDraftsConfirm,
  AppMessages.backupCreated,
  AppMessages.restoreConfirmWithBackup,
  AppMessages.trendItemRemoved,
  AppMessages.appLockEnabled,
  AppMessages.appLockDisabled,
  AppMessages.catalogExported,
  AppMessages.cartDraftRestored,
  AppMessages.receiptAlreadyEditing,
];
