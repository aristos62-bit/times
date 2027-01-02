# Κεφ. 107 — #8: Δεύτερο «μολύβι» στην ίδια απόδειξη (02-01-2027)

> Υλοποίηση της εγκεκριμένης λύσης για το #8: αν η απόδειξη είναι ήδη υπό
> επεξεργασία (`editingId == summary.id`), το «μολύβι» δεν ξαναφορτώνει —
> οι αλλαγές μένουν, για απόρριψη υπάρχει το «Ακύρωση» στο banner. Ο
> `ReceiptFormController` δεν αλλάζει.

## Τι άλλαξε

- `AppMessages.receiptAlreadyEditing` = «Η απόδειξη είναι ήδη υπό
  επεξεργασία» (SPoT, τέλος κλάσης).
- `RecentReceiptsList._editReceipt` (`recent_receipts_list.dart`):
  - Guard μετά το `isSaving`: `editingId == summary.id` → SnackBar
    `receiptAlreadyEditing` + `return` (καμία επαναφόρτωση).
  - Ο έλεγχος drafts απλοποιείται σε `if (form.draftLines.isNotEmpty)`
    (ισοδύναμο — το same-id έχει ήδη επιστρέψει).
  - Doc comment ενημερωμένο.
- `ReceiptsManagementEditor._editAndGo` (`receipts_management_editor.dart`):
  - Guard μετά το `isSaving`: `editingId == summary.id` → μόνο
    `context.goNamed(AppRoutes.priceEntry)` + `return` (μετάβαση στο tab
    «Εισαγωγή» χωρίς επαναφόρτωση, χωρίς dialog).
  - Έλεγχος drafts σε `if (form.draftLines.isNotEmpty)` · doc comment.
- Controller: **καμία αλλαγή** (`loadReceiptForEdit` αμετάβλητο).

## Tests

- `test/presentation/price_entry/widgets/recent_receipts_list_actions_test.dart`:
  νέο `μολύβι ξανά στην ίδια απόδειξη → κρατά τις αλλαγές` (edit → αφαίρεση
  γραμμής → δεύτερο μολύβι → `draftLines` κενά, `editingId == 1`, SnackBar
  `receiptAlreadyEditing`). Red πριν το fix (θα ξαναφόρτωνε τη γραμμή).
- `test/presentation/settings/widgets/receipts_management_editor_test.dart`:
  νέο `μολύβι ξανά στην ίδια απόδειξη → μόνο μετάβαση, κρατά αλλαγές` (edit
  από Ρυθμίσεις → αφαίρεση γραμμής → επιστροφή Ρυθμίσεις → δεύτερο μολύβι →
  tab Εισαγωγή, χωρίς `editDiscardDraftsConfirm`, `editingId` ίδιο,
  `draftLines` κενά, banner «Απόδειξη #…»).
- `test/core/constants/app_messages_test.dart`: explicit test για
  `receiptAlreadyEditing` + προσθήκη στη λίστα `_allConstStrings`.

## Έλεγχοι

- `flutter analyze --no-pub`: **No issues found**.
- Targeted (`--timeout 120s`): app_messages + actions + editor **57/57** ✓.
- Full suite (`--timeout 120s`): **1759/1759** ✓ (+3 από 1756).
- Γραμμές: `app_messages.dart` 221, `recent_receipts_list.dart` 251,
  `receipts_management_editor.dart` 262, `app_messages_test.dart` 288,
  `recent_receipts_list_actions_test.dart` 327,
  `receipts_management_editor_test.dart` 383 (όλα < 500).
- `DESIGN.md`: καμία αλλαγή (όχι αρχιτεκτονική αλλαγή).

## Backups

- `backups/2027-01-02_edit_same_receipt/` — `app_messages.dart`,
  `recent_receipts_list.dart`, `receipts_management_editor.dart`,
  `app_messages_test.dart`, `recent_receipts_list_actions_test.dart`,
  `receipts_management_editor_test.dart`, `oldsessions.md`, `error_list.md`
  (πριν τα edits).

## Device test (POCO X3 `9593c01e`)

- Release APK (`flutter build apk --release --no-pub`) · fixture SQLite v5
  (`Milk`/`Market`/`Τεμάχιο` + απόδειξη #1 ημερομηνίας σήμερα, 1 γραμμή
  2,00 €) μέσω Επαναφοράς αντιγράφου (σημ.: `receipts.date` σε unix
  **seconds** — drift default mapping).
- Σενάρια (όλα OK):
  - Εισαγωγή → μολύβι απόδειξης #1 → banner «Απόδειξη #1» + γραμμή Milk
    → διαγραφή γραμμής (confirm «Ναι») → «Δεν υπάρχουν γραμμές ακόμα»,
    «Ενημέρωση Απόδειξης» ανενεργή.
  - Δεύτερο μολύβι στην ίδια απόδειξη (Πρόσφατες αποδείξεις) → SnackBar
    «Η απόδειξη είναι ήδη υπό επεξεργασία», **καμία επαναφόρτωση** (η
    γραμμή μένει σβησμένη, banner «Απόδειξη #1» και προμηθευτής Market
    παραμένουν).
  - Ρυθμίσεις → Αποδείξεις → μολύβι στην ίδια (υπό επεξεργασία) απόδειξη
    → μόνο μετάβαση στο tab «Εισαγωγή», χωρίς dialog/επαναφόρτωση·
    `draftLines` κενά, banner «Απόδειξη #1» ακέραιο.
  - «Ακύρωση» στο banner → νέα κενή φόρμα· μολύβι απόδειξης #1 → φορτώνει
    κανονικά τη γραμμή Milk (regression OK).
- Logcat: 0 `FATAL` / `E/flutter` / `ANR`.
- Cleanup: διαγραφή fixture από `/sdcard/Download` + `/sdcard/d.png` ·
  `pm clear com.app.times` · επανεγκατάσταση `original-base.apk` (version
  1.0.0) · ρυθμίσεις συσκευής αμετάβλητες (auto_time=1, auto_time_zone=1,
  Europe/Athens, font_scale=1.0, accelerometer_rotation=1) · διαγραφή
  `device test/`.
- Το #8 **έκλεισε** στο `error_list.md` (02-01-2027) με απόφαση χρήστη
  μετά το device test (κανόνας 9).
