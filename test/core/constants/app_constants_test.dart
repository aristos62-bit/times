/// Unit tests για το SPoT `AppConstants` (core/constants/app_constants.dart) — §1.1.
///
/// Μόνο απλές σταθερές → plain `test()`, χωρίς widget pump (ίδιο στυλ με
/// app_strings_test/app_messages_test/app_errors_test). Τιμές επαληθευμένες
/// με το DESIGN.md (§1.4, §2.0, §2.2, §2.3) κατά την υλοποίηση · επιπλέον
/// invariants (ordering/positiveness) που δεν γράφονται ρητά στο DESIGN αλλά
/// προκύπτουν από τη σημασιολογία των σταθερών.
library;

import 'package:flutter_test/flutter_test.dart';

import 'package:times/core/constants/app_constants.dart';

void main() {
  group('AppConstants', () {
    // ─── Responsive breakpoints (§1.4) ───────────────────────────────────────
    test('mobileMaxWidth = 600 (mobile layout κάτω από αυτό)', () {
      expect(AppConstants.mobileMaxWidth, 600.0);
    });

    test('tabletMaxWidth = 1024 (desktop layout πάνω από αυτό)', () {
      expect(AppConstants.tabletMaxWidth, 1024.0);
    });

    test('breakpoint ordering: mobileMaxWidth < tabletMaxWidth', () {
      expect(
        AppConstants.mobileMaxWidth,
        lessThan(AppConstants.tabletMaxWidth),
        reason: 'Αλλιώς δεν ορίζεται mobile/tablet/desktop ζώνη',
      );
    });

    // ─── Spacing (κλιμακατό) ─────────────────────────────────────────────────
    test('spacing κλίμακα — S/M/L/XL ακριβείς τιμές', () {
      expect(AppConstants.spacingS, 4.0);
      expect(AppConstants.spacingM, 8.0);
      expect(AppConstants.spacingL, 16.0);
      expect(AppConstants.spacingXL, 24.0);
    });

    test('spacing ordering: S < M < L < XL', () {
      final values = [
        AppConstants.spacingS,
        AppConstants.spacingM,
        AppConstants.spacingL,
        AppConstants.spacingXL,
      ];
      for (var i = 0; i < values.length - 1; i++) {
        expect(values[i], lessThan(values[i + 1]));
      }
    });

    // ─── Radius ───────────────────────────────────────────────────────────────
    test('radius κλίμακα — S/M/L ακριβείς τιμές', () {
      expect(AppConstants.radiusS, 8.0);
      expect(AppConstants.radiusM, 12.0);
      expect(AppConstants.radiusL, 16.0);
    });

    test('radius ordering: S < M < L', () {
      final values = [
        AppConstants.radiusS,
        AppConstants.radiusM,
        AppConstants.radiusL,
      ];
      for (var i = 0; i < values.length - 1; i++) {
        expect(values[i], lessThan(values[i + 1]));
      }
    });

    // ─── Search / Autocomplete (§2.2) ────────────────────────────────────────
    test('searchDebounceMillis = 250 (debounce αναζήτησης, §2.0.3)', () {
      expect(AppConstants.searchDebounceMillis, 250);
    });

    test('searchMinChars = 1 (αναζήτηση από το 1ο γράμμα)', () {
      expect(AppConstants.searchMinChars, 1);
    });

    test('searchResultsLimit = 15 (πάνω όριο αποτελεσμάτων, §1.4)', () {
      expect(AppConstants.searchResultsLimit, 15);
    });

    test('searchDropdownMaxHeight = 320 (max height overlay, §2.4)', () {
      expect(AppConstants.searchDropdownMaxHeight, 320.0);
    });

    test('search invariants: debounce > 0, minChars ≥ 1, limit > minChars', () {
      expect(AppConstants.searchDebounceMillis, greaterThan(0));
      expect(AppConstants.searchMinChars, greaterThanOrEqualTo(1));
      expect(AppConstants.searchResultsLimit, greaterThan(AppConstants.searchMinChars));
    });

    // ─── Validation (§2.2) ────────────────────────────────────────────────────
    test('validationMinPrice = 0 (αποκλειστικό κατώτατο)', () {
      expect(AppConstants.validationMinPrice, 0.0);
    });

    test('validationMinQuantity = 0 (αποκλειστικό κατώτατο)', () {
      expect(AppConstants.validationMinQuantity, 0.0);
    });

    test('maxItemNameLength = 100 (όνομα Είδους/Κατηγορίας κλπ)', () {
      expect(AppConstants.maxItemNameLength, 100);
      expect(AppConstants.maxItemNameLength, greaterThan(0));
    });

    test('fieldErrorMaxLines = 3 (inline errorText, §1.4 · 6α)', () {
      expect(AppConstants.fieldErrorMaxLines, 3);
      expect(AppConstants.fieldErrorMaxLines, greaterThanOrEqualTo(2));
    });

    // ─── Numeric / Precision ─────────────────────────────────────────────────

    // ─── Numeric / Precision ─────────────────────────────────────────────────
    test('priceDecimalDigits = 2 (εμφάνιση €)', () {
      expect(AppConstants.priceDecimalDigits, 2);
    });

    test('quantityDecimalDigits = 3 (όριο εισόδου ποσότητας)', () {
      expect(AppConstants.quantityDecimalDigits, 3);
    });

    test('percentDecimalDigits = 1 (ποσοστό φέτας, v6)', () {
      expect(AppConstants.percentDecimalDigits, 1);
      expect(AppConstants.percentDecimalDigits, greaterThan(0));
    });

    test('defaultReceiptQuantity = 1.0 (αρχική ποσότητα γραμμής)', () {
      expect(AppConstants.defaultReceiptQuantity, 1.0);
    });

    test('quantityDecimalDigits > priceDecimalDigits (ποσότητα δεκτική κλασμάτων)', () {
      expect(
        AppConstants.quantityDecimalDigits,
        greaterThan(AppConstants.priceDecimalDigits),
      );
    });

    // ─── Numeric / Limits (Φάση 3 Βήμα 5) ────────────────────────────────────
    test('priceMaxLength = 10 (input limit πεδίου τιμής, Β5)', () {
      expect(AppConstants.priceMaxLength, 10);
    });

    test('quantityMaxLength = 11 (input limit πεδίου ποσότητας, Β5)', () {
      expect(AppConstants.quantityMaxLength, 11);
    });

    test('maxPriceCents = 9999999 (€99.999,99, Β5)', () {
      expect(AppConstants.maxPriceCents, 9999999);
    });

    test('maxQuantity = 1000000.0 (άνω όριο ποσότητας, Β5)', () {
      expect(AppConstants.maxQuantity, 1000000.0);
    });

    test('Β5 limits invariants: όλα > 0 και length ≥ μέγιστο έγκυρο κείμενο', () {
      expect(AppConstants.priceMaxLength, greaterThan(0));
      expect(AppConstants.quantityMaxLength, greaterThan(0));
      expect(AppConstants.maxPriceCents, greaterThan(0));
      expect(AppConstants.maxQuantity, greaterThan(0));
      // Μέγιστο έγκυρο κείμενο τιμής = €99.999,99 → «99999,99» (8 χαρακτήρες).
      expect('99999,99'.length, 8);
      expect(
        AppConstants.priceMaxLength,
        greaterThanOrEqualTo('99999,99'.length),
      );
      // Μέγιστο έγκυρο κείμενο ποσότητας = «1000000,000» (11 χαρακτήρες).
      expect('1000000,000'.length, 11);
      expect(
        AppConstants.quantityMaxLength,
        greaterThanOrEqualTo('1000000,000'.length),
      );
    });

    // ─── Lists / Limits ──────────────────────────────────────────────────────
    test('recentReceiptsLimit = 20 (placeholder λίστα, Φάση 3)', () {
      expect(AppConstants.recentReceiptsLimit, 20);
    });

    test('maxReceiptLines = 100 (καλάθι απόδειξης, §2.2)', () {
      expect(AppConstants.maxReceiptLines, 100);
    });

    test('manageReceiptsLimit = 100 (διαχείριση αποδείξεων, §2.3 · Φάση Β)', () {
      expect(AppConstants.manageReceiptsLimit, 100);
    });

    test('limits invariants: όλα > 0, lines >= items limit', () {
      expect(AppConstants.recentReceiptsLimit, greaterThan(0));
      expect(AppConstants.maxReceiptLines, greaterThan(0));
      expect(AppConstants.maxReceiptLines, greaterThanOrEqualTo(AppConstants.maxItemNameLength));
    });

    // ─── Timing / UX (§2.0.6) ────────────────────────────────────────────────
    test('snackBarDurationSeconds = 4 (AppFeedback, §2.0.6)', () {
      expect(AppConstants.snackBarDurationSeconds, 4);
    });

    test('maxFeedbackLines = 3 (safety net overflow, §1.4)', () {
      expect(AppConstants.maxFeedbackLines, 3);
    });

    test('timing invariants: duration > 0, maxFeedbackLines > 0', () {
      expect(AppConstants.snackBarDurationSeconds, greaterThan(0));
      expect(AppConstants.maxFeedbackLines, greaterThan(0));
    });

    // ─── Date picker (Φάση 3 Βήμα 2) ────────────────────────────────────────
    test('datePickerFirstYear = 2000 (firstDate showDatePicker)', () {
      expect(AppConstants.datePickerFirstYear, 2000);
    });

    test('datePickerLastYear = 2100 (lastDate showDatePicker)', () {
      expect(AppConstants.datePickerLastYear, 2100);
    });

    test('date picker bounds invariant: firstYear < lastYear', () {
      expect(
        AppConstants.datePickerFirstYear,
        lessThan(AppConstants.datePickerLastYear),
        reason: 'Αλλιώς το εύρος ημερομηνιών του picker είναι κενό',
      );
    });

    // ─── Charts (§2.1 · Φάση 5 Βήμα 1) ─────────────────────────────────────
    test('pieMaxSlices = 8 (top-N + Λοιπά, §2.1:183)', () {
      expect(AppConstants.pieMaxSlices, 8);
    });

    test('topItemsLimit = 10 (Top-10 είδη, §2.1:183)', () {
      expect(AppConstants.topItemsLimit, 10);
    });

    test('homeChartConfigKey = «home_chart_config» (§2.1 — SPoT key)', () {
      expect(AppConstants.homeChartConfigKey, 'home_chart_config');
    });

    test('trendChartHeight = 220 (ύψος γραμμής πορείας, §2.1 · 28-09-2026)', () {
      expect(AppConstants.trendChartHeight, 220.0);
    });

    test('trendSelectedItemKey = «home_trend_item_id» (§2.1 Q5 — SPoT key)', () {
      expect(AppConstants.trendSelectedItemKey, 'home_trend_item_id');
    });

    test('topItemsMetricKey = «top_items_metric» (§2.1 · 29-09-2026)', () {
      expect(AppConstants.topItemsMetricKey, 'top_items_metric');
    });

    test('trendMaxPoints = 200 (safety cap πορείας, §2.1 Q4)', () {
      expect(AppConstants.trendMaxPoints, 200);
      expect(AppConstants.trendMaxPoints, greaterThan(0));
    });

    // ─── Statistics (§2.3 · 28-09-2026) ─────────────────────────────────────
    test('statsFileNamePattern — template ονομασίας (§2.3)', () {
      expect(
        AppConstants.statsFileNamePattern,
        'times_stats_yyyyMMdd_HHmmss',
      );
    });

    test('statsTableMaxRows = 200 (safety cap καρτέλας, §2.3)', () {
      expect(AppConstants.statsTableMaxRows, 200);
      expect(AppConstants.statsTableMaxRows, greaterThan(0));
    });

    test('pieFallbackMaxWidth = 300 (fallback πίνακα, §1.4)', () {
      expect(AppConstants.pieFallbackMaxWidth, 300.0);
    });

    test('chart limits invariants: όλα > 0', () {
      expect(AppConstants.pieMaxSlices, greaterThan(0));
      expect(AppConstants.topItemsLimit, greaterThan(0));
      expect(AppConstants.pieChartHeight, greaterThan(0));
      expect(AppConstants.pieFallbackMaxWidth, greaterThan(0));
    });

    test('pieDepthRatio = 0.12 + pieTiltRatio = 0.5 (§2.1 · Βήμα 4)', () {
      expect(AppConstants.pieDepthRatio, 0.12);
      expect(AppConstants.pieTiltRatio, 0.5);
    });

    test('pie ratios invariants: κλάσματα (0, 1]', () {
      expect(AppConstants.pieDepthRatio, greaterThan(0));
      expect(AppConstants.pieDepthRatio, lessThanOrEqualTo(1));
      expect(AppConstants.pieTiltRatio, greaterThan(0));
      expect(AppConstants.pieTiltRatio, lessThanOrEqualTo(1));
    });

    test('pieHorizontalFitRatio = 0.92 + pieVerticalFitRatio = 0.96 (v6)', () {
      expect(AppConstants.pieHorizontalFitRatio, 0.92);
      expect(AppConstants.pieVerticalFitRatio, 0.96);
    });

    test('pie fit ratios invariants: κλάσματα (0, 1]', () {
      expect(AppConstants.pieHorizontalFitRatio, greaterThan(0));
      expect(AppConstants.pieHorizontalFitRatio, lessThanOrEqualTo(1));
      expect(AppConstants.pieVerticalFitRatio, greaterThan(0));
      expect(AppConstants.pieVerticalFitRatio, lessThanOrEqualTo(1));
    });

    // ─── Backup (§2.3) ───────────────────────────────────────────────────────
    test('backupFileNamePattern — template ονομασίας (§2.3)', () {
      expect(AppConstants.backupFileNamePattern, 'times_backup_yyyyMMdd_HHmmss');
    });

    // ─── Theme (§2.3:270 · Φάση 4 Βήμα 1) ────────────────────────────────────
    test('themeModeKey = «theme_mode» (§2.3:270 — SPoT key SharedPreferences)', () {
      expect(AppConstants.themeModeKey, 'theme_mode');
    });

    test('backupFileNamePattern — φέρνει τα απαραίτητα τμήματα ημερομηνίας/ώρας', () {
      final p = AppConstants.backupFileNamePattern;
      expect(p, contains('times_backup_'));
      expect(p, contains('yyyy'));
      expect(p, contains('MM'));
      expect(p, contains('dd'));
      expect(p, contains('HH'));
      expect(p, contains('mm'));
      expect(p, contains('ss'));
    });

    // ─── Καθολικός έλεγχος ποιότητας (ίδιο pattern με app_errors_test) ───────
    test('κανένα string μη-κενό, χωρίς whitespace στα άκρα, χωρίς \\n', () {
      for (final text in _allConstStrings) {
        expect(text, isNotEmpty, reason: 'Βρέθηκε κενό string');
        expect(text, text.trim(), reason: 'Whitespace στα άκρα: «$text»');
        expect(text.contains('\n'), isFalse, reason: 'Αλλαγή γραμμής: «$text»');
      }
    });
  });
}

/// Χειροκίνητα συντηρούμενη λίστα — προστίθεται κάθε νέο String const μέλος.
/// Χρησιμοποιείται μόνο από τον καθολικό έλεγχο ποιότητας.
const List<String> _allConstStrings = [
  AppConstants.backupFileNamePattern,
  AppConstants.themeModeKey,
  AppConstants.homeChartConfigKey,
  AppConstants.trendSelectedItemKey,
  AppConstants.topItemsMetricKey,
  AppConstants.statsFileNamePattern,
];