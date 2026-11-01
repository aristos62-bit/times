/// Unit tests για το SPoT `AppColors` (core/theme/app_colors.dart) — §1.1/§1.5.
///
/// Απλές const → plain `test()`, χωρίς widget pump (στυλ app_strings_test).
/// Τιμές επαληθευμένες με το DESIGN (§0 seed teal #00897B · §2.1 παλέτες
/// πιτών) και το παράδειγμα χρήσης στο app_feedback_test.
library;

import 'dart:ui' show Color;

import 'package:flutter_test/flutter_test.dart';

import 'package:times/core/theme/app_colors.dart';

void main() {
  group('AppColors', () {
    // ─── Brand (§0 DESIGN) ───────────────────────────────────────────────────
    test('brandSeed = teal #00897B (§0 branding + splash pubspec)', () {
      expect(AppColors.brandSeed, const Color(0xFF00897B));
    });

    // ─── Pie palette (§2.1 · Φάση 5, fix 26-09) ─────────────────────────────
    test('pieSliceColors: 8 γεμάτα, teal πρώτο (brand §0)', () {
      expect(AppColors.pieSliceColors.length, 8);
      expect(AppColors.pieSliceColors.first, AppColors.brandSeed);
      expect(AppColors.pieSliceColors.toSet().length, 8);
    });

    test('pieSliceColorsDark: 8 διακριτές, καμία ίδια με τη light', () {
      expect(AppColors.pieSliceColorsDark.length, 8);
      expect(AppColors.pieSliceColorsDark.toSet().length, 8);
      for (final dark in AppColors.pieSliceColorsDark) {
        expect(AppColors.pieSliceColors, isNot(contains(dark)));
      }
    });
  });
}