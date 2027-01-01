# Κεφ. 95 — Πίτες v6: ποσοστά συμμετοχής, παλέτα 10+ουδέτερο, fit γεωμετρίας (01-01-2027)

> Υλοποίηση της εγκεκριμένης πρότασης v6 (πλήρης — §3.1–3.9, §4–7) μετά την
> migration `material_ui` (Κεφ. 94). Καμία αλλαγή σε SQL/DAO/providers/
> chart_helpers/μοντέλα — μόνο παρουσίαση (SPoT + widgets + tests).

## Τι έγινε

- **Παλέτα (§3.1, D5=Α)**: `AppColors.pieSliceColors`/`pieSliceColorsDark` 8 → **10**
  διακριτά χρώματα (νέα: `#AD1457`/`#F48FB1`, `#F9A825`/`#FFE082`), teal πρώτο,
  καμία επικάλυψη light/dark. Ουδέτερα «Λοιπά»: `pieOthersSliceColor`
  (`#616161`) / `pieOthersSliceColorDark` (`#BDBDBD`) — διαφορετικά από τα 10
  και μεταξύ τους. Νέος resolver `AppColors.pieSliceColor(Brightness, index,
  {isOthers})` (μόνο `dart:ui` — κανένα Flutter import· modulo αμυντικά).
  Κανόνας «Λοιπά»: τελευταία φέτα με label `AppStrings.othersSliceLabel`.
- **Γεωμετρία (§3.2, D4=Α)**: `Pie3dPainter.layoutOf(size, depthRatio, tiltRatio)`
  (`@visibleForTesting`, pure) — `rx = min(width·0.92/2,
  (height·0.96 − depth)/(2·tilt))`, `ry = rx·tilt`, κέντρα
  `topCenter=(w/2, (h−depth)/2)`, `bottomCenter=(w/2, +depth)`· `null` σε
  μη θετικές διαστάσεις/κλίση. Στο `paint`: `canvas.save()` +
  `clipRect(Offset.zero & size)` + `restore()` ως ασφαλιστικό όριο. Νέες
  SPoT σταθερές: `pieHorizontalFitRatio=0.92`, `pieVerticalFitRatio=0.96`
  (μεταφέρθηκε το magic 0.92). `pieChartHeight`/`pieFallbackMaxWidth`/
  textScale > 1.5 όρια αμετάβλητα.
- **Ποσοστά (§3.3, D2=Α)**: νέο `lib/presentation/shared/percent_formatter.dart`
  (καθαρό Dart, μόνο `AppConstants`): `PercentFormatter.formatShare(num part,
  num total)` με `AppConstants.percentDecimalDigits = 1`. Σύμβαση: κόμμα,
  `0,0%` για μη-θετικό/μη-πεπερασμένο, `<0,1%` για θετικό που στρογγυλεύει
  σε 0 δέκατο, `100,0%` για `part == total`, clamp `100,0%` για `part > total`,
  cap `99,9%` για `part < total` που στρογγυλεύει σε 100,0%. Στρογγύλευση με
  `round()` (ίδιο σκεπτικό με `ItemTrendChart.changeOf`) — χωρίς τεχνητή
  διόρθωση τελευταίας φέτας (το άθροισμα μπορεί να μη βγάζει ακριβώς 100%).
  Εφαρμογή ως 2η γραμμή (`bodySmall` / `onSurfaceVariant`, δεξιά) κάτω από το
  ποσό σε 4 σημεία: legend πίτας €, legend πίτας ποσότητας, `ChartFallbackTable`,
  `_QtyFallbackTable`. Το ποσό μένει ξεχωριστό `Text` (τα exact `find.text`
  tests δεν σπάνε)· η γραμμή «Σύνολο» χωρίς ποσοστό.
- **Fallback tables (§3.4, D3=Α)**: και οι δύο πίνακες παίρνουν χρωματική
  κουκκίδα (`spacingM` κύκλος) πριν το label + Flexible δεξιά στήλη με ποσό
  (`titleSmall`, ellipsis, end) και από κάτω ποσοστό. Γραμμή «Σύνολο» ως έχει.
- **Repaint (§3.5)**: `Pie3dPainter.shouldRepaint` χρησιμοποιεί `listEquals`
  (foundation) για `fractions` και `colors` ώστε νέες λίστες ίδιου περιεχομένου
  να μην προκαλούν repaint· μένουν οι συγκρίσεις `depthRatio`/`tiltRatio`.
- **Βάση 3D / API (§3.6)**: καμία αλλαγή API· βάση `darken(colors.first, 0.25)`
  παραμένει teal (πρώτη θέση παλέτας)· `colors[i % colors.length]` στον painter
  μένει αμυντικό· αφαιρέθηκε το `Pie3dChart.sliceColors` (δεν το ανέφερε test).
- **Σειρά «Λοιπά» (§3.7, D1=Α)**: καμία αλλαγή — `chart_helpers.dart`/providers
  ανέπαφα, το «Λοιπά» παραμένει τελευταίο.
- **Debug (§3.8)**: **εκτός** (συμφωνία ελάχιστου scope — με 10+1 θέσεις πρακτικά
  αδύνατο να ξεπεραστεί).
- **Τι δεν άλλαξε (§3.9)**: SQL/DAOs/providers/`ChartQuery`/typedefs/HomePage/
  cards/selectors, `AppTheme`/`ColorScheme`, `AppStrings`, `pieFallbackMaxWidth`,
  `pieChartHeight`, `ItemTrendChart`, `AnnualPurchasesChart`· κανένα νέο package,
  κανένα golden test, καμία αλλαγή σε `DESIGN.md`/`AGENTS.md`/`pubspec.*`.

## Αρχεία (όλα < 500 γραμμές)

| Αρχείο | Αλλαγή | Γραμμές |
|---|---|---|
| `lib/core/theme/app_colors.dart` | 10 light/dark + ουδέτερα + resolver | 60 |
| `lib/core/constants/app_constants.dart` | `percentDecimalDigits`, `pieHorizontalFitRatio`, `pieVerticalFitRatio` | 251 |
| `lib/presentation/shared/percent_formatter.dart` | Νέο pure Dart helper | 40 |
| `lib/presentation/home/widgets/pie_3d_chart.dart` | layout/clip/listEquals, per-slice colors, legend % | 311 |
| `lib/presentation/home/widgets/qty_pie_chart.dart` | `AppColors`, legend %, dot+% fallback | 283 |
| `lib/presentation/home/widgets/chart_fallback_table.dart` | dot + % + Flexible δεξιά στήλη | 118 |
| `test/presentation/shared/percent_formatter_test.dart` | Νέο unit test | 58 |
| `test/core/theme/app_colors_test.dart` | 10+ουδέτερα/resolver/capacity | 91 |
| `test/core/constants/app_constants_test.dart` | νέες σταθερές + invariants | 286 |
| `test/presentation/home/widgets/pie_3d_chart_test.dart` | geometry/repaint/9-11 φέτες/% | 354 |
| `test/presentation/home/widgets/qty_pie_chart_test.dart` | %/dot/11 φέτες/dark | 174 |
| `test/presentation/home/widgets/chart_fallback_table_test.dart` | %/dot/ουδέτερο/dark | 124 |
| `test/presentation/home/widgets/top_items_card_test.dart` | έλεγχοι % (€/qty) | 219 |

## Επαλήθευση

| Έλεγχος | Αποτέλεσμα |
|---|---|
| `flutter analyze --no-pub` | **No issues found!** (0/0/0 — baseline ήδη 0 μετά Κεφ. 94) |
| targeted tests (7 αρχεία) | **113/113** All tests passed! (`--timeout 60s`) |
| `flutter test --no-pub --timeout 60s` | **1666/1666** All tests passed! (+27 νέα από 1639) |

- Τα 4 υπάρχοντα `Pie3dPainter` constructor calls έμειναν ίδια· exact `find.text`
  ποσών (`2,5 κιλ`, `4,98 €`) διατηρήθηκαν· total row χωρίς `%`.
- **Device test (POCO X3 `9593c01e`, Android 12, release APK, 01-01-2027) ✓**:
  εγκατάσταση over της 1.0.0 (ίδιο keystore SHA-256 `bdd580d7…`, διατήρηση
  `firstInstallTime`), δημιουργία 4 ειδών/1 απόδειξης μέσω UI (ItemA-D,
  TestSup) → έλεγχοι:
  - 4 πίτες Αρχικής με `100,0%` (χωρίς `%` στη γραμμή «Σύνολο») ·
  - Top-10 €: `85,5%`/`8,6%`/`4,7%`/`1,2%` · Top-10 Κιλ: `52,6%`/`21,1%`/
    `15,8%`/`10,5%` (ποσά/ποσοστά ως ξεχωριστά nodes) ·
  - παλέτα: dark mode `#4DB6AC/#64B5F6/#FFB74D/#CE93D8` και light mode
    `#00897B/#1565C0/#EF6C00/#6A1B9A` σε pixel analysis (ίδια γεωμετρία πίτας,
    εντός canvas) — live εναλλαγή `cmd uimode night` ·
  - `font_scale 2.0` → fallback tables με dot + ποσοστά + σύνολο χωρίς `%`
    (χωρίς overflow/exception) · landscape 2400×1080 χωρίς σφάλματα ·
  - logcat: 0 Flutter errors/overflows (μόνο γνωστά MIUI `libmigui.so`) ·
  - επαναφορά: `font_scale 1.0`, rotation 1/0, night yes, `pm clear` +
    επανεγκατάσταση αρχικού APK (empty state όπως αρχικά), διαγραφή
    `device test/` και `/sdcard` προσωρινών.

## Backups / Docs

- `backups/2027-01-01_pie_percent/` — 12 αρχεία (flattened names: `lib__...`,
  `test__...`, `oldsessions.md`).
- `backups/2027-01-01_pie_percent_device/` — αντίγραφα docs πριν το
  κλείσιμο/ενημέρωση device test (3 αρχεία).
- νέο κεφάλαιο `oldsessions/2027-01-01_pie_percent.md` + γραμμή #95/σύνοψη στο
  `oldsessions.md`. `DESIGN.md`: αμετάβλητο (καμία αρχιτεκτονική αλλαγή).
  `error_list.md`: δεν δημιουργήθηκε/δεν γράφτηκε.

## Σημειώσεις / Ρίσκα

- **R1**: «Λοιπά» = τελευταία φέτα + label· υπαρκτή κατηγορία με όνομα «Λοιπά»
  στην τελευταία θέση θα πάρει ουδέτερο χρώμα (μόνο χρώμα, όχι δεδομένα).
- **R2**: το legend με 2 γραμμές ανά φέτα ψηλώνει φυσικά (η κάρτα είναι σε
  `ListView` — όχι fixed ύψος)· ελέγχθηκε με 320/800/1200 + 2x χωρίς overflow.
- **R3**: τα εμφανιζόμενα ποσοστά μπορεί να αθροίζουν 99,9%/100,1% (αποδεκτό).
- **R4**: `flutter_localizations` παραμένει στο pubspec (transitive χρήση).
- **R5**: προϋπάρχουσες αλλαγές `AGENTS.md`/`pubspec.lock` δεν αγγίχτηκαν.
