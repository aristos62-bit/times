/// SPoT: Μονάδες μέτρησης και τύποι κατηγοριών — «σταθερές τύπων» (οι
/// αριθμητικές τιμές τους). Ο ορισμός των ίδιων των μονάδων γίνεται στη βάση
/// (βλ. DESIGN.md §3), εδώ ζουν οι αναγώγιμες σταθερές/labels.
///
/// NOTE(Φάση5-Βήμα1): το `PeriodType` υλοποιήθηκε (day/week/month/year/custom,
/// §2.1 — per-chart περίοδος, default Μήνας). Οι μονάδες/κατηγορίες
/// παραμένουν ΔΕΔΟΜΕΝΑ στη ΒΔ (καμία 2η πηγή αλήθειας).
/// ThemeMode = built-in Flutter (app_theme) · LogTag = debug_config.
library;

/// Περίοδος γραφήματος Κεντρικής (§2.1 · Φάση 5 Βήμα 1).
///
/// day/week/month/year = υπολογιζόμενα όρια (Βήμα 3) · custom = επιλογή
/// χρήστη μέσω date-range picker (`DateTimeRange?`, validation from≤to).
/// Persist με `.name` (pattern `SettingsRepository.saveThemeMode`).
enum PeriodType { day, week, month, year, custom }