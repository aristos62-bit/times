/// Unit tests — `SettingsRepositoryImpl` (Φάση 4, Βήμα 1 · DESIGN §2.3).
///
/// In-memory SharedPreferences μέσω `setMockInitialValues` (χωρίς widget —
/// το store είναι pure Dart, δεν χρειάζεται binding). Defaults από τον SPoT
/// `AppTheme.defaultMode` (§1.5) — όχι hardcoded 'system'.
///
/// Refactor 4 επιπέδων (27-09-2026): το 3ο γράφημα είναι Τμήμα — JSON key
/// `itemGroup` (με legacy fallback `subCategory` → itemGroup, τα prefs
/// επιβιώνουν του DB wipe).
library;

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:times/core/constants/app_constants.dart';
import 'package:times/core/constants/app_enums.dart';
import 'package:times/core/logging/app_logger.dart';
import 'package:times/data/models/chart_totals.dart';
import 'package:times/core/theme/app_theme.dart';
import 'package:times/data/repositories/settings_repository.dart';
import 'package:times/data/repositories/settings_repository_impl.dart';
import 'package:times/presentation/home/state/home_chart_config.dart';

void main() {
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  SettingsRepositoryImpl newRepo() => SettingsRepositoryImpl(prefs);

  group('SettingsRepositoryImpl', () {
    // ─── readThemeMode (sync) ────────────────────────────────────────────────
    test('χωρίς τιμή → AppTheme.defaultMode (§2.3:270)', () {
      expect(newRepo().readThemeMode(), AppTheme.defaultMode);
    });

    test('κενή τιμή → AppTheme.defaultMode', () async {
      await prefs.setString(AppConstants.themeModeKey, '');
      expect(newRepo().readThemeMode(), AppTheme.defaultMode);
    });

    test(
      'άγνωστη τιμή (π.χ. από παλιά έκδοση) → AppTheme.defaultMode',
      () async {
        await prefs.setString(AppConstants.themeModeKey, 'sepia');
        expect(newRepo().readThemeMode(), AppTheme.defaultMode);
      },
    );

    for (final mode in ThemeMode.values) {
      test('round-trip: `${mode.name}` αποθηκεύεται και διαβάζεται', () async {
        final repo = newRepo();
        await repo.saveThemeMode(mode);
        expect(repo.readThemeMode(), mode);
      });
    }

    // ─── saveThemeMode ───────────────────────────────────────────────────────
    test('save αντικαθιστά την προηγούμενη τιμή', () async {
      final repo = newRepo();
      await repo.saveThemeMode(ThemeMode.light);
      await repo.saveThemeMode(ThemeMode.dark);
      expect(repo.readThemeMode(), ThemeMode.dark);
    });

    test('γράφει στον SPoT key AppConstants.themeModeKey', () async {
      final repo = newRepo();
      await repo.saveThemeMode(ThemeMode.system);
      expect(prefs.getString(AppConstants.themeModeKey), 'system');
    });

    test('εμφανίζεται με το abstract interface SettingsRepository', () {
      expect(newRepo(), isA<SettingsRepository>());
    });

    // ─── readHomeChartConfig (sync · Φάση 5 Βήμα 3) ──────────────────────────
    test('χωρίς τιμή → HomeChartConfig.defaults() (§2.1)', () {
      expect(newRepo().readHomeChartConfig(), HomeChartConfig.defaults());
    });

    test('μη-JSON τιμή → defaults (χωρίς throw)', () async {
      await prefs.setString(AppConstants.homeChartConfigKey, 'not-json{{{');
      expect(newRepo().readHomeChartConfig(), HomeChartConfig.defaults());
    });

    test('corrupt JSON → defaults + error log (30-09-2026)', () async {
      final lines = <String>[];
      AppLogger.testSink = lines.add;
      addTearDown(AppLogger.resetTestSink);
      await prefs.setString(AppConstants.homeChartConfigKey, 'not-json{{{');
      expect(newRepo().readHomeChartConfig(), HomeChartConfig.defaults());
      expect(lines.join('\n'), contains('χρήση defaults'));
    });

    test('valid JSON λάθος σχήματος (array) → defaults + log', () async {
      final lines = <String>[];
      AppLogger.testSink = lines.add;
      addTearDown(AppLogger.resetTestSink);
      await prefs.setString(AppConstants.homeChartConfigKey, '[1,2]');
      expect(newRepo().readHomeChartConfig(), HomeChartConfig.defaults());
      expect(lines.join('\n'), contains('χρήση defaults'));
    });

    test('corrupt entry → default entry (οι υγιείς κρατιούνται)', () async {
      await prefs.setString(
        AppConstants.homeChartConfigKey,
        jsonEncode({
          'supplier': {'visible': false, 'order': 0, 'period': 'year'},
          'category': 'corrupt',
          'itemGroup': {'visible': 'ναι', 'order': 'δύο'},
          'topItems': null,
        }),
      );
      final config = newRepo().readHomeChartConfig();
      expect(
        config.supplier,
        const ChartEntry(visible: false, order: 0, period: PeriodType.year),
      );
      expect(config.category, const ChartEntry(order: 1));
      expect(config.subCategory, const ChartEntry(order: 2));
      expect(config.itemGroup, const ChartEntry(order: 3));
      expect(config.topItems, const ChartEntry(order: 4));
    });

    test(
      'παλιό 4-key JSON (χωρίς subCategory) → migration: θέση 2 + shift',
      () async {
        await prefs.setString(
          AppConstants.homeChartConfigKey,
          jsonEncode({
            'supplier': {'visible': true, 'order': 0, 'period': 'month'},
            'category': {'visible': false, 'order': 1, 'period': 'year'},
            'itemGroup': {'visible': true, 'order': 2, 'period': 'month'},
            'topItems': {'visible': true, 'order': 3, 'period': 'month'},
          }),
        );
        final config = newRepo().readHomeChartConfig();
        expect(config.supplier.order, 0);
        expect(config.category.order, 1);
        expect(config.subCategory, const ChartEntry(order: 2));
        expect(config.itemGroup.order, 3);
        expect(config.topItems.order, 4);
        expect(config.category.visible, isFalse);
      },
    );

    /// Νέο key `subCategory` (5η πίτα 27-09-2026): το παλιό `subCategory`
    /// (προ-4-επιπέδων) σήμαινε την παλιά πίτα — το legacy fallback
    /// καταργήθηκε, το key έχει πάλι την αρχική σημασία.
    test('key `subCategory` → διαβάζεται ως subCategory entry', () async {
      await prefs.setString(
        AppConstants.homeChartConfigKey,
        jsonEncode({
          'supplier': {'visible': true, 'order': 0, 'period': 'month'},
          'category': {'visible': true, 'order': 1, 'period': 'month'},
          'subCategory': {'visible': false, 'order': 2, 'period': 'year'},
          'itemGroup': {'visible': true, 'order': 3, 'period': 'month'},
          'topItems': {'visible': true, 'order': 4, 'period': 'month'},
        }),
      );
      final config = newRepo().readHomeChartConfig();
      expect(
        config.subCategory,
        const ChartEntry(visible: false, order: 2, period: PeriodType.year),
      );
      expect(config.itemGroup.order, 3);
    });

    test('άγνωστο period → month (SPoT default §2.1)', () async {
      await prefs.setString(
        AppConstants.homeChartConfigKey,
        jsonEncode({
          'supplier': {'visible': true, 'order': 0, 'period': 'trimester'},
        }),
      );
      expect(newRepo().readHomeChartConfig().supplier.period, PeriodType.month);
    });

    test('round-trip: config με custom range', () async {
      final repo = newRepo();
      final config = HomeChartConfig(
        supplier: ChartEntry(
          visible: false,
          order: 2,
          period: PeriodType.custom,
          customFrom: DateTime(2026, 1, 1),
          customTo: DateTime(2026, 1, 31),
        ),
        category: const ChartEntry(order: 0),
        subCategory: const ChartEntry(order: 4),
        itemGroup: const ChartEntry(order: 1, period: PeriodType.year),
        topItems: const ChartEntry(order: 3, visible: false),
        itemTrend: const ChartEntry(order: 6, visible: false),
        annualPurchases: const ChartEntry(order: 5, period: PeriodType.year),
      );
      await repo.saveHomeChartConfig(config);
      expect(repo.readHomeChartConfig(), config);
    });

    test('γράφει στον SPoT key με 7 keys (με `annualPurchases`)', () async {
      await newRepo().saveHomeChartConfig(HomeChartConfig.defaults());
      final stored = prefs.getString(AppConstants.homeChartConfigKey);
      expect(stored, isNotNull);
      expect(stored, contains('supplier'));
      expect(stored, contains('subCategory'));
      expect(stored, contains('itemGroup'));
      expect(stored, contains('itemTrend'));
      expect(stored, contains('annualPurchases'));
    });

    test('παλιό 5-key JSON (χωρίς itemTrend) → default entry θέση 5', () async {
      await prefs.setString(
        AppConstants.homeChartConfigKey,
        jsonEncode({
          'supplier': {'visible': true, 'order': 0, 'period': 'month'},
          'category': {'visible': true, 'order': 1, 'period': 'month'},
          'subCategory': {'visible': true, 'order': 2, 'period': 'month'},
          'itemGroup': {'visible': true, 'order': 3, 'period': 'month'},
          'topItems': {'visible': true, 'order': 4, 'period': 'month'},
        }),
      );
      final config = newRepo().readHomeChartConfig();
      // Η νέα κάρτα μπαίνει ΠΑΝΩ από την «Πορεία τιμής» (απόφαση ΣΤ) — η
      // «Πορεία τιμής» μετατοπίζεται στην 7η θέση (order 6).
      expect(config.itemTrend, const ChartEntry(order: 6));
      expect(config.annualPurchases, const ChartEntry(order: 5, period: PeriodType.year));
      expect(config.supplier.order, 0);
      expect(config.topItems.order, 4);
    });

    test(
      'παλιό 6-key JSON (χωρίς annualPurchases) → insert πάνω από itemTrend',
      () async {
        await prefs.setString(
          AppConstants.homeChartConfigKey,
          jsonEncode({
            'supplier': {'visible': true, 'order': 0, 'period': 'month'},
            'category': {'visible': true, 'order': 1, 'period': 'month'},
            'subCategory': {'visible': true, 'order': 2, 'period': 'month'},
            'itemGroup': {'visible': true, 'order': 3, 'period': 'month'},
            'topItems': {'visible': true, 'order': 4, 'period': 'month'},
            'itemTrend': {'visible': false, 'order': 5, 'period': 'year'},
          }),
        );
        final config = newRepo().readHomeChartConfig();
        // Σταθερό 5 του itemTrend = θέση εισαγωγής (shift σε 6, καμία διπλή).
        expect(config.annualPurchases,
            const ChartEntry(order: 5, period: PeriodType.year));
        expect(
          config.itemTrend,
          const ChartEntry(visible: false, order: 6, period: PeriodType.year),
        );
        expect(config.topItems.order, 4);
      },
    );

    test('read είναι idempotent (7-key JSON → άθικτο)', () async {
      final repo = newRepo();
      await repo.saveHomeChartConfig(HomeChartConfig.defaults());
      expect(repo.readHomeChartConfig(), HomeChartConfig.defaults());
      expect(repo.readHomeChartConfig(), HomeChartConfig.defaults());
    });

    // ─── readTrendItemId/saveTrendItemId (§2.1 · 28-09-2026, Q5) ─────────────
    test('χωρίς τιμή → null (idle)', () {
      expect(newRepo().readTrendItemId(), isNull);
    });

    test('round-trip: id αποθηκεύεται και διαβάζεται', () async {
      final repo = newRepo();
      await repo.saveTrendItemId(42);
      expect(repo.readTrendItemId(), 42);
    });

    test('γράφει στον SPoT key AppConstants.trendSelectedItemKey', () async {
      await newRepo().saveTrendItemId(7);
      expect(prefs.getInt(AppConstants.trendSelectedItemKey), 7);
    });

    test('null → αφαίρεση key (clear)', () async {
      final repo = newRepo();
      await repo.saveTrendItemId(7);
      await repo.saveTrendItemId(null);
      expect(repo.readTrendItemId(), isNull);
      expect(prefs.containsKey(AppConstants.trendSelectedItemKey), isFalse);
    });

    // ─── readTopItemsMetric/saveTopItemsMetric (§2.1 · 29-09-2026) ───────────
    test('χωρίς τιμή → euros (default Q3)', () {
      expect(newRepo().readTopItemsMetric(), TopItemsMetric.euros);
    });

    test('άγνωστη τιμή → euros', () async {
      await prefs.setString(AppConstants.topItemsMetricKey, 'λίτρα');
      expect(newRepo().readTopItemsMetric(), TopItemsMetric.euros);
    });

    test('round-trip: metric αποθηκεύεται και διαβάζεται', () async {
      final repo = newRepo();
      await repo.saveTopItemsMetric(TopItemsMetric.kilos);
      expect(repo.readTopItemsMetric(), TopItemsMetric.kilos);
    });

    test('γράφει στον SPoT key AppConstants.topItemsMetricKey', () async {
      await newRepo().saveTopItemsMetric(TopItemsMetric.pieces);
      expect(prefs.getString(AppConstants.topItemsMetricKey), 'pieces');
    });

    // ─── readAppLockEnabled/saveAppLockEnabled (§2.3 · 30-09-2026) ─────────
    test('χωρίς τιμή → false (ξεκλείδωτη)', () {
      expect(newRepo().readAppLockEnabled(), isFalse);
    });

    test('round-trip: enabled αποθηκεύεται και διαβάζεται', () async {
      final repo = newRepo();
      await repo.saveAppLockEnabled(true);
      expect(repo.readAppLockEnabled(), isTrue);
      await repo.saveAppLockEnabled(false);
      expect(repo.readAppLockEnabled(), isFalse);
    });

    test('γράφει στον SPoT key AppConstants.appLockEnabledKey', () async {
      await newRepo().saveAppLockEnabled(true);
      expect(prefs.getBool(AppConstants.appLockEnabledKey), isTrue);
    });
  });
}
