# Κεφ. 101 — Αλλαγή ημέρας: αυτόματη ενημέρωση ημερομηνίας φόρμας (#3 · 02-01-2027)

> Κλείνει το #3 του `error_list.md`: η ημερομηνία της φόρμας απόδειξης
> οριζόταν μία φορά στο `build()` (`DateTime.now()`), άρα αν η εφαρμογή έμενε
> ανοιχτή πάνω από τα μεσάνυχτα η νέα απόδειξη έπαιρνε τη χθεσινή ημερομηνία.

## Αλλαγή

| Αρχείο | Αλλαγή | Γραμμές |
|---|---|---|
| `lib/presentation/price_entry/controllers/receipt_form_controller.dart` | `_dateTouched` flag (set στο `setDate` πριν το equality gate, reset σε `build`/`resetForm`) · `build()`: `ref.listen<DateTime>(todayProvider, ...)` (όχι `watch` — δεν ξαναχτίζει τη φόρμα) · `_onDayChanged(today)`: ενημερώνει μόνο «καθαρή» φόρμα (`!_dateTouched && !isSaving && editingId == null && supplier == null && draftLines.isEmpty`) με `state.copyWith(date: today)` + log `[UI]` (ενημερώθηκε / έμεινε ως έχει) · doc comments | 482 |
| `test/.../controllers/receipt_form_controller_day_change_test.dart` | Νέο test file (κανόνας 4): καθαρή φόρμα → νέα ημερομηνία + log · ημερομηνία χρήστη (και ίδια μέρα) → μένει · προμηθευτής → μένει + log · γραμμή καλαθιού → μένει · edit mode (`editingId`) → μένει · διαδοχικές αλλαγές ημέρας · `resetForm` → ξαναενημερώνεται | 142 |
| `test/presentation/settings/widgets/receipts_management_editor_test.dart` | `pumpEditor`: override `todayProvider.overrideWithBuild((ref, self) => DateTime(2026, 9, 27))` — χωρίς real Timer (ο controller ακούει πλέον `todayProvider`) | +6 |
| `error_list.md` | #3 → Κλειστό | — |
| `oldsessions.md` | TOC row #101 + σύνοψη | — |

## Τι δεν άλλαξε

`ReceiptFormState` (κανένα νέο πεδίο/freezed regeneration), `todayProvider`,
`price_entry_page`, `receipt_header_section`, `save_receipt_button`,
validators, DB, `DESIGN.md`. Η αρχική ημερομηνία και το `resetForm` μένουν
σε `DateUtils.dateOnly(DateTime.now())` (φρέσκια ημέρα χωρίς το παράθυρο έως
60s του `todayProvider`).

## Επαλήθευση (02-01-2027)

| Έλεγχος | Αποτέλεσμα |
|---|---|
| `flutter analyze --no-pub` | **No issues found!** (4.5s) |
| targeted tests (day_change, controller, receipts_management_editor, receipt_header_section) | **51/51** All tests passed! (`--timeout 60s`) |
| full `flutter test --no-pub --timeout 60s` | **1684/1684** ✓ (All tests passed! · +7 νέα από 1677) |

## Device test (POCO X3 · `9593c01e` · 02-01-2027)

(εκκρεμεί — θα ενημερωθεί μετά το build στη συσκευή)

## Backups

- `backups/2027-01-02_form_date_rollover/` — controller + `receipts_management_editor_test.dart` + `error_list.md` + `oldsessions.md` πριν το edit.
