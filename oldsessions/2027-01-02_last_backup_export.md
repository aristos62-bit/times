# Κεφ. 102 — #4α: Καταγραφή ημερομηνίας τελευταίας εξαγωγής αντιγράφου (02-01-2027)

> Πρώτο βήμα του #4 (το #4 μένει ανοιχτό έως την υπενθύμιση 3β):
> αποθηκεύεται η στιγμή της τελευταίας επιτυχημένης εξαγωγής αντιγράφου,
> ώστε να είναι διαθέσιμη για το επόμενο βήμα. **Καμία αλλαγή UI.**

## Αλλαγή

| Αρχείο | Αλλαγή | Γραμμές |
|---|---|---|
| `lib/core/constants/app_constants.dart` | `lastBackupExportKey = 'last_backup_export'` (SPoT key SharedPreferences) | 322 |
| `lib/data/repositories/settings_repository.dart` | `readLastBackupExport()` / `saveLastBackupExport(DateTime)` στο interface | 63 |
| `lib/data/repositories/settings_repository_impl.dart` | Σύγχρονη ανάγνωση ISO-8601 (`DateTime.tryParse`, κενό/άκυρο → `null`) + αποθήκευση `toIso8601String()` | 270 |
| `lib/data/providers/settings_providers.dart` | `lastBackupExportProvider` (`NotifierProvider<LastBackupExportController, DateTime?>`)· `build` με catch → `null`· `markExported` ενημερώνει άμεσα το state και αποθηκεύει best-effort (ποτέ throw, `ref.mounted` guard) | 434 |
| `lib/presentation/settings/controllers/backup_restore_controller.dart` | Στο `exportBackup`, μετά από `saved == true`: `await markExported(DateTime.now())` πριν το log επιτυχίας· το `exportCatalog` μένει άθικτο (δεν μετρά ως αντίγραφο) | 241 |
| `test/data/providers/settings_providers_test.dart` | `FailingRepository` +2 overrides (read/save fail) | 172 |
| `test/presentation/settings/controllers/backup_restore_controller_test.dart` | `setUp` με `SharedPreferences` override· success: έλεγχος state + persisted repo· cancel: null· νέα tests: ακύρωση μετά από επιτυχημένη κρατά την προηγούμενη, αποτυχία save δεν ρίχνει το export, catalog δεν αλλάζει/δεν γράφει ημερομηνία | 428 |
| `test/data/providers/last_backup_export_test.dart` | Νέο (κανόνας 4): χωρίς τιμή → null, άκυρη → null, `markExported` → state + prefs + νέο container, read failure → null + log, save failure → state μένει + ποτέ throw + log | 116 |

## Τι δεν άλλαξε

UI/widgets, `exportCatalog`, `BackupService`, DB/schema, `_FailingChartRepository`
(καλύπτεται από `noSuchMethod`), `DESIGN.md`, `error_list.md` (#4 παραμένει
ανοιχτό μέχρι το 3β).

## Επαλήθευση (02-01-2027)

| Έλεγχος | Αποτέλεσμα |
|---|---|
| `flutter analyze --no-pub` | **No issues found!** (6.6s) |
| targeted tests (last_backup_export, settings_providers, backup_restore_controller, home_chart_config_controller) | **44/44** All tests passed! (`--timeout 60s`) |
| full `flutter test --no-pub --timeout 60s` | **1692/1692** ✓ (All tests passed! · +8 νέα από 1684) |

## Device test (POCO X3 · `9593c01e` · 02-01-2027)

- Release build: `flutter build apk --release --no-pub` → `app-release.apk`
  (68.9MB), `adb install -r` πάνω στην υπάρχουσα εγκατάσταση (backup αρχικού
  APK `original-base.apk` πριν το install-over).
- **Εξαγωγή αντιγράφου**: Ρυθμίσεις → scroll → «Αντίγραφα ασφαλείας» →
  «Εξαγωγή αντιγράφου» → system picker «Λήψεις» με προτεινόμενο όνομα
  `times_backup_20270102_115511.sqlite` → «ΑΠΟΘΗΚΕΥΣΗ» → επιστροφή στην app
  χωρίς σφάλμα· το αρχείο γράφτηκε στο `/sdcard/Download` (94.208 bytes,
  header `SQLite format 3`) ✓.
- **Ακύρωση picker μετά από επιτυχημένη εξαγωγή**: δεύτερο tap «Εξαγωγή
  αντιγράφου» → back → επιστροφή στην app χωρίς νέο αρχείο και χωρίς σφάλμα ✓.
- Σημείωση: η άμεση επιθεώρηση του `shared_prefs` στη συσκευή δεν είναι
  εφικτή (release `not debuggable`, `allowBackup=false`) — η αποθήκευση/
  ανάγνωση της ημερομηνίας καλύπτεται από τα unit/integration tests
  (`last_backup_export_test.dart` 5/5 + `backup_restore_controller_test.dart`).
- logcat: κανένα `FATAL`/`E/flutter`/ANR για το `com.app.times` ✓.
- **Καθαρισμός/επαναφορά**: αφαίρεση `/sdcard/Download/times_backup_20270102_115511.sqlite`,
  force-stop + `pm clear com.app.times` + επανεγκατάσταση αρχικού APK
  (`original-base.apk`) → κενή αρχική κατάσταση («Δεν υπάρχουν καταχωρημένες
  τιμές για αυτή την περίοδο») ✓· ρυθμίσεις συσκευής αμετάβλητες
  (`auto_time=1`, `auto_time_zone=1`, `Europe/Athens`, `font_scale=1.0`,
  night yes, rotation 1/0) ✓· διαγραφή τοπικού `device test/` ✓· επιστροφή
  στον launcher ✓.

## Backups

- `backups/2027-01-02_last_backup_export/` — 7 modified αρχεία κώδικα/tests + `oldsessions.md` πριν τα edits.
- `backups/2027-01-02_last_backup_export_device/` — docs πριν το device test.
