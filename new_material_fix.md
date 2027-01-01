# new_material_fix.md — Material εκτός SDK: επαναχρησιμοποιήσιμη διόρθωση

> **Σκοπός:** οδηγίες βήμα-βήμα για να εφαρμοστεί η **ίδια, επαληθευμένη** διόρθωση
> (`package:flutter/material.dart` → `package:material_ui/material_ui.dart`) σε **κάθε**
> Flutter project, χωρίς να ξαναγίνεται η έρευνα από την αρχή.
>
> **Επαληθεύτηκε** σε **2 projects** (Flutter 3.50.1 / Dart 3.14.0):
> - `family_economy` (25/11/2026): 72 info → **0**, 251/251 tests, `apk`/`web`/`windows` ✅.
> - `super_note` (09/12/2026): **143 αρχεία**, 802/802 tests, `apk`/`windows` ✅, **device test** (POCO X3) ✅·
>   + vendored fork για `reorderable_grid` (§14) + Android Gradle 9.5 (§15).
> Ιστορικό: `oldsessions/35-session-32-material-ui-migration.md` · εύρημα E56 στο `error_list.md`.

---

## 1. Πότε χρειάζεται

Από τη **Flutter 3.47** το Material αποσπάστηκε από το SDK σε ξεχωριστό πακέτο.
Το `package:flutter/material.dart` είναι πλέον `@Deprecated` με μήνυμα:

```
'Use package:material_ui/material_ui.dart instead. This feature was deprecated after v3.47.0-0.0.pre.'
```

Ενδείξεις ότι ένα project το χρειάζεται:

- `flutter analyze` βγάζει **1 `info` (`deprecated_member_use`) ανά αρχείο** που κάνει import `package:flutter/material.dart`
- `+2 info` στο `main.dart` για `GlobalMaterialLocalizations.delegate` / `GlobalCupertinoLocalizations.delegate`
  (μήνυμα: *«Use GlobalMaterialLocalizations from package:material_ui/material_ui.dart instead»*)
- Το analyze επιστρέφει **exit code 1** και «βρόμικο» output, παρόλο που δεν υπάρχουν λάθη

> Δεν είναι bugs. Είναι migration σε νέο πακέτο — **καμία αλλαγή σε λογική/UI**.

---

## 2. Προαπαιτούμενα (έλεγχος πρώτα)

```powershell
flutter --version
```

| Απαίτηση | Ελάχιστο |
|---|---|
| Flutter | **≥ 3.47.0** |
| Dart | **≥ 3.13.0** |
| `material_ui` | `^1.13.0` (τελευταία επαληθευμένη· φέρνει transitive `cupertino_ui 1.1.8`) |

- Αν το project είναι σε **παλιότερη** Flutter: **μην** κάνεις αυτή τη migration — εκεί το `flutter/material.dart` δεν είναι deprecated. Πρώτα upgrade Flutter (βλ. δικό μας οδηγό: `oldsessions/31-session-28-flutter-350-upgrade-repair.md`).
- Αν το project έχει `environment: sdk: ...` που αποκλείει το 3.13+, ενημέρωσε το constraint **μόνο** αν το επιτρέπει η Flutter του project.
- Πάρε baseline: `flutter analyze` και κράτα πόσα info/ποια αρχεία (για σύγκριση στο τέλος).

---

## 3. Δοκιμή σε worktree (συνιστάται)

Ώστε να μη λερωθεί το working tree αν κάτι πάει στραβά:

```powershell
git worktree add ..\material_ui_trial -b material_ui_trial
cd ..\material_ui_trial
flutter pub get
# ... βήματα 4–8 εδώ ...
```

Αν βγει καθαρό → εφαρμογή στο κύριο project (ίδια βήματα) ή merge.
Καθαρισμός:

```powershell
cd ..
git worktree remove ..\material_ui_trial --force
git branch -D material_ui_trial
```

---

## 4. Backup (πριν από κάθε edit)

```powershell
$dst = "backups\$(Get-Date -Format yyyy-MM-dd)-material-ui"
New-Item -ItemType Directory -Force -Path $dst | Out-Null
Copy-Item pubspec.yaml, pubspec.lock, lib\main.dart $dst
```

> Κανόνας: ποτέ credentials/keys μέσα στο repo ή στο `backups/` — πάνε σε φάκελο εκτός repo.

---

## 5. Προσθήκη εξάρτησης

```powershell
flutter pub add material_ui
```

Ισοδύναμο χειροκίνητο (αν θέλεις συγκεκριμένη έκδοση) — στο `pubspec.yaml`, κάτω από `dependencies:`:

```yaml
dependencies:
  flutter:
    sdk: flutter
  material_ui: ^1.13.0
```

και μετά `flutter pub get`.

> Το `flutter pub add material_ui` παίρνει την **τελευταία** έκδοση (09/12/2026: `1.13.0`) — δεν χρειάζεται pin
> στο `1.11.1`. Οποιαδήποτε `^1.11.1+` δουλεύει· τα βήματα είναι ίδια.

Έλεγχος ότι μπήκε:

```powershell
Select-String -Path pubspec.yaml -Pattern "material_ui"
Select-String -Path pubspec.lock -Pattern "material_ui|cupertino_ui" -Context 0,2
```

---

## 6. Αυτόματη αλλαγή των imports

```powershell
dart fix --dry-run --code=migrate_design_widgets
dart fix --apply --code=migrate_design_widgets
```

- Αλλάζει **μόνο** το import: `package:flutter/material.dart` → `package:material_ui/material_ui.dart`
  (σε `lib/` **και** `test/`), χωρίς να αγγίξει κώδικα.
- Το `--dry-run` δείχνει πόσα αρχεία θα αλλάξουν — αν δείχνει 0, έλεγξε ότι έγινε πρώτα `flutter pub get`
  και ότι το SDK είναι ≥ 3.47 (`dart fix --help` για διαθέσιμα codes).

Έλεγχος ότι δεν έμεινε τίποτα:

```powershell
# Πρέπει να επιστρέψει 0 γραμμές
Get-ChildItem lib,test -Recurse -Filter *.dart | Select-String "package:flutter/material.dart"
# Πόσα αρχεία μετανάστευσαν
(Get-ChildItem lib,test -Recurse -Filter *.dart | Select-String "package:material_ui/material_ui.dart" | Measure-Object).Count
```

Αν μείνει κάποιο αρχείο εκτός `lib/`/`test/` (π.χ. `example/`, `tool/`, generated), άλλαξέ το χειροκίνητα στο ίδιο pattern.

---

## 7. Localization delegates στο `main.dart`

**Πριν**

```dart
import 'package:flutter_localizations/flutter_localizations.dart';
...
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
```

**Μετά** (το `material_ui` τα παρέχει όλα μαζί: Material + Cupertino + Widgets)

```dart
import 'package:material_ui/material_ui.dart';
...
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
```

- Αφαίρεσε το `import 'package:flutter_localizations/flutter_localizations.dart';` **αν** το αρχείο δεν το χρειάζεται πια αλλού.
- Έλεγξε όλο το project: `Get-ChildItem lib,test -Recurse -Filter *.dart | Select-String "flutter_localizations"`.
  Αν κάποιο αρχείο το importάρει μόνο για τους delegates, κάνε την ίδια αλλαγή και εκεί.
- Το `flutter_localizations` μπορεί να μείνει στο `pubspec.yaml` (το χρησιμοποιεί και το `material_ui` εσωτερικά) — δεν βλάπτει.
- `supportedLocales`, `locale`, `intl`/`DateFormat` **δεν** αλλάζουν.
- **Εναλλακτικά (super_note, S332):** αν η εφαρμογή **δεν** έχει custom delegates, μπορείς να
  **αφαιρέσεις εντελώς** το `localizationsDelegates:` — το `MaterialApp` του `material_ui` προσθέτει
  μόνο του Material/Cupertino/Widgets delegates. Και οι δύο τρόποι δουλεύουν· διάλεξε ό,τι ταιριάζει
  στο project (στο `super_note` αφαιρέθηκε η γραμμή).

---

## 8. Τι **δεν** χρειάζεται

| Πράγμα | Γιατί όχι |
|---|---|
| `MaterialUiCompatibilityBridge` | Είναι **deprecated**· θα ξανάφερνε info. Χρήση **μόνο** αν εμφανιστούν σφάλματα διπλών τύπων (βλ. §9). |
| Αλλαγές σε `ThemeData`, `Colors`, widgets, layouts | Τα ονόματα/API είναι ίδια. |
| Αλλαγή tests | Τα types έχουν ίδια ονόματα· μόνο το import αλλάζει (το κάνει το `dart fix`). |
| Version bump | Αν δεν προστίθεται λειτουργία, η έκδοση μένει ίδια. |
| Αλλαγές σε Firestore/rules/indexes/signing | Καμία σχέση με UI πακέτο. |

**Πακέτα που ακόμα κάνουν import `flutter/material`** (π.χ. `fl_chart`, `responsive_framework`, `flutter_phoenix`, `nested`):
δεν πειράζουν **μόνο** αν δεν αγγίζουν `MaterialLocalizations` / `Theme.of(context)` σε runtime.
Αλλιώς σπάνε με `No MaterialLocalizations found` ή λάθος theme — **μη** το θεωρείς ασφαλές χωρίς audit (§14).
Το `family_economy` δεν είχε conflict· το `super_note` είχε **ένα** (`reorderable_grid` → 1/802 tests).

> Το `package:flutter/cupertino.dart` **δεν** είναι deprecated (δεν έχει `@Deprecated`) — αν το project το χρησιμοποιεί,
> δεν χρειάζεται καμία αλλαγή και δεν απαιτείται `cupertino_ui`.

---

## 9. Παγίδες & troubleshooting

| Σύμπτωμα | Αιτία | Λύση |
|---|---|---|
| `Target of URI doesn't exist: 'package:material_ui/material_ui.dart'` | Δεν έγινε `pub get` | `flutter pub get` |
| `The argument type 'ThemeData' can't be assigned to the parameter type 'ThemeData'` | Δύο Material: κάποιο αρχείο κρατά `package:flutter/material.dart` ή πακέτο εκθέτει Material τύπο | Έλεγξε imports (§6). Αν επιμένει από dependency → audit + fork (§14)· `MaterialUiCompatibilityBridge` μόνο ως τελευταία λύση |
| `No MaterialLocalizations found. <Widget> widgets require MaterialLocalizations…` (test ή runtime) | Dependency κρατά το **SDK** `flutter/material.dart` και ψάχνει το **δικό του** `MaterialLocalizations` — το `MaterialApp` του `material_ui` παρέχει άλλους τύπους | Audit §14· ενημέρωση πακέτου ή **vendored fork** με 2 αλλαγμένα imports (όχι ignore, όχι bridge) |
| `dart fix` δεν αλλάζει τίποτα | Παλιό SDK ή λάθος code | `flutter --version` ≥ 3.47· `dart fix --dry-run` χωρίς `--code` για διαθέσιμα codes |
| Σφάλμα σε test με `MaterialApp`/`Scaffold` | Το test importάρει ακόμα `flutter/material` | Το `dart fix` το καλύπτει· αλλιώς χειροκίνητα |
| `Exit code: 1` στο PowerShell ενώ όλα πέτυχαν | `flutter`/`git` γράφουν warnings σε **stderr** | Κριτήριο επιτυχίας: `No issues found!` / `All tests passed!` / `√ Built` |
| Ελληνικά σχόλια έγιναν **mojibake** | `Get-Content -Raw` + `Set-Content` με λάθος encoding | Χρήση editor ή .NET UTF-8 χωρίς BOM (`[System.IO.File]::WriteAllText($p,$t,(New-Object System.Text.UTF8Encoding($false)))`) |
| `flutter pub get` δείχνει πολλά «newer versions available» | Ενημερώσεις πακέτων | Αγνόησέ το — δεν είναι σφάλμα |

---

## 10. Επαλήθευση (ίδια σειρά, ίδια κριτήρια)

```powershell
flutter analyze                      # ✅ No issues found! (0 errors / 0 warnings / 0 info)
flutter test                         # ✅ All tests passed!
flutter build apk --debug            # ✅ √ Built ...app-debug.apk
flutter build web --release          # ✅ √ Built build\web
flutter build windows --release      # ✅ √ Built ...\Release\<app>.exe   (αν υποστηρίζεται Windows)
```

> Αν **ένα** test αποτύχει με `No MaterialLocalizations found`, μην το πεις flaky: είναι πραγματική
> ασυμβατότητα dependency (§14). Το assert είναι debug-only, αλλά το ίδιο widget διαβάζει και legacy
> `Theme.of(context)` → στο release παίρνει σιωπηλά **fallback theme** (λάθος χρώματα/τυπογραφία).
>
> `flutter build web`: αν το project χρησιμοποιεί **Isar** (ή generator με 64-bit literals), το Dart 3.14
> απορρίπτει literals > 2^53 — **άσχετο** με material_ui και προϋπάρχον (§15).

**Smoke test σε συσκευή** (5 λεπτά) — τα σημεία που αγγίζει η αλλαγή delegates:

1. Εκκίνηση + εναλλαγή **dark/light**
2. **Date/Time picker** στα ελληνικά (π.χ. φίλτρο περιόδου, ημερομηνία κίνησης)
3. Ένα **dialog** (AlertDialog) και ένα **dropdown**
4. **Tooltips** σε γράφημα/κουμπί
5. `adb logcat` για `E/flutter`, `FATAL EXCEPTION`, `No MaterialLocalizations`

---

## 11. Rollback

```powershell
git restore pubspec.yaml pubspec.lock lib test
flutter pub get
```

ή επαναφορά από το `backups/<ημερομηνία>-material-ui/`.
Αν έγινε commit: `git revert <sha>` (όχι `reset` σε pushed history).

---

## 12. Checklist ανά project (copy-paste)

```
[ ] flutter --version  → Flutter ≥ 3.47 / Dart ≥ 3.13
[ ] flutter analyze    → baseline (πόσα info)
[ ] backup: pubspec.yaml, pubspec.lock, lib/main.dart
[ ] (προαιρετικά) worktree trial
[ ] flutter pub add material_ui
[ ] dart fix --dry-run --code=migrate_design_widgets
[ ] dart fix --apply  --code=migrate_design_widgets
[ ] 0 imports: package:flutter/material.dart  (lib + test)
[ ] audit dependencies (§14): κανένα runtime hit σε MaterialLocalizations / Theme.of
[ ] (αν χρειάστηκε) vendored fork + dependency_overrides + FORK.md
[ ] main.dart: GlobalMaterialLocalizations.delegates (+ αφαίρεση flutter_localizations import)
[ ] flutter analyze → No issues found
[ ] flutter test    → All tests passed
[ ] build apk/web/windows
[ ] smoke test συσκευής (dark/light, pickers, dialogs, tooltips, logcat)
[ ] docs του project (DESIGN/README/AGENTS/error_list/oldsessions) + commit
```

---

## 13. Στοιχεία αναφοράς

### family_economy (25/11/2026)

| Στοιχείο | Τιμή |
|---|---|
| Toolchain | Flutter **3.50.1** / Dart **3.14.0** |
| Πακέτο | `material_ui` **1.11.1** (+ `cupertino_ui` 1.1.7) |
| Αλλαγές | **70 αρχεία** (69 `lib/` + 1 `test/`) μέσω `dart fix` + `main.dart` (import + delegates) |
| Αποτέλεσμα | 72 info → **0/0/0** |
| Tests | **251/251** (καμία αλλαγή σε test logic) |
| Builds | `apk --debug` ✅ · `web --release` ✅ · `windows --release` ✅ |
| Version | **χωρίς bump** (`2.3.7+14`) |
| Commits | `d7f1597` (code) · `685e16d` (docs) |
| Backups | `backups/2026-11-25-material-ui/` |

### super_note (09/12/2026)

| Στοιχείο | Τιμή |
|---|---|
| Toolchain | Flutter **3.50.1** / Dart **3.14.0** |
| Πακέτο | `material_ui` **1.13.0** (+ `cupertino_ui` 1.1.8) |
| Αλλαγές | **143 αρχεία** (97 `lib/` + 46 `test/`) μέσω `dart fix` + `main.dart` (αφαίρεση delegates) |
| Ιδιαιτερότητα | **vendored fork** `reorderable_grid` 1.0.13 (§14) |
| Αποτέλεσμα | 145 info → **0/0/0** |
| Tests | **802/802** (1 αποτυχία με `No MaterialLocalizations` πριν το fork) |
| Builds | `apk --debug` ✅ · `apk --release` ✅ · `windows --release` ✅ · `web` ❌ (Isar, προϋπάρχον — §15) |
| Device | POCO X3 (Android 12), release install-over, 0 `E/flutter` / 0 `MaterialLocalizations` |
| Version | **χωρίς bump** (`1.4.4+12`) |
| Backups | `backups/2026-12-09-material-ui/` · `backups/2026-12-09-flutter350-android/` |

**Χρόνος εφαρμογής σε νέο project:** ~10 λεπτά (το `dart fix` κάνει όλη τη δουλειά) + ~15 λεπτά επαλήθευση
(+ ~30 λεπτά αν χρειαστεί fork dependency, §14).

---

## 14. Διπλό Material από dependency — audit + fork recipe (S332)

### Σύμπτωμα
`flutter analyze` καθαρό, αλλά **1 test** (ή το app) αποτυγχάνει με:

```
No MaterialLocalizations found. ReorderableGridView widgets require
MaterialLocalizations to be provided by a Localizations widget ancestor.
```

Αιτία: το πακέτο κάνει `import 'package:flutter/material.dart'` (SDK) και καλεί
`debugCheckHasMaterialLocalizations(context)` ή `MaterialLocalizations.of(context)`·
το `MaterialApp` του `material_ui` παρέχει **άλλους** τύπους. Στο release το assert δεν υπάρχει,
αλλά το ίδιο widget διαβάζει legacy `Theme.of(context)` → σιωπηλό **fallback ThemeData**.

Παράδειγμα (S332): `reorderable_grid 1.0.13` (τελευταία έκδοση) — 3 σημεία χρήσης στην εφαρμογή,
1 failing test από τα 802. Δεν υπήρχε νεότερη έκδοση upstream.

### Audit — ποια πακέτα κρατούν το παλιό Material

```powershell
$cfg = Get-Content .dart_tool\package_config.json -Raw | ConvertFrom-Json
$hits = foreach ($p in $cfg.packages) {
  if ($p.rootUri -notlike 'file:*') { continue }                 # μόνο file:// roots
  $root = [Uri]::UnescapeDataString(($p.rootUri -replace '^file:///', '')) -replace '/', '\'
  $lib  = Join-Path $root 'lib'
  if (-not (Test-Path $lib)) { continue }
  $files = Get-ChildItem $lib -Recurse -Filter *.dart -ErrorAction SilentlyContinue |
           Select-String "package:flutter/material.dart" -SimpleMatch
  if ($files) { [pscustomobject]@{ Package = $p.name; Files = @($files).Count } }
}
$hits | Sort-Object Package | Format-Table -AutoSize
```

Ερμηνεία αποτελεσμάτων:

| Αποτέλεσμα | Τι σημαίνει |
|---|---|
| `flutter`, `flutter_test`, `flutter_localizations`, `material_ui`, `leak_tracker_*` | SDK/infra — **αγνόησέ τα** |
| Γραμμή σε `///` σχόλιο | False positive — δες την πραγματική γραμμή (`import '…'` vs `///`) |
| Πραγματικό import + χρήση `MaterialLocalizations` / `Theme.of(context)` / `debugCheckHasMaterial` | **Ρίσκο** — θέλει fork (ή update) |

Έλεγχος runtime χρήσης σε ένα πακέτο:

```powershell
Get-ChildItem <pkg-root>\lib -Recurse -Filter *.dart -ErrorAction SilentlyContinue |
  Select-String "MaterialLocalizations|debugCheckHasMaterial|Theme\.of\(" |
  Select-Object Path,LineNumber,Line
```

Στο `super_note` τελικά **μόνο** το `reorderable_grid` είχε runtime χρήση· `flutter_riverpod`,
`go_router`, web plugins είχαν μόνο σχόλια/αχρησιμοποίητο import — κανένα πρόβλημα.

### Fork recipe (2 αρχεία, 0 αλλαγές λογικής)

1. Αντέγραψε το πακέτο από το pub cache σε `packages/<name>/`:
   `lib/`, `pubspec.yaml`, `LICENSE`, `README.md`, `CHANGELOG.md` (όχι `example/`, `test/`, `assets/` αν δεν χρειάζονται).
2. Άλλαξε **μόνο** τα imports: `package:flutter/material.dart` → `package:material_ui/material_ui.dart`.
   (`dart fix` **δεν** περνάει τα vendored packages — χειροκίνητα, π.χ. `edit` ή `Select-String` για επιβεβαίωση.)
3. Στο `packages/<name>/pubspec.yaml`: πρόσθεσε `material_ui: ^1.13.0` και ενημέρωσε
   `environment: sdk: ">=3.13.0 <4.0.0"` / `flutter: ">=3.47.0"` (ό,τι απαιτεί το material_ui).
4. Root `pubspec.yaml`:

```yaml
dependency_overrides:
  <name>:
    path: packages/<name>
```

5. `flutter pub get` → στο `pubspec.lock` το πακέτο πρέπει να δείχνει `source: path` και `version: <ίδια>`.
6. Επαλήθευση: `dart analyze packages/<name>` (τυχόν upstream infos μένουν), τρέξε **πρώτα** το test που
   αποτύγχανε, μετά το πλήρες suite.
7. Γράψε `packages/<name>/FORK.md`: γιατί έγινε fork, πλήρης λίστα αλλαγών, οδηγίες sync με upstream
   (diff πρέπει να δείχνει **μόνο** τα imports).

Παράδειγμα S332: 2 αρχεία / ~1.982 γραμμές, **2 γραμμές** αλλαγή (imports), 802/802 tests.

> Εναλλακτικές με σειρά προτίμησης: **update** πακέτου → **fork** (§14) → `MaterialUiCompatibilityBridge`
> (deprecated, θα ξαναφέρει info — μόνο αν δεν γίνεται fork) → **ποτέ ignore** του failing test.

---

## 15. Άλλα blockers της Flutter 3.50.1 (toolchain — όχι material_ui)

### Android: Gradle ≥ 9.3.1
Πρώτο `flutter build apk` μετά την αναβάθμιση μπορεί να αποτύχει με:

```
Error: Your project's Gradle version (8.14.0) is lower than Flutter's
minimum supported version of 9.3.1. Please upgrade your Gradle version.
```

Επαληθευμένη διόρθωση (Flutter 3.50.1, `super_note` S332 + `family_economy` S28):

| Αρχείο | Αλλαγή |
|---|---|
| `android/gradle/wrapper/gradle-wrapper.properties` | `gradle-8.14-all.zip` → `gradle-9.5.0-all.zip` |
| `android/settings.gradle.kts` | AGP `8.11.1` → **`9.3.1`** · Kotlin `2.2.20` → **`2.4.20`** |
| `android/app/build.gradle.kts` | αφαίρεση `kotlinOptions { jvmTarget = "17" }` → `kotlin { compilerOptions { jvmTarget = JvmTarget.JVM_17 } }` |

- JDK **17+** (δοκιμή με 21.0.2)· `android.newDsl=false` / `android.builtInKotlin=false` μένουν.
- Πρώτο build με Gradle 9.5 κατεβάζει distribution (~5 λεπτά) — μη το κόψεις.
- Warnings «plugins apply Kotlin Gradle Plugin» (`flutter_timezone`, `package_info_plus`, `share_plus`):
  **non-blocking**, χτίζει κανονικά· θα χρειαστούν updates σε μελλοντική Flutter.

### Web: Dart 3.14 και 64-bit literals
Αν το project έχει **Isar**, το `flutter build web` αποτυγχάνει με:

```
Error: The integer literal 7900997316587104717 can't be represented exactly in JavaScript.
```

Προϋπάρχον (generated `*.g.dart` του Isar), **άσχετο** με material_ui· το Isar δεν υποστηρίζει web.
Αν το project δεν στοχεύει web, αγνόησέ το.

### Windows
`flutter build windows --release` δουλεύει κανονικά μετά τη migration (S332 ✅).
