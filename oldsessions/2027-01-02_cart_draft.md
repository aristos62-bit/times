# Κεφ. 106 — #5: Προσχέδιο καλαθιού σε SharedPreferences (02-01-2027)

> Εγκεκριμένη πρόταση (Βήμα 1 + ενσωμάτωση Βήματος 2) για το #5: αποθήκευση
> του καλαθιού νέας απόδειξης ώστε να επιβιώνει από back/force-stop/θάνατο
> process, με επαναφορά + SnackBar. Αρχιτεκτονική → `DESIGN.md` §2.2.

## Τι άλλαξε

### Βήμα 1 — Μοντέλο / Repository / Provider

- `AppConstants.cartDraftKey = 'cart_draft'` (νέο block μετά το
  `topItemsMetricKey`).
- Νέο `lib/data/models/cart_draft.dart`:
  - `CartDraftLine{itemId, unitId, quantity, priceCents, discountCents,
    enteredTotalCents}` — `fromJson` επιστρέφει `null` για χαλασμένη γραμμή
    (παραλείπεται μόνο αυτή), `quantity` ακέραιο → double, αρνητικό
    `enteredTotalCents` → `null` (display-only snapshot).
  - `CartDraft{date, supplierId, lines, skippedLines}` — `version: 1`,
    strict έλεγχος `json['version'] is! int || != version` και μη-int
    `supplierId` → `return null`· `skippedLines` ΔΕΝ γράφεται στο JSON.
- Νέο `cart_draft_repository.dart` / `cart_draft_repository_impl.dart`:
  - `read()` (sync): `null` αν λείπει· χαλασμένο JSON / μη έγκυρο σχήμα →
    `LogTag.ui` error + **αυτόματη διαγραφή** (`unawaited(clear())`).
  - `save()`: άδειες γραμμές → `clear()`· σειριοποιημένες εγγραφές (`_queue`),
    ποτέ throw (αποτυχία → `LogTag.db` error).
  - `clear()`: σειριοποιημένη διαγραφή, ποτέ throw.
- Νέο `lib/data/providers/cart_draft_providers.dart`:
  `cartDraftRepositoryProvider` (singleton πάνω στο `sharedPreferencesProvider`).

### Βήμα 2 — Συντονισμός στη φόρμα

- Νέο `lib/presentation/price_entry/controllers/cart_draft_coordinator.dart`
  (ξεχωριστό αρχείο λόγω ορίου 500 γραμμών — `receipt_form_controller.dart`
  τελικά **498 γρ.**):
  - `startLoad()` καλείται στο `build()` του controller: sync `read()` →
    async `_restore`: επίλυση `supplierId`/`itemId`/`unitId` από τα
    repositories, επικύρωση κάθε γραμμής με `ReceiptValidator.validateLine`
    + `unit.allowsDecimal` + όριο `maxReceiptLines` → εφαρμογή state + επανα-
    αποθήκευση καθαρού προσχεδίου. Αν όλες οι γραμμές άκυρες → `clear()`
    χωρίς SnackBar.
  - `_revision` generation counter + `_loaded` flag: κάθε μετάλλαξη/
    `resetForm`/`loadReceiptForEdit` ακυρώνει pending φόρτωση· όσο φορτώνει,
    η άδεια φόρμα ΔΕΝ σβήνει το προσχέδιο. Μετά το load, κάθε αλλαγή γράφει
    προσχέδιο (άδειες γραμμές → `clear()`).
  - `resetForm()` → `clear()` (exit-confirm «Ναι», save, restore, cancel edit).
  - `loadReceiptForEdit`: `onEditStarted` ακυρώνει pending load· `onEditLoaded`
    σβήνει το προσχέδιο ΜΟΝΟ μετά την επιτυχία.
  - `removeLinesForItem(itemId)`: αφαίρεση γραμμών διαγραμμένου είδους
    (in-session) + consume-once notice.
  - Defensive: αν το `cartDraftRepositoryProvider` δεν λυθεί (tests χωρίς
    `sharedPreferencesProvider` override), log `LogTag.ui` + sync απενεργό —
    η φόρμα δουλεύει χωρίς προσχέδιο.
- `ReceiptFormController`: ενσωμάτωση σε `build`, `setDate`, `setSupplier`,
  `addDraftLine`, `removeDraftLine`, `resetForm`, `loadReceiptForEdit`,
  `_onDayChanged`· νέο getter `cartDraft`.
- `ItemManagementController.deleteItem`: μετά το επιτυχές delete καλεί
  `removeLinesForItem(id)` (αφαίρεση άκυρων γραμμών + SnackBar).
- `AppMessages` +3 SPoT: `cartDraftRestored` («Το καλάθι επανήλθε από το
  προσχέδιο»), `cartDraftRestoredSkipped(count)` («Το καλάθι επανήλθε —
  αφαιρέθηκαν N άκυρες γραμμές»), `draftLinesRemoved(count)` («Αφαιρέθηκαν N
  γραμμές από το καλάθι»).
- `PriceEntryPage`: post-frame + `ref.listen` callback που καταναλώνει
  consume-once notices του coordinator → `AppFeedback.showSuccess` (ποτέ
  SnackBar μέσα σε build).

## Tests

- Νέο `test/data/repositories/cart_draft_repository_impl_test.dart` (15):
  roundtrip, ακέραια ποσότητα → double, χαλασμένη γραμμή → skip,
  αρνητικό snapshot → null, κενά prefs, 6 άκυρα JSON → `null` + αυτόματη
  διαγραφή (`pumpEventQueue`), `save()` άδειο → clear, `save()` με NaN δεν
  πετά + η ουρά ζει, save→clear χωρίς await κρατά σειρά.
- Νέο `test/presentation/price_entry/controllers/receipt_form_controller_draft_test.dart`
  (9): αποθήκευση σε κάθε αλλαγή + διαγραφή σε άδειο καλάθι, επαναφορά
  (ids→ονόματα + consume-once), skip άκυρων/ορφανών + καθαρή επαν-αποθήκευση,
  όλες άκυρες → διαγραφή, όριο `maxReceiptLines`, reset σε εκκρεμή φόρτωση,
  `loadReceiptForEdit` (αποτυχία κρατά, επιτυχία σβήνει, cancelEdit), διαγραφή
  είδους, missing prefs override.
- Νέο `test/presentation/price_entry/price_entry_page_draft_test.dart` (4):
  SnackBar επαναφοράς + γραμμή ορατή, skip μήνυμα, αφαίρεση γραμμών ενώ η
  σελίδα είναι ανοιχτή, χωρίς προσχέδιο → κανένα SnackBar.
- `test/core/constants/app_messages_test.dart`: +2 tests για τα νέα μηνύματα
  (`cartDraftRestored` στη λίστα `_allConstStrings`).

## Έλεγχοι

- `flutter analyze --no-pub`: **No issues found**.
- Targeted: repo 15/15, controller draft 9/9, widget 4/4, SPoT OK.
- Full suite: **1756/1756** ✓ (από 1726, +30).
- Γραμμές: `receipt_form_controller.dart` 498, `cart_draft_coordinator.dart`
  259, `cart_draft_repository_impl.dart` 66, `cart_draft.dart` 120,
  `price_entry_page.dart` 279, `item_management_controller.dart` 249.

## Backups

- `backups/2027-01-02_cart_draft/` — `app_constants.dart`, `app_messages.dart`,
  `receipt_form_controller.dart`, `price_entry_page.dart`,
  `item_management_controller.dart`, `app_messages_test.dart`, `DESIGN.md`,
  `oldsessions.md`, `error_list.md` (πριν τα edits).

## Device test (POCO X3 `9593c01e`)

- Release APK (`flutter build apk --release --no-pub`) · fixture SQLite v5
  (`Milk`/`Market`/`Τεμάχιο`) μέσω Επαναφοράς αντιγράφου.
- Σενάρια (όλα OK):
  - Προσθήκη γραμμής `Milk 1 τεμ · 2,00 €` + προμηθευτής `Market` → force-stop
    → relaunch → tab «Εισαγωγή»: επανήλθαν προμηθευτής + γραμμή + SnackBar
    «Το καλάθι επανήλθε από το προσχέδιο».
  - Exit-confirm «Ναι» (system back με γραμμές) → φόρμα κενή· force-stop →
    relaunch: κενή φόρμα, κανένα SnackBar (το προσχέδιο σβήστηκε).
  - Επαναφορά αντιγράφου με γραμμή στο καλάθι → μετά την επαναφορά η φόρμα
    είναι κενή χωρίς SnackBar (το προσχέδιο σβήστηκε).
  - Διαγραφή είδους `Milk` από Ρυθμίσεις → η γραμμή αφαιρέθηκε από το καλάθι
    («Δεν υπάρχουν γραμμές ακόμα») + μήνυμα διαγραφής.
  - Αποθήκευση απόδειξης #1 → φόρμα κενή· force-stop → relaunch: κενή φόρμα,
    κανένα SnackBar (το προσχέδιο σβήστηκε · η απόδειξη #1 παραμένει 2,00 €).
  - Edit mode (άνοιγμα απόδειξης #1 + αφαίρεση γραμμής) → force-stop →
    relaunch: κενή νέα φόρμα, κανένα SnackBar (edit mode ΔΕΝ γράφει προσχέδιο
    · η απόδειξη #1 ακέραιη).
- Logcat: 0 `FATAL` / `E/flutter` / `ANR`.
- Cleanup: διαγραφή fixture από `/sdcard/Download` + screenshots `/sdcard/s*.png`
  · `pm clear com.app.times` · επανεγκατάσταση `original-base.apk` (version
  1.0.0) · ρυθμίσεις συσκευής αμετάβλητες (auto_time=1, auto_time_zone=1,
  Europe/Athens, font_scale=1.0) · διαγραφή `device test/`.
