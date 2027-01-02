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

- Release build: `flutter build apk --release --no-pub` → `app-release.apk`
  (68.9MB), `adb install -r` (package `com.app.times`).
- **Θετικό σενάριο (καθαρή φόρμα)**: προσωρινή ζώνη `Pacific/Pago_Pago`
  (`auto_time_zone=0`, τοπική ώρα `2027-01-01 22:29 SST`) → εκκίνηση app →
  καρτέλα «Εισαγωγή» → ημερομηνία φόρμας «Παρ 1 Ιαν» (κενή φόρμα, χωρίς
  γραμμές). Αλλαγή ζώνης σε `Europe/Athens` (`2027-01-02 11:29 EET`) με την
  app ανοιχτή (ίδιο PID `21733`) → μετά το tick του `todayProvider` (έλεγχος
  `11:31:07`) η ημερομηνία ενημερώθηκε μόνη της σε «Σάβ 2 Ιαν» χωρίς
  επανεκκίνηση/ενέργεια χρήστη ✓.
- **Αρνητικό σενάριο (χειροκίνητη επιλογή ίδιας ημέρας)**: date picker
  («Σάβ 2 Ιαν») → ΟΚ χωρίς αλλαγή ημέρας (`_dateTouched=true`) → επιστροφή
  ζώνης σε `Pacific/Pago_Pago` (`2027-01-01 22:31 SST`) με την app ανοιχτή
  (ίδιο PID) → μετά από 68s η ημερομηνία έμεινε «Σάβ 2 Ιαν» ✓.
- logcat: κανένα `FATAL`/`E/flutter`/ANR για το `com.app.times` (release
  logs σιωπηλά) ✓.
- **Καθαρισμός/επαναφορά**: force-stop + `pm clear com.app.times` +
  επανεγκατάσταση αρχικού release APK (build `033b8ec`) → κενή αρχική
  κατάσταση («Δεν υπάρχουν καταχωρημένες τιμές για αυτή την περίοδο») ✓·
  ρυθμίσεις συσκευής αρχικές (`auto_time=1`, `auto_time_zone=1`,
  `Europe/Athens`, `font_scale=1.0`, night yes, rotation 1/0) ✓· κανένα
  δεδομένο/αρχείο δοκιμής στη συσκευή, διαγραφή τοπικού `device test/` ✓·
  επιστροφή στον launcher ✓.

## Backups

- `backups/2027-01-02_form_date_rollover/` — controller + `receipts_management_editor_test.dart` + `error_list.md` + `oldsessions.md` πριν το edit.
- `backups/2027-01-02_form_date_rollover_device/` — docs πριν το device test.
