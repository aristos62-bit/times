# Κεφ. 98 — ItemEditDialog: υποχρεωτικές επιλογές με inline σφάλματα (01-01-2027)

> Σιωπηλή μη-αποθήκευση κατά αλλαγή/απώλεια Κατηγορίας/Υποκατηγορίας/Τμήματος:
> D1=Α (Αποθήκευση πάντα ενεργή + inline σφάλμα στο πάτημα), D2=Α (επανεπιλογή
> ίδιας τιμής = no-op, κρατά παιδιά), D3=Α (`onCleared` → lost flags αντί null).

## Πρόβλημα

- Το `_submit` επέστρεφε σιωπηλά όταν `_itemGroup == null` (χωρίς μήνυμα/pop).
- `SearchableDropdownField`: πληκτρολόγηση πάνω σε προεπιλεγμένο label
  μηδενίζει το εσωτερικό `_selectedLabel` (`onCleared` doc), αλλά το state του
  dialog έμενε παλιό → πιθανή σιωπηλή αποθήκευση παλιού `itemGroupId` ενώ το
  πεδίο έδειχνε άλλο κείμενο (ίδια κλάση με Κεφ. 19).
- Τα 3 dropdowns δεν είχαν `onChanged` (καθάρισμα inline μηνύματος) ούτε
  `onCleared` (απώλεια επιλογής).

## Απόφαση (v5, εγκεκριμένη)

- **D1=Α**: «Αποθήκευση» πάντα ενεργή· στο πάτημα υπολογίζονται όλα τα σφάλματα
  (όνομα/κατηγορία/υποκατηγορία/τμήμα) σε ένα `setState`· οποιοδήποτε non-null
  → inline σφάλμα, χωρίς pop, + `AppLogger.info(LogTag.ui, ...)` (release σιωπηλό
  μέσω `DebugConfig`).
- **D2=Α**: επανεπιλογή ίδιας Κατηγορίας/Υποκατηγορίας = no-op (κρατά παιδιά)·
  αλλαγή = καθαρισμός παιδιών + flags/errors τους.
- **D3=Α**: `onCleared` θέτει `_categoryLost`/`_subCategoryLost`/`_itemGroupLost`
  (ΔΕΝ μηδενίζει το entity → τα παιδικά dropdowns μένουν ορατά όσο πληκτρολογεί)·
  `onSelected` καθαρίζει το flag· `_submit` απορρίπτει με required μήνυμα.
- **F1**: `onChanged` σε Κατηγορία/Υποκατηγορία/Τμήμα καθαρίζει το αντίστοιχο
  inline σφάλμα (υπάρχον API/doc `searchable_dropdown_field.dart:153-159`).
- **F3**: τοπικός helper `_fieldError` (ίδιο σχήμα με `_stepError`: `Padding(top:
  spacingS)` + `Semantics(liveRegion: true)` + `bodySmall` + `colorScheme.error`)
  — χωρίς αλλαγή σε shared widget/`SearchableDropdownField`.
- **F6**: το ξεπερασμένο σχόλιο `item_list_editor_test.dart:76-79` καταχωρήθηκε
  στο νέο `error_list.md` (Ανοιχτό #1) — δεν διορθώθηκε εδώ.

## Αλλαγές

| Αρχείο | Αλλαγή | Γραμμές |
|---|---|---|
| `lib/core/constants/app_errors.dart` | +3 SPoT: `categoryRequired`, `subCategoryRequired`, `itemGroupRequired` | 123 |
| `lib/presentation/settings/widgets/item_edit_dialog.dart` | lost flags + 3 error states + `_fieldError` + `onCleared`/`onChanged`/`onSelected` (D2) + `_submit` inline + log + imports | 388 |
| `test/core/constants/app_errors_test.dart` | +3 individual tests + 3 entries στη `_allConstStrings` | 162 |
| `test/presentation/settings/widgets/item_edit_dialog_test.dart` | seed +κατηγορία/υποκατηγορία, helper `dropdownField<T>()`, +6 tests | 467 |
| `error_list.md` | Νέο: F6 ξεπερασμένο σχόλιο | — |
| `oldsessions.md` | TOC row #98 + σύνοψη | — |

## Τι δεν άλλαξε

`SearchableDropdownField`, providers, `item_management_controller`,
`item_list_editor`, record contract, tree editor, DB, `DESIGN.md`, `README.md`,
`pubspec.*`. Καμία αλλαγή αρχιτεκτονικής (fix/UX → μόνο `oldsessions.md`).

## Επαλήθευση

| Έλεγχος | Αποτέλεσμα |
|---|---|
| `flutter analyze --no-pub` | **No issues found!** |
| targeted (`app_errors_test` + `item_edit_dialog_test`) | **41/41** ✓ (`--timeout 60s`) |
| `flutter test --no-pub --timeout 60s` | **1674/1675** — 1 προϋπάρχον time-of-day flake (`today_provider_test.dart:43-52`: `DateTime.now().add(2h)` διασχίζει μεσάνυχτα, ώρα εκτέλεσης 22:53) — άσχετο με την αλλαγή |

## Device test (POCO X3)

- Εκτελείται αμέσως μετά το commit/push (release APK, install-over).

## Backups

- `backups/2027-01-01_item_edit_validation/` — 4 αρχεία (flattened names).
- `backups/2027-01-01_item_edit_validation_docs/` — `oldsessions.md` πριν το κλείσιμο.
