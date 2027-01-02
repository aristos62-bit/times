# Κεφ. 103 — #4β: Υπενθύμιση αντιγράφου ασφαλείας 14 ημερών (02-01-2027)

> Ολοκληρώνει το #4 (μαζί με το Κεφ. 102 / #4α). Υπενθύμιση ΜΟΝΟ όταν
> υπάρχουν αποδείξεις και είτε δεν έγινε ποτέ εξαγωγή είτε πέρασαν
> **≥14 ημέρες** (`AppConstants.backupReminderDays`, απόφαση χρήστη).
> Εμφανίζεται στις **Ρυθμίσεις → Αντίγραφα ασφαλείας** (κατάσταση + banner)
> και ως **κάρτα στην Αρχική** (υπό συνθήκη).

## Αλλαγή

| Αρχείο | Αλλαγή | Γραμμές |
|---|---|---|
| `lib/core/constants/app_constants.dart` | `backupReminderDays = 14` | 326 |
| `lib/core/constants/app_strings.dart` | SPoT strings υπενθύμισης: `backupLastExportLabel`, `backupNeverExported`, `backupReminderTitle`, `backupReminderNever`, `backupReminderOverdue(days)`, `backupReminderHomeHint` | 367 |
| `lib/data/providers/backup_reminder_providers.dart` | Νέο: `BackupReminderStatus` (`none`/`neverExported`/`overdue`) · `backupDaysSince` (UTC ημερομηνίες, DST-safe) · καθαρό `resolveBackupReminder` · `hasReceiptsProvider` (`receiptsStreamProvider.value?.isNotEmpty ?? false`) · `backupReminderStatusProvider` (lastExport + today + hasReceipts) | 68 |
| `lib/presentation/home/widgets/backup_reminder_card.dart` | Νέο: `BackupReminderCard` — `SizedBox.shrink()` όταν `none`· αλλιώς `Card` (errorContainer) με τίτλο + μήνυμα (ποτέ/ημέρες) + υπόδειξη πλοήγησης στις Ρυθμίσεις | 77 |
| `lib/presentation/home/home_page.dart` | Στην κορυφή της λίστας, υπό συνθήκη (`reminderStatus != none`), `BackupReminderCard` + spacing — καμία αλλαγή στις υπόλοιπες κάρτες | 218 |
| `lib/presentation/settings/widgets/backup_restore_section.dart` | Γραμμή κατάστασης «Τελευταία εξαγωγή αντιγράφου: …» (ημερομηνία ή «Ποτέ») + banner υπενθύμισης (errorContainer + `info_outline`) όταν `neverExported`/`overdue` — πάνω από τα 3 κουμπιά | 176 |
| `test/data/providers/backup_reminder_providers_test.dart` | Νέο (14 tests): `backupDaysSince` (ίδια ημέρα/14/DST) · `resolveBackupReminder` (χωρίς αποδείξεις/ποτέ/13/14/20/μέλλον) · providers (none/never/overdue/`markExported` σβήνει/`hasReceiptsProvider` κενή vs μία απόδειξη) | 195 |
| `test/presentation/home/widgets/backup_reminder_card_test.dart` | Νέο (9 tests): none → καμία κάρτα · ποτέ → μήνυμα+υπόδειξη · 15 ημέρες → ημέρες · πρόσφατη → καμία · mobile 320/tablet/desktop overflow · dark · semantics | 153 |
| `test/presentation/home/home_page_test.dart` | `hasReceiptsProvider` override (hermetic, default false) + 5 tests: κάρτα σε ποτέ/14 ημέρες, καμία σε 13 ημέρες/χωρίς αποδείξεις, mobile 320 no overflow· default test ελέγχει απουσία κάρτας | 388 |
| `test/presentation/settings/widgets/backup_restore_section_test.dart` | prefs/today/hasReceipts overrides + 5 tests: χωρίς αποδείξεις «Ποτέ» χωρίς υπενθύμιση · πρόσφατη ημερομηνία χωρίς υπενθύμιση · ποτέ → μήνυμα · 18 ημέρες → μήνυμα ημερών · 13 ημέρες → καμία υπενθύμιση | 307 |
| `test/core/router/app_router_test.dart`, `test/presentation/price_entry/price_entry_page_test.dart`, `test/widget_test.dart` | `hasReceiptsProvider.overrideWithValue(false)` στα hermetic overrides (η HomePage watch-άρει πλέον την ύπαρξη αποδείξεων — χωρίς override άνοιγε πραγματική βάση και το `closeSafely` άφηνε pending Timer) | — |

## Κανόνας

- `hasReceipts == false` → `none` (καμία υπενθύμιση, ακόμη κι αν ποτέ εξαγωγή).
- `hasReceipts == true` + `lastExport == null` → `neverExported`.
- `hasReceipts == true` + `backupDaysSince(lastExport, today) >= 14` → `overdue`.
- Ημερολογιακές ημέρες με UTC dates (DST-safe)· μελλοντική ημερομηνία → `none`.
- `markExported` (Κεφ. 102) ενημερώνει άμεσα `lastBackupExportProvider` →
  η υπενθύμιση σβήνει σε Αρχική + Ρυθμίσεις χωρίς restart.
- Καμία αλλαγή σε `DESIGN.md` (ίδια αρχιτεκτονική providers/UI).

## Επαλήθευση (02-01-2027)

| Έλεγχος | Αποτέλεσμα |
|---|---|
| `flutter analyze --no-pub` | **No issues found!** (4.8s) |
| targeted tests (providers, backup section, home page, reminder card, settings page, last backup export) | **70/70** All tests passed! (`--timeout 60s`) |
| full `flutter test --no-pub --timeout 60s` | **1725/1725** ✓ (+33 νέα από 1692) |

## Device test (POCO X3 · `9593c01e` · 02-01-2027)

- Release build: `flutter build apk --release --no-pub` → `app-release.apk`
  (69.0MB), `adb install -r` πάνω στην υπάρχουσα εγκατάσταση (backup αρχικού
  APK `original-base.apk` πριν το install-over).
- **Προετοιμασία δεδομένων**: fixture SQLite schema v5 (`fixture_receipt.sqlite`,
  1 προμηθευτής + 1 απόδειξη) → Ρυθμίσεις → Αντίγραφα → «Επαναφορά αντιγράφου»
  → επιλογή αρχείου → επιβεβαίωση «Ναι» → «Η επαναφορά ολοκληρώθηκε» ✓.
  Το αυτόματο αντίγραφο πριν την επαναφορά δεν μετρά ως εξαγωγή →
  `lastBackupExport` κενό («Ποτέ»), όπως αναμενόταν.
- **Ποτέ εξαγωγή + αποδείξεις**: Αρχική → κάρτα «Αντίγραφο ασφαλείας» στην
  κορυφή: «Δεν έχει εξαχθεί ακόμη αντίγραφο ασφαλείας. Κάνε εξαγωγή από τις
  Ρυθμίσεις → Αντίγραφα ασφαλείας.» ✓ · Ρυθμίσεις → Αντίγραφα: «Τελευταία
  εξαγωγή αντιγράφου: Ποτέ» + banner «Δεν έχει εξαχθεί ακόμη αντίγραφο
  ασφαλείας.» ✓.
- **Εξαγωγή**: «Εξαγωγή αντιγράφου» → system picker «Λήψεις» με προτεινόμενο
  όνομα `times_backup_20270102_121613.sqlite` → «ΑΠΟΘΗΚΕΥΣΗ» → επιστροφή χωρίς
  σφάλμα· αρχείο 77.824 B στο `/sdcard/Download` ✓. Ρυθμίσεις: «Τελευταία
  εξαγωγή αντιγράφου: Σάβ 2 Ιαν», banner εξαφανίστηκε ✓ · Αρχική: κάρτα
  εξαφανίστηκε αμέσως (χωρίς restart) ✓.
- **Όριο 14 ημερών** (ρολόι συσκευής με `auto_time=0` + `cmd alarm set-time`,
  επαναφορά `auto_time=1` στο τέλος):
  - 13 ημέρες (15-01-2027): Αρχική χωρίς κάρτα ✓ · Ρυθμίσεις «Τελευταία
    εξαγωγή αντιγράφου: Σάβ 2 Ιαν» χωρίς banner ✓.
  - 14 ημέρες (16-01-2027, force-stop + relaunch): Αρχική κάρτα «Έχουν περάσει
    14 ημέρες από την τελευταία εξαγωγή αντιγράφου. Κάνε εξαγωγή από τις
    Ρυθμίσεις → Αντίγραφα ασφαλείας.» ✓ · Ρυθμίσεις banner «Έχουν περάσει
    14 ημέρες από την τελευταία εξαγωγή αντιγράφου.» ✓.
- logcat: κανένα `FATAL`/`E/flutter`/ANR για το `com.app.times` ✓.
- **Καθαρισμός/επαναφορά**: αφαίρεση `times_backup_20270102_121613.sqlite` +
  `fixture_receipt.sqlite` από `/sdcard/Download` · force-stop + `pm clear
  com.app.times` + επανεγκατάσταση `original-base.apk` → κενή αρχική
  κατάσταση («Δεν υπάρχουν καταχωρημένες τιμές για αυτή την περίοδο») ✓ ·
  ρυθμίσεις συσκευής αμετάβλητες (`auto_time=1`, `auto_time_zone=1`,
  `Europe/Athens`, ώρα συγχρονισμένη, `font_scale=1.0`, night yes,
  rotation 1/0) ✓ · διαγραφή τοπικού `device test/` ✓ · επιστροφή στον
  launcher ✓.

## Backups

- `backups/2027-01-02_backup_reminder/` — όλα τα τροποποιημένα αρχεία
  κώδικα/tests + `oldsessions.md` πριν τα edits.
- `backups/2027-01-02_backup_reminder_device/` — docs πριν το device test.
