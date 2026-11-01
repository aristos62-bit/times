# Κεφ. 93 — 7ο γράφημα «Ετήσια πορεία αγορών ανά μήνα» + 3D/scroll + reset fix (31-10 → 01-11-2026)

> Νέα κάρτα στην Κεντρική (12 μήνες τρέχοντος έτους, φίλτρα, 3D καμπύλη με
> οριζόντιο scroll) + διόρθωση του «Καθαρισμός φίλτρων» που άφηνε κείμενο
> στα dropdowns.

## Τι υλοποιήθηκε

- **Data layer**: νέο read-only `PurchaseTotalsDao.watchMonthlyPurchases`
  (`SUM(line_total_cents) GROUP BY month`, joins receipts → receipt_lines →
  items → item_groups → sub_categories, φίλτρα `null`=όλα) · `readsFrom` σε
  όλους τους πίνακες (live watch) · `strftime('%m', r.date, 'unixepoch',
  'localtime')` (Drift 2.35: DateTime = unix seconds). Repo `watchMonthlyPurchases`
  + `AnnualPurchasesQuery`/`MonthlyPurchaseTotal` (`chart_totals.dart`).
- **Domain**: `toMonthlySeries` (σπάνια SQL λίστα → 12 σημεία, κενά = 0),
  `hasAnyPurchase`, `annualTotalCents` (exact int) στο `chart_helpers`.
- **Providers**: `annualPurchasesSeriesProvider` (`autoDispose.family` ανά
  query) · `annualSubCategoryOptionsProvider`/`annualItemGroupOptionsProvider`
  (nullable parent = αναζήτηση σε όλα) · `annualPurchasesFilterProvider`
  (plain Notifier, 4 nullable ids, μόνο μνήμης — καμία persistence).
- **UI**: `AnnualPurchasesCard` (τίτλος + σταθερός υπότιτλος έτους + φίλτρα +
  states + σύνολο έτους) · `AnnualPurchasesFilterBar` (4
  `SearchableDropdownField` σε αλυσίδα, γονέας μηδενίζει παιδιά) ·
  `AnnualPurchasesChart` (custom painter) · 7η γραμμή στην «Προσαρμογή Οθόνης»
  (default order 5, η «Πορεία τιμής» πάει 6η) · migration 6→7 keys στο
  `SettingsRepositoryImpl`.

## Ανασχεδιασμός γραφήματος (01-11-2026)

- Μεγαλύτερες αποστάσεις μηνών (`annualPurchasesMonthSpacing` 96px) +
  **οριζόντιο scroll** μέσα στην κάρτα (`SingleChildScrollView` +
  διακριτικό `Scrollbar`) — το γράφημα ΔΕΝ συμπιέζεται σε στενές οθόνες.
- Ποσά ΠΑΝΤΑ οριζόντια: διάστημα = max(96, πλάτος μεγαλύτερης ετικέτας + 8)
  και ακραίο περιθώριο «μισή ετικέτα» → καμία επικάλυψη/κόψιμο, καμία
  περιστροφή (αποσύρθηκε η παλιά απόφαση «κάθετα»).
- 3D + καμπύλη: Catmull-Rom → cubic Bézier (clamp στο plot), gradient κάτω
  από τη γραμμή, σκουρότερη «πλάκα» βάθους +8px, 3D βάση dots (reuse
  `Pie3dPainter.darken` — μόνο `ColorScheme`).
- **Καταργήθηκε ο πίνακας fallback** των 12 γραμμών (απόφαση χρήστη) — το
  γράφημα είναι παντού γράφημα.
- Αφαιρέθηκαν: `useVerticalLabels`, `annualPurchasesLabelGutterTop*`.

## Διόρθωση reset (bug report 01-11-2026)

- **Αιτία**: το `SearchableDropdownField` κρατά δικό του
  `TextEditingController` και καθαρίζει μόνο με αλλαγή `key`. Με επιλογή
  μόνο Τμήματος το key ήταν `annual-group-null-null` και μετά το reset πάλι
  `annual-group-null-null` (η Κατηγορία δεν είχε key) → ίδιο State, το κείμενο
  έμενε ενώ το state είχε καθαρίσει.
- **Λύση**: `_epoch` στο State της μπάρας, αυξητό ΜΟΝΟ σε μετάβαση μη-άδειο →
  άδειο (`ref.listen`), σε όλα τα keys· επιμέρους αλλαγές δεν το αγγίζουν.
  Καμία αλλαγή στο Freezed state/query.
- Επιβεβαιώθηκε με test ροής σε πραγματική in-memory DB ότι μετά το reset το
  γράφημα επιστρέφει στο πλήρες έτος (το «δεν καθαρίζει» ήταν λάθος report).

## Tests

- `purchase_totals_dao_test` (SQL/φίλτρα/μήνες) · `annual_purchases_providers_test`
  · `annual_purchases_filter_controller_test` · `annual_purchases_chart_test`
  (bezierControls/smoothPath, scroll 320, no-scroll 1600, textScaler 2x,
  dark, semantics, κενά) · `annual_purchases_card_test` (states, query, reset
  epoch ×4) · `annual_purchases_reset_flow_test` (real DB: φίλτρο → reset →
  πλήρες έτος).
- Full suite: **1638/1638** ✓ · `flutter analyze`: No issues.
- Fix σε `home_chart_config_controller_test` (παλιό order 5 της «Πορείας» → 6).

## Backups / Docs

- `backups/2026-10-31_annual_purchases/` (νέα αρχεία πριν το wiring)
- `backups/2026-11-01_annual_chart_3d/` (chart rewrite)
- `backups/2026-11-01_filter_reset/` (reset fix)
- `backups/2026-11-01_docs/` (DESIGN.md + oldsessions.md πριν την ενημέρωση)
- DESIGN.md: §2.1 (7 γραφήματα, file tree, providers, states, scroll-αντί-fallback)
  · §2.4.1 (reset epoch) · §3 (`PurchaseTotalsDao` + strftime localtime) ·
  §4 Φάση 5 βήμα 7.
