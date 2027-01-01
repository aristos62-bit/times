# Κεφ. 96 — Docs alignment: README/DESIGN/oldsessions/archive (01-01-2027)

> Έλεγχος και ευθυγράμμιση **μόνο Docs** με την τρέχουσα κατάσταση (μετά
> Κεφ. 94/95). Καμία αλλαγή σε κώδικα/tests/pubspec. Ιστορικά κεφάλαια
> read-only — διορθώσεις μόνο μέσω `CORRECTION`.

## Τι ενημερώθηκε

- **`README.md`**: 5 πίτες (4 ομαδικές + Top-10) + πορεία τιμής + ετήσια
  πορεία αγορών + ποσοστά συμμετοχής · `local_auth`/βιομετρικά (αντί «καμία
  άδεια συσκευής») · `material_ui`/Flutter 3.50.3 · web εκτός υποστήριξης ·
  `--timeout 60s` · σουίτα **1666/1666**.
- **`DESIGN.md`**: §0 Web εκτός υποστήριξης (`dart:ffi`/sqlite3) · §1.5
  εξαίρεση SPoT παλέτας πιτών · §2.1 `layoutOf`/fit ratios 0.92/0.96 + clip +
  `listEquals`, `PercentFormatter.formatShare` (`<0,1%`, cap `99,9%`, clamp
  `100,0%`), παλέτα 10+ουδέτερο + `pieSliceColor`, ενημέρωση περιγραφών
  `pie_3d_chart`/`chart_fallback_table` · §2.4 γραμμή `PercentFormatter` ·
  §4 Φάση 0 `material_ui` · §4 Φάση 5 defaults **7-ορατά/Μήνας/1-2-3-4-5-6-7**.
- **`oldsessions.md`** (μόνο TOC/σύνοψη): #79 «ΥΠΟ ΕΠΑΛΗΘΕΥΣΗ WORKFLOW» →
  «ΟΛΟΚΛΗΡΩΘΗΚΕ (workflow ✓ run #119)» (GitHub API: run #119 success) ·
  #67 «ΥΠΟ ΔΟΚΙΜΗ ΣΥΣΚΕΥΗΣ» → «ΑΝΟΙΧΤΟ (Β6 συσκευή)» · γρ. «Φάση που
  βρισκόμαστε: Φάση 4» → τρέχουσα φάση (Φάση 5 ολοκληρωμένη, επόμενο Φάση 6)
  με το παλιό ως ιστορικό σημείωμα · #94 TOC status «Κλειστό» · νέα γραμμή
  #96.
- **`supermarket_categories_v2.md`**: banner «Ιστορικό αρχείο — ισχύει το
  `supermarket_categories_v3.md`».
- `new_material_fix.md`: χωρίς αλλαγή (γενικός οδηγός από ξένα projects).

## CORRECTION

- **→ Κεφ. 94 / `2027-01-01_material_ui.md` «Ανοιχτά: smoke συσκευής
  εκκρεμεί»**: καλύφθηκε baseline smoke μέσω του device test του Κεφ. 95
  (launch, πλοήγηση, πίτες dark/light, font scale, landscape, logcat). Τα
  date picker/tooltips δεν ελέγχθηκαν μεμονωμένα ρητά.
- **→ Κεφ. 68 (`2026-09-30_catalog_export.md`)**: έχει ίδιο αριθμό 68 με το
  `2026-09-30_migration_scaffold.md` και **δεν είναι στο TOC** (το summary
  έδειχνε κατά λάθος row #68). Δεν έγινε renumbering του ιστορικού.

## Backups / Έλεγχος

- `backups/2027-01-01_docs_align/` — `README.md`, `DESIGN.md`, `oldsessions.md`,
  `supermarket_categories_v2.md`.
- Μόνο docs στο commit · UTF-8 no BOM · κανένα αρχείο κώδικα/tests/pubspec.
