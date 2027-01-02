/// Υλοποίηση `SettingsRepository` πάνω σε SharedPreferences — Φάση 4, Βήμα 1.
///
/// Λεπτό repository layer (DESIGN §1.2, ίδιο πρότυπο με τα repos της
/// Φάσης 2): ΚΑΝΕΝΑ business logic — μόνο το mapping string↔ThemeMode και ο
/// SPoT key/default. Το instance του SharedPreferences έρχεται έτοιμο
/// (injection, ίδιο πρότυπο με `CategoryRepositoryImpl(dao)`): προφορτώνεται
/// στο `main()` (Q4 — μηδέν flash, κανένα platform channel στο build).
///
/// Χωρίς logging εδώ — εξαίρεση: corrupt chart-config → error log (tag
/// UI, καθρέφτης `ThemeModeController.build`): το logging των αλλαγών
/// θέματος γίνεται στον `ThemeModeController` (settings_providers.dart,
/// tag UI) — πρότυπο των controllers του codebase
/// (receipt_form_controller).
library;

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/app_enums.dart';
import '../../core/logging/app_logger.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/chart_totals.dart';
import '../../presentation/home/state/home_chart_config.dart';
import 'settings_repository.dart';

/// Σκέτο mapping SharedPreferences ↔ ThemeMode με SPoT key/default.
final class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl(this._prefs);

  final SharedPreferences _prefs;

  /// Το read είναι memory-read (προφορτωμένα prefs) → σύγχρονο, ορατό στο
  /// πρώτο frame (review fix 23-09: το προηγούμενο `Future.value` άφηνε 1
  /// frame με default — το «μηδέν flash» δεν ίσχυε).
  @override
  ThemeMode readThemeMode() =>
      _fromString(_prefs.getString(AppConstants.themeModeKey));

  @override
  Future<void> saveThemeMode(ThemeMode mode) async {
    await _prefs.setString(AppConstants.themeModeKey, mode.name);
  }

  /// SPoT mapping (§2.3:270): γράφουμε `mode.name` και διαβάζουμε από τον
  /// ίδιο πίνακα (`asNameMap`) — καμία διπλή αναπαράσταση κωδικών (review
  /// fix 23-09). Τα Ελληνικά labels είναι ξεχωριστά στο AppStrings.
  /// Κάθε άλλη/κενή τιμή (π.χ. από παλιά έκδοση ή corrupt prefs) →
  /// `AppTheme.defaultMode` (SPoT default, όχι hardcoded system).
  static ThemeMode _fromString(String? raw) =>
      ThemeMode.values.asNameMap()[raw] ?? AppTheme.defaultMode;

  /// Διαβάζει τη ρύθμιση γραφημάτων ΣΥΓΧΡΟΝΩΣ (memory-read, pattern
  /// `readThemeMode`): κενό → defaults · corrupt → defaults στην οικεία
  /// entry. 28-09-2026 (6η κάρτα πορείας): key `itemTrend` — παλιό 5-key
  /// JSON (χωρίς `itemTrend`) → default entry. 31-10-2026 (7η κάρτα
  /// «Ετήσια πορεία αγορών ανά μήνα»): key `annualPurchases` — κάθε παλιό
  /// JSON (6 ή 5 keys) → migration που τοποθετεί τη νέα κάρτα ΑΜΕΣΩΣ ΠΑΝΩ
  /// από την «Πορεία τιμής» (απόφαση ΣΤ), με shift των αποκάτω.
  @override
  HomeChartConfig readHomeChartConfig() {
    final raw = _prefs.getString(AppConstants.homeChartConfigKey);
    if (raw == null || raw.isEmpty) return HomeChartConfig.defaults();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        // Έγκυρο JSON λάθος σχήματος (π.χ. array) — corruption όπως το catch.
        AppLogger.error(LogTag.ui, 'Ρύθμιση γραφημάτων άκυρη — χρήση defaults');
        return HomeChartConfig.defaults();
      }
      final migrated = _migrateAnnualPurchases(_migrateOrders(decoded));
      return HomeChartConfig(
        supplier: _entryFromJson(migrated['supplier'], 0),
        category: _entryFromJson(migrated['category'], 1),
        subCategory: _entryFromJson(migrated['subCategory'], 2),
        itemGroup: _entryFromJson(migrated['itemGroup'], 3),
        topItems: _entryFromJson(migrated['topItems'], 4),
        annualPurchases: _entryFromJson(migrated['annualPurchases'], 5),
        itemTrend: _entryFromJson(migrated['itemTrend'], 6),
      );
    } catch (e, s) {
      // Κατεστραμμένο JSON — σιωπηλό reset ΜΟΝΟ για τον χρήστη· στο log
      // μένει ίχνος (καθρέφτης `ThemeModeController.build`).
      AppLogger.error(
        LogTag.ui,
        'Ανάγνωση γραφημάτων απέτυχε — χρήση defaults',
        e,
        s,
      );
      return HomeChartConfig.defaults();
    }
  }

  /// Migration 4→5 πίτες (27-09-2026): αν λείπει το key `subCategory`
  /// (παλιό JSON), οι έγκυρες entries με order ≥ 2 ανεβαίνουν +1 ώστε η νέα
  /// πίτα να μπει στη θέση 2 χωρίς διπλά orders. Νέο format → άθικτο.
  /// (Το legacy fallback `subCategory`→`itemGroup` καταργήθηκε — το key
  /// έχει πάλι την αρχική του σημασία· το transition έκλεισε.)
  static Map<String, dynamic> _migrateOrders(Map<String, dynamic> decoded) {
    if (decoded.containsKey('subCategory')) return decoded;
    final migrated = Map<String, dynamic>.of(decoded);
    for (final key in ['itemGroup', 'topItems']) {
      final entry = migrated[key];
      if (entry is Map) {
        final order = entry['order'];
        if (order is int && order >= 2) {
          final shifted = Map.of(entry);
          shifted['order'] = order + 1;
          migrated[key] = shifted;
        }
      }
    }
    return migrated;
  }

  /// Migration 6→7 (31-10-2026 · 7η κάρτα «Ετήσια πορεία αγορών ανά μήνα»):
  /// αν λείπει το key `annualPurchases`, η νέα κάρτα μπαίνει στο `order` της
  /// «Πορείας τιμής» (απόφαση ΣΤ — αμέσως πάνω της) και ΟΛΕΣ οι entries με
  /// `order >= insertAt` ανεβαίνουν +1 (κανένα διπλό order).
  ///
  /// Το `insertAt` υπολογίζεται ΔΥΝΑΜΙΚΑ: `order` του `itemTrend` αν υπάρχει,
  /// αλλιώς `max(order) + 1` — ΠΟΤΕ σταθερό 5, γιατί το `_migrateOrders` (4→5)
  /// έχει ήδη τρέξει και τα legacy configs έχουν μετατοπισμένα orders.
  /// Idempotent: νέο format (με `annualPurchases`) → επιστρέφεται άθικτο.
  static Map<String, dynamic> _migrateAnnualPurchases(
    Map<String, dynamic> decoded,
  ) {
    if (decoded.containsKey('annualPurchases')) return decoded;
    final migrated = Map<String, dynamic>.of(decoded);
    var maxOrder = -1;
    for (final entry in migrated.values) {
      if (entry is Map) {
        final order = entry['order'];
        if (order is int && order > maxOrder) maxOrder = order;
      }
    }
    final trend = migrated['itemTrend'];
    final trendOrder = trend is Map ? trend['order'] : null;
    final insertAt = trendOrder is int ? trendOrder : maxOrder + 1;
    for (final key in migrated.keys.toList()) {
      final entry = migrated[key];
      if (entry is! Map) continue;
      final order = entry['order'];
      if (order is int && order >= insertAt) {
        migrated[key] =
            Map<String, dynamic>.from(entry)..['order'] = order + 1;
      }
    }
    migrated['annualPurchases'] = <String, dynamic>{
      'visible': true,
      'order': insertAt,
      'period': PeriodType.year.name,
    };
    return migrated;
  }

  /// Αποθηκεύει τη ρύθμιση γραφημάτων (JSON στον SPoT key).
  @override
  Future<void> saveHomeChartConfig(HomeChartConfig config) async {
    await _prefs.setString(
      AppConstants.homeChartConfigKey,
      jsonEncode({
        'supplier': _entryToJson(config.supplier),
        'category': _entryToJson(config.category),
        'subCategory': _entryToJson(config.subCategory),
        'itemGroup': _entryToJson(config.itemGroup),
        'topItems': _entryToJson(config.topItems),
        'itemTrend': _entryToJson(config.itemTrend),
        'annualPurchases': _entryToJson(config.annualPurchases),
      }),
    );
  }

  /// Διαβάζει το επιλεγμένο είδος πορείας ΣΥΓΧΡΟΝΩΣ (memory-read, pattern
  /// `readThemeMode`): κενό → null (idle).
  @override
  int? readTrendItemId() => _prefs.getInt(AppConstants.trendSelectedItemKey);

  /// Αποθηκεύει το επιλεγμένο είδος (null = αφαίρεση key).
  @override
  Future<void> saveTrendItemId(int? id) async {
    if (id == null) {
      await _prefs.remove(AppConstants.trendSelectedItemKey);
    } else {
      await _prefs.setInt(AppConstants.trendSelectedItemKey, id);
    }
  }

  /// Διαβάζει τη μετρική Top-10 ΣΥΓΧΡΟΝΩΣ (§2.1 · 29-09-2026): κενό/άγνωστο
  /// → `TopItemsMetric.euros` (default Q3, pattern `_periodFromString`).
  @override
  TopItemsMetric readTopItemsMetric() =>
      TopItemsMetric.values.asNameMap()[_prefs.getString(
        AppConstants.topItemsMetricKey,
      )] ??
      TopItemsMetric.euros;

  /// Αποθηκεύει τη μετρική Top-10 (τιμή `.name`, pattern theme).
  @override
  Future<void> saveTopItemsMetric(TopItemsMetric metric) async {
    await _prefs.setString(AppConstants.topItemsMetricKey, metric.name);
  }

  /// Διαβάζει το κλείδωμα εφαρμογής ΣΥΓΧΡΟΝΩΣ (memory-read, pattern
  /// `readTrendItemId`): κενό → false (ξεκλείδωτη).
  @override
  bool readAppLockEnabled() =>
      _prefs.getBool(AppConstants.appLockEnabledKey) ?? false;

  /// Αποθηκεύει το κλείδωμα (bool, όχι remove — το false είναι έγκυρη
  /// κατάσταση, σε αντίθεση με το nullable trend item).
  @override
  Future<void> saveAppLockEnabled(bool enabled) async {
    await _prefs.setBool(AppConstants.appLockEnabledKey, enabled);
  }

  /// Τελευταία επιτυχημένη εξαγωγή αντιγράφου — sync memory-read·
  /// κενή/άκυρη ISO τιμή → null (pattern `readAppLockEnabled`).
  @override
  DateTime? readLastBackupExport() => DateTime.tryParse(
    _prefs.getString(AppConstants.lastBackupExportKey) ?? '',
  );

  /// Αποθηκεύει τη στιγμή της τελευταίας εξαγωγής (ISO-8601) στον SPoT key
  /// `AppConstants.lastBackupExportKey`.
  @override
  Future<void> saveLastBackupExport(DateTime value) async {
    await _prefs.setString(
      AppConstants.lastBackupExportKey,
      value.toIso8601String(),
    );
  }

  /// SPoT mapping περιόδου (§2.1): γράφουμε `period.name`, διαβάζουμε από
  /// τον ίδιο πίνακα — άγνωστο/κενό → `PeriodType.month` (default §2.1).
  static PeriodType _periodFromString(String? raw) =>
      PeriodType.values.asNameMap()[raw] ?? PeriodType.month;

  /// Αποκωδικοποιεί μία entry — οτιδήποτε μη-αναμενόμενο → default entry
  /// (visible, order από τα `defaults()` μέσω θέσης — ο καλών περνά το
  /// fallback order ρητά, βλ. `_entryFromJson(value, fallbackOrder)`).
  static ChartEntry _entryFromJson(dynamic value, [int fallbackOrder = 0]) {
    const fallback = ChartEntry(order: 0);
    if (value is! Map) return fallback.copyWith(order: fallbackOrder);
    final visible = value['visible'];
    final order = value['order'];
    final customFrom = value['customFrom'];
    final customTo = value['customTo'];
    return ChartEntry(
      visible: visible is bool ? visible : true,
      order: order is int ? order : fallbackOrder,
      period: _periodFromString(
        value['period'] is String ? value['period'] as String : null,
      ),
      customFrom: customFrom is String ? DateTime.tryParse(customFrom) : null,
      customTo: customTo is String ? DateTime.tryParse(customTo) : null,
    );
  }

  /// Κωδικοποιεί μία entry (ISO strings για το custom range).
  static Map<String, dynamic> _entryToJson(ChartEntry entry) => {
    'visible': entry.visible,
    'order': entry.order,
    'period': entry.period.name,
    'customFrom': entry.customFrom?.toIso8601String(),
    'customTo': entry.customTo?.toIso8601String(),
  };
}
