# Λίστα εκκρεμοτήτων / βελτιώσεων (error_list)

> Ενημερώνεται **ΜΟΝΟ** με απόφαση του χρήστη (`AGENTS.md` κανόνας 9).
> Κάθε εγγραφή έχει θέση, θέμα και κατάσταση (Ανοιχτό / Κλειστό + ημερομηνία).

## Ανοιχτά

| # | Ημερομηνία | Θέση | Θέμα | Κατάσταση |
|---|---|---|---|---|
| 3 | 02-01-2027 | `lib/presentation/price_entry/controllers/receipt_form_controller.dart:36` | **[Υψηλή]** Η ημερομηνία της φόρμας ορίζεται μία φορά στο `build()` (`DateTime.now()`). Αν η εφαρμογή μείνει ανοιχτή και περάσουν τα μεσάνυχτα, η νέα απόδειξη παίρνει τη χθεσινή ημερομηνία. Πρόταση: `ref.listen(todayProvider)` όσο η φόρμα είναι «καθαρή» (χωρίς drafts, όχι edit mode, χωρίς προμηθευτή, ημερομηνία αμετάβλητη από τον χρήστη) → ενημέρωση στη νέα ημέρα. | Ανοιχτό |
| 4 | 02-01-2027 | `lib/domain/services/backup_service.dart` + Ρυθμίσεις | **[Μεσαία]** Τα auto-backups μένουν μέσα στη συσκευή (`allowBackup="false"`): απεγκατάσταση ή χαμένο κινητό = απώλεια όλων. Δεν υπάρχει καταγραφή τελευταίας εξαγωγής ούτε υπενθύμιση. Πρόταση: timestamp τελευταίας εξαγωγής (SharedPreferences) + υπενθύμιση «τελευταίο αντίγραφο πριν Χ ημέρες» στις Ρυθμίσεις/Αρχική. **Απόφαση χρήστη 02-01-2027: Χ = 14 ημέρες.** | Ανοιχτό |
| 5 | 02-01-2027 | `lib/presentation/price_entry/price_entry_page.dart:129` / `app_router.dart:34` | **[Μεσαία — θέλει δοκιμή συσκευής]** Με γραμμές στο καλάθι, αλλαγή tab στην Αρχική και system back πιθανόν κλείνει την εφαρμογή χωρίς προειδοποίηση (το `PopScope` είναι μόνο στη σελίδα PriceEntry· σε άλλη branch το root back βγαίνει). Το καλάθι χάνεται και σε τερματισμό της εφαρμογής από το Android (δεν υπάρχει αποθήκευση προσχεδίου — μόνο μνήμη). Πρόταση: πρώτα δοκιμή στο POCO X3· μετά απόφαση για προσχέδιο (πιθανή αρχιτεκτονική αλλαγή → DESIGN). | Ανοιχτό |
| 6 | 02-01-2027 | `backups/` + `.gitignore` | **[Μεσαία]** 1.406 αρχεία του `backups/` είναι tracked στο git (≈21 MB στο δίσκο). Πρόταση: `git rm -r --cached backups` + προσθήκη `backups/` στο `.gitignore` — τα τοπικά αρχεία μένουν (τα παλιά commits συνεχίζουν να τα έχουν). | Ανοιχτό |
| 7 | 02-01-2027 | `lib/domain/services/backup_service.dart:100-113,152-176` + drift default | **[Χαμηλή–Μεσαία]** Σε Windows/Linux η βάση (και auto-backups/temp) αποθηκεύεται στα «Έγγραφα», που μπορεί να συγχρονίζονται με cloud (π.χ. OneDrive). Πρόταση: Application Support σε desktop με μία φορά μεταφορά του υπάρχοντος αρχείου· mobile μένει ως έχει (app-private). Tests migration. | Ανοιχτό |
| 8 | 02-01-2027 | `lib/presentation/price_entry/widgets/recent_receipts_list.dart:110` / `settings/widgets/receipts_management_editor.dart:103` | **[Χαμηλή]** Επανειλημμένο «επεξεργασία» στην ίδια απόδειξη χάνει τις αλλαγές χωρίς ερώτηση: ο έλεγχος drafts ισχύει μόνο όταν `editingId != summary.id`. Πρόταση: επιβεβαίωση και όταν `editingId == summary.id` με αλλαγές στο καλάθι. | Ανοιχτό |
| 9 | 02-01-2027 | `statistics_export.dart` 598, `stream_providers.dart` 551, `category_tree_editor.dart` 517, `searchable_dropdown_field.dart` 501 | **[Χαμηλή]** Αρχεία > 500 γραμμών (κανόνας 7) — τα 3 πρώτα από την αξιολόγηση + το `searchable_dropdown_field.dart` (501, εκτός αξιολόγησης). **Απόφαση χρήστη 02-01-2027: τα παραγόμενα (`app_database.g.dart`, `*.freezed.dart`) ΔΕΝ υπόκεινται στον κανόνα των 500 γραμμών** (να καταγραφεί και στον κανόνα 7 του AGENTS.md). Πρόταση: split των 4 χειρόγραφων. | Ανοιχτό |
| 10 | 02-01-2027 | `web/`, `pubspec.yaml` | **[Χαμηλή]** Το `web/` υπάρχει στο repo αλλά η εφαρμογή δεν χτίζεται για web (`dart:io` στο `backup_service.dart`, `sqlite3` FFI). Πρόταση: αφαίρεση `web/` (+ web ρυθμίσεις launcher_icons/splash) και δήλωση ότι δεν υποστηρίζεται. | Ανοιχτό |

## Κλειστά

| # | Ημερομηνία | Θέση | Θέμα | Κατάσταση |
|---|---|---|---|---|
| 1 | 01-01-2027 | `test/presentation/settings/widgets/item_list_editor_test.dart:76-79` | Ξεπερασμένο σχόλιο: αναφέρει σύγκρουση `ValueKey(categoryId)`/`ValueKey(subCategoryId)` που δεν ισχύει πια — τα keys έχουν prefixes `sub_`/`group_` (`item_edit_dialog.dart` — Κεφ. 52). Πρόταση: διόρθωση/αφαίρεση του σχολίου. | Κλειστό (02-01-2027 — Κεφ. 100: αφαίρεση ξεπερασμένου σχολίου + dummy κατηγορίας `ΑΛΛΗ`) |
| 2 | 02-01-2027 | `lib/domain/services/backup_service.dart:238-251` | **[Υψηλή]** Επαναφορά παλιών αντιγράφων (v4) απορρίπτεται: ο έλεγχος `candidateVersion != _db.schemaVersion` δέχεται μόνο v5 (`app_database.dart:66`), οπότε ένα αντίγραφο v4 είναι άχρηστο όταν χρειαστεί. Το v4→v5 πρόσθεσε μόνο indexes (ίδιες στήλες), άρα το migration τρέχει κανονικά στο άνοιγμα μετά το replace. Πρόταση: αποδοχή εκδόσεων `v4..schemaVersion` + tests (v4 δεκτό, > v5/παλιότερο του v4 απορρίπτεται). | Κλειστό (02-01-2027 — Κεφ. 99: `minRestorableSchemaVersion = 4`, v4..current, tests) |
