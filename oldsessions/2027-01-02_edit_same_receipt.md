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
