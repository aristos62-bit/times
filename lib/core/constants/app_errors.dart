/// SPoT: Μηνύματα σφαλμάτων (validation, DB, backup) — «τι δείχνει λάθος».
///
/// Οι οθόνες/controllers εμφανίζουν ΜΟΝΟ αυτά τα strings μέσω
/// AppFeedback.showError(context, AppErrors.xxx) (§2.0.6/§1.3). Τα
/// exceptions (app_exceptions.dart) κάνουν mapping εδώ — ποτέ raw string
/// στα UI. Το logging των σφαλμάτων γίνεται στο σημείο αποτυχίας
/// (tag DB/backup/UI, debug_config), όχι εδώ — καθαρά δεδομένα.
///
/// NOTE(Φάση3-Βήμα6): τα validation messages (§2.2 «Validation πριν την
/// αποθήκευση») προστέθηκαν σε δύο φάσεις: `nameRequired`/`nameTooLong` στο
/// Βήμα 4 (NameValidator) και τιμή/ποσότητα/μονάδα/προμηθευτής/γραμμές/
/// `nameExists` στο Βήμα 6α (ReceiptValidator + inline UI). Καταναλωτές:
/// `domain/validators/*`, `unit_quantity_price_section`, `save_receipt_button`,
/// `new_item_flow_dialog`, `receipt_header_section`.
library;

/// Abstract SPoT class — μόνο σταθερές, δεν instantiate (pattern AppConstants).
abstract final class AppErrors {
  // ─── DB / Data (§2.1, §2.2) ─────────────────────────────────────────────
  /// §2.2: αποτυχία αποθήκευσης απόδειξης → AppFeedback.showError.
  /// Αναφέρεται ήδη στο app_feedback.dart docstring (γραμμή 6).
  static const String saveFailed = 'Σφάλμα κατά την αποθήκευση';

  /// §2.1 + §2.4 (AsyncValueView): generic σφάλμα φόρτωσης δεδομένων.
  /// Εμφανίζεται σε 2+ σημεία → SPoT (§1.1).
  ///
  /// NOTE(επαληθευμένο 01-10-2026): το `loadDataFailed` καλύπτει και τα
  /// write-time σφάλματα καταλόγου (χωρίς δικό τους μήνυμα — απόφαση:
  /// races ~αδύνατα λόγω pre-checks/πυλών, βλ. `guardRepo`). Στην παραγωγή
  /// η βάση τρέχει σε background isolate και τα σφάλματα φτάνουν ως
  /// `DriftRemoteException` (όχι `SqliteException` — χάνεται στη
  /// σειριοποίηση)· το mapping πιάνει κάθε `Exception` (το `Error` μένει
  /// σκόπιμα εκτός). Το validation (Βήμα 6) καλύπτει τα σφάλματα εισόδου
  /// πριν το DB· τα write-time conflicts πιάνονται από pre-checks + πύλες.
  static const String loadDataFailed = 'Σφάλμα κατά τη φόρτωση δεδομένων';

  // ─── Backup / Restore (§2.3) ────────────────────────────────────────────
  /// §2.3 (Βήμα 1 Export + Βήμα 3 auto-backup): αποτυχία δημιουργίας
  /// αντιγράφου — στο Restore ακυρώνει τη διαδικασία.
  static const String backupFailed = 'Σφάλμα κατά τη δημιουργία αντιγράφου';

  /// §2.3 (Βήμα 2): το επιλεγμένο αρχείο απέτυχε τον validation
  /// (SQLite header + αναμενόμενοι πίνακες) — ΚΑΜΙΑ αλλαγή στη βάση.
  static const String invalidBackupFile =
      'Το αρχείο δεν είναι έγκυρο αντίγραφο της βάσης';

  /// §2.3 (Βήμα 4): αποτυχία αντικατάστασης/επαναφοράς μετά την επιβεβαίωση.
  static const String restoreFailed = 'Σφάλμα κατά την επαναφορά αντιγράφου';

  // ─── Validation (§2.2:214-218 · Φάση 3 Βήμα 4) ────────────────────────────
  /// §2.2: άδειο όνομα σε Κατηγορία/Υποκατηγορία/Είδος/Προμηθευτή.
  static const String nameRequired = 'Το όνομα είναι υποχρεωτικό';

  /// §2.2: όνομα πάνω από `AppConstants.maxItemNameLength` χαρακτήρες.
  static const String nameTooLong = 'Το όνομα είναι πολύ μεγάλο';

  /// §2.2 (Φάση 3 Βήμα 6α): το όνομα υπάρχει ήδη (case/tone-insensitive) —
  /// inline μήνυμα στο dialog νέου είδους για Κατηγορία/Υποκατηγορία (6ζ).
  static const String nameExists = 'Το όνομα υπάρχει ήδη';

  // ─── Validation γραμμής / απόδειξης (§2.2 · Φάση 3 Βήμα 6α) ──────────────
  /// §2.2: τιμή ≤ `AppConstants.validationMinPrice` (π.χ. «0»).
  static const String priceMustBePositive =
      'Η τιμή πρέπει να είναι μεγαλύτερη από 0';

  /// §2.2: τιμή πάνω από `AppConstants.maxPriceCents`.
  static const String priceTooLarge = 'Η τιμή είναι πολύ μεγάλη';

  /// §2.2: έκπτωση μονάδας πάνω από την τιμή (`discountCents > priceCents`).
  static const String discountTooLarge =
      'Η έκπτωση δεν μπορεί να ξεπερνά την τιμή';

  /// §2.2: αρνητική έκπτωση (defensive, programmatic-only — το UI regex
  /// αποκλείει το «−», `CurrencyTextField.parseCents`).
  static const String discountNegative =
      'Η έκπτωση δεν μπορεί να είναι αρνητική';

  /// §2.2: ποσότητα ≤ `AppConstants.validationMinQuantity` (π.χ. «0»).
  static const String quantityMustBePositive =
      'Η ποσότητα πρέπει να είναι μεγαλύτερη από 0';

  /// §2.2: ποσότητα πάνω από `AppConstants.maxQuantity`.
  static const String quantityTooLarge = 'Η ποσότητα είναι πολύ μεγάλη';

  /// §2.2:218: δεκαδική ποσότητα σε μονάδα με `Unit.allowsDecimal == false`.
  static const String quantityMustBeInteger =
      'Η ποσότητα πρέπει να είναι ακέραιος αριθμός';

  /// §2.2: δεν έχει επιλεγεί μονάδα μέτρησης για τη γραμμή.
  static const String unitRequired = 'Επιλέξτε μονάδα μέτρησης';

  /// §2.2: δεν έχει επιλεγεί προμηθευτής για την απόδειξη.
  static const String supplierRequired = 'Επιλέξτε προμηθευτή';

  /// §2.3: δεν έχει επιλεγεί κατηγορία στο dialog επεξεργασίας είδους
  /// (κενή ή χάθηκε η επιλογή με πληκτρολόγηση πάνω στο πεδίο).
  static const String categoryRequired = 'Επιλέξτε κατηγορία';

  /// §2.3: δεν έχει επιλεγεί υποκατηγορία στο dialog επεξεργασίας είδους.
  static const String subCategoryRequired = 'Επιλέξτε υποκατηγορία';

  /// §2.3: δεν έχει επιλεγεί τμήμα στο dialog επεξεργασίας είδους.
  static const String itemGroupRequired = 'Επιλέξτε τμήμα';

  // ─── Statistics export (§2.3 · 28-09-2026) ─────────────────────────────────
  /// §2.3: αποτυχία εξαγωγής καρτέλας (bytes ή save dialog) → showError.
  /// Χωριστό από τα backup errors (άλλο domain, §1.1).
  static const String statsExportFailed = 'Σφάλμα κατά την εξαγωγή';

  // ─── Εξαγωγή καταλόγου (§2.3 · 30-09-2026) ───────────────────────────────
  /// §2.3: αποτυχία δημιουργίας XLSX καταλόγου → showError (άλλο domain
  /// από stats/backup, §1.1).
  static const String catalogExportFailed = 'Σφάλμα κατά την εξαγωγή καταλόγου';

  // ─── Κλείδωμα εφαρμογής (§2.3 · 30-09-2026) ──────────────────────────────
  /// §2.3: η ταυτοποίηση απέτυχε σε επίπεδο πλατφόρμας (όχι ακύρωση χρήστη
  /// — αυτή είναι σιωπηλή) → showError μέσω `runControllerOp`.
  static const String appLockFailed = 'Σφάλμα ταυτοποίησης';

  /// §2.2: κενό «καλάθι» — τουλάχιστον 1 γραμμή. Το πάνω όριο
  /// (`maxReceiptLines`) καλύπτεται από το `AppMessages.receiptLinesLimitReached`.
  static const String receiptLinesRequired =
      'Προσθέστε τουλάχιστον μία γραμμή';
}