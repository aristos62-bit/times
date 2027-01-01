/// Unit tests για το SPoT `AppColors` (core/theme/app_colors.dart) — §1.1/§1.5.
///
/// Απλές const → plain `test()`, χωρίς widget pump (στυλ app_strings_test).
/// Τιμές επαληθευμένες με το DESIGN (§0 seed teal #00897B · §2.1 παλέτες
/// πιτών) και το παράδειγμα χρήσης στο app_feedback_test. Από 01-01-2027
/// (v6): 10 διακριτά ανά brightness + ουδέτερο «Λοιπά» + resolver + capacity.
library;

import 'dart:math' as math;
import 'dart:ui' show Brightness, Color;

import 'package:flutter_test/flutter_test.dart';

import 'package:times/core/constants/app_constants.dart';
import 'package:times/core/theme/app_colors.dart';

void main() {
  group('AppColors', () {
    // ─── Brand (§0 DESIGN) ───────────────────────────────────────────────────
    test('brandSeed = teal #00897B (§0 branding + splash pubspec)', () {
      expect(AppColors.brandSeed, const Color(0xFF00897B));
    });

    // ─── Pie palette (§2.1 · Φάση 5, fix 26-09 · v6 01-01-2027) ─────────────
    test('pieSliceColors: 10 γεμάτα, teal πρώτο (brand §0)', () {
      expect(AppColors.pieSliceColors.length, 10);
      expect(AppColors.pieSliceColors.first, AppColors.brandSeed);
      expect(AppColors.pieSliceColors.toSet().length, 10);
    });

    test('pieSliceColorsDark: 10 διακριτές, καμία ίδια με τη light', () {
      expect(AppColors.pieSliceColorsDark.length, 10);
      expect(AppColors.pieSliceColorsDark.toSet().length, 10);
      for (final dark in AppColors.pieSliceColorsDark) {
        expect(AppColors.pieSliceColors, isNot(contains(dark)));
      }
    });

    test('ουδέτερα «Λοιπά»: διακριτά από παλέτες και μεταξύ τους', () {
      const light = AppColors.pieOthersSliceColor;
      const dark = AppColors.pieOthersSliceColorDark;
      expect(light, const Color(0xFF616161));
      expect(dark, const Color(0xFFBDBDBD));
      expect(light, isNot(dark));
      expect(AppColors.pieSliceColors, isNot(contains(light)));
      expect(AppColors.pieSliceColorsDark, isNot(contains(dark)));
      expect(AppColors.pieSliceColors, isNot(contains(dark)));
      expect(AppColors.pieSliceColorsDark, isNot(contains(light)));
    });

    test('pieSliceColor: brightness, index, modulo και isOthers', () {
      expect(
        AppColors.pieSliceColor(Brightness.light, 0),
        AppColors.brandSeed,
      );
      expect(
        AppColors.pieSliceColor(Brightness.light, 9),
        AppColors.pieSliceColors[9],
      );
      expect(
        AppColors.pieSliceColor(Brightness.light, 10),
        AppColors.pieSliceColors.first,
      );
      expect(
        AppColors.pieSliceColor(Brightness.dark, 3),
        AppColors.pieSliceColorsDark[3],
      );
      expect(
        AppColors.pieSliceColor(Brightness.light, 5, isOthers: true),
        AppColors.pieOthersSliceColor,
      );
      expect(
        AppColors.pieSliceColor(Brightness.dark, 0, isOthers: true),
        AppColors.pieOthersSliceColorDark,
      );
    });

    test('capacity: 10 θέσεις + 1 ουδέτερο καλύπτουν max φέτες + «Λοιπά»', () {
      final maxSlices = math.max(
        AppConstants.pieMaxSlices,
        AppConstants.topItemsLimit,
      );
      expect(maxSlices, 10);
      expect(AppColors.pieSliceColors.length, greaterThanOrEqualTo(maxSlices));
      expect(
        AppColors.pieSliceColorsDark.length,
        greaterThanOrEqualTo(maxSlices),
      );
      // +1 για «Λοιπά»: 11 συνολικά χωρίς επανάληψη χρώματος.
      expect(
        AppColors.pieSliceColors.length + 1,
        greaterThanOrEqualTo(maxSlices + 1),
      );
      expect(
        AppColors.pieSliceColorsDark.length + 1,
        greaterThanOrEqualTo(maxSlices + 1),
      );
    });
  });
}
