# Κεφ. 110 — #10: Αφαίρεση web — εκτός υποστήριξης (02-01-2027)

> Εκκρεμότητα #10 (`error_list.md`): το `web/` υπήρχε στο repo αλλά η
> εφαρμογή δεν χτίζεται για web (`dart:io` στο `backup_service.dart`,
> `sqlite3` FFI). Αφαίρεση `web/` + ρυθμίσεων web + δήλωση ότι δεν
> υποστηρίζεται. Καμία αλλαγή σε Dart κώδικα/tests.

## Τι άλλαξε

- **`web/`**: `git rm -r web` — διαγράφηκαν 7 αρχεία (`index.html`,
  `manifest.json`, `favicon.png`, `icons/Icon-*` ×4). Αντίγραφο στο backup.
- **`pubspec.yaml`**: αφαιρέθηκε το block `web:` (`generate: true`,
  `image_path`) από το `flutter_launcher_icons`. Το `flutter_native_splash`
  δεν είχε web ρυθμίσεις (μόνο `color` + `android_12`).
- **`README.md`**: σύντομη δήλωση για χρήστες — «Λειτουργεί σε Android και
  Windows (desktop) — δεν υποστηρίζεται έκδοση web.»
- **`DESIGN.md` §0**: γραμμή «Πλατφόρμα» → Android, iOS, Windows (desktop)
  · **Web εκτός υποστήριξης** (`dart:io`, `sqlite3` FFI) (αντί «Web
  (προαιρετικά αργότερα)»).
- **`error_list.md`**: #10 μετακινήθηκε στα Κλειστά (Ανοιχτά: #7, #9).
- **`oldsessions.md`**: γραμμή TOC #110 + σύνοψη.

## Έλεγχοι

- `flutter analyze --no-pub`: **No issues found**.
- Καμία αλλαγή σε Dart κώδικα/tests — το τελευταίο full run παραμένει
  **1759/1759** (Κεφ. 107).
- `git ls-files web` → 0 · `Test-Path web` → False.
- `git ls-files backups` → 0 (από Κεφ. 109) · `backups/` ignored.
- Μόνο config/docs στο commit · UTF-8 no BOM.

## Backups

- `backups/2027-01-02_remove_web/` — `web/` (πλήρες αντίγραφο),
  `pubspec.yaml`, `README.md`, `DESIGN.md`, `oldsessions.md`, `error_list.md`
  (πριν τις αλλαγές — τοπικά, ignored).
