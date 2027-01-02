# Κεφ. 109 — #6: `backups/` εκτός git (02-01-2027)

> Εκκρεμότητα #6 (`error_list.md`): ο φάκελος `backups/` (τοπικά αντίγραφα
> ασφαλείας ανά βήμα) ήταν tracked στο git (~1477 αρχεία, ≈21 MB στο δίσκο).
> Αφαίρεση από το index + `.gitignore` — **τα τοπικά αρχεία μένουν** και τα
> παλιά commits διατηρούν ό,τι είχε μπει. Καμία αλλαγή σε κώδικα/tests.

## Τι άλλαξε

- **`.gitignore`**: νέα καταχώρηση `backups/` (σχόλιο: μένει μόνο τοπικά,
  δεν δεσμεύεται στο git — 02-01-2027, `error_list.md` #6). Το `.gitignore`
  είχε ήδη `*.db`/`.jks`/`key.properties` (αμετάβλητα).
- **`git rm -r --cached backups`**: αφαιρέθηκαν **1477** tracked αρχεία του
  `backups/` από το index — κανένα δεν διαγράφηκε από τον δίσκο.
- **Έλεγχοι**:
  - `git ls-files backups` → 0.
  - `Test-Path backups` → True · 1480 τοπικά αρχεία (1477 παλιά + 3 νέα
    backups του παρόντος βήματος, πλέον ignored).
  - `git status`: μόνο τα αναμενόμενα deletions + ` M .gitignore`.
- **`error_list.md`**: #6 μετακινήθηκε στα Κλειστά (απόφαση χρήστη
  02-01-2027) — Ανοιχτά πλέον: #7, #9, #10.
- **`oldsessions.md`**: γραμμή TOC #109 + σύνοψη.

## Tests / Έλεγχοι

- Καμία αλλαγή σε κώδικα/tests/pubspec — το τελευταίο full run παραμένει
  **1759/1759** (Κεφ. 107) και το `flutter analyze` καθαρό.

## Backups

- `backups/2027-01-02_backups_untrack/` — `.gitignore`, `oldsessions.md`,
  `error_list.md` (πριν τα edits). Ο φάκελος `backups/` δεν είναι πλέον
  tracked (ignored από το commit αυτού του βήματος).
