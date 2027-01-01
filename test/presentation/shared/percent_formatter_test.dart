/// Unit tests — `PercentFormatter.formatShare` (§2.1 · v6 01-01-2027).
///
/// Καθαρό Dart (χωρίς widget pump): 0/αρνητικά, 1/3 & 2/3, `<0,1%`, 100,0%,
/// clamp >100%, cap <100% που στρογγυλεύει σε 100%, κόμμα, όρια στρογγύλευσης.
library;

import 'package:flutter_test/flutter_test.dart';

import 'package:times/presentation/shared/percent_formatter.dart';

void main() {
  group('PercentFormatter.formatShare', () {
    test('μηδενικά/αρνητικά → 0,0%', () {
      expect(PercentFormatter.formatShare(0, 100), '0,0%');
      expect(PercentFormatter.formatShare(-5, 100), '0,0%');
      expect(PercentFormatter.formatShare(50, 0), '0,0%');
      expect(PercentFormatter.formatShare(50, -100), '0,0%');
      expect(PercentFormatter.formatShare(0, 0), '0,0%');
    });

    test('non-finite → 0,0%', () {
      expect(PercentFormatter.formatShare(double.nan, 100), '0,0%');
      expect(PercentFormatter.formatShare(10, double.infinity), '0,0%');
      expect(PercentFormatter.formatShare(double.infinity, 100), '0,0%');
    });

    test('1/3 → 33,3% και 2/3 → 66,7% (με κόμμα)', () {
      expect(PercentFormatter.formatShare(1, 3), '33,3%');
      expect(PercentFormatter.formatShare(2, 3), '66,7%');
    });

    test('πολύ μικρό θετικό → <0,1%', () {
      expect(PercentFormatter.formatShare(1, 10000), '<0,1%');
      expect(PercentFormatter.formatShare(1, 100000), '<0,1%');
    });

    test('part == total → 100,0%', () {
      expect(PercentFormatter.formatShare(100, 100), '100,0%');
      expect(PercentFormatter.formatShare(2.5, 2.5), '100,0%');
      expect(PercentFormatter.formatShare(398, 398), '100,0%');
    });

    test('part > total → clamp 100,0% (ποτέ >100%)', () {
      expect(PercentFormatter.formatShare(120, 100), '100,0%');
      expect(PercentFormatter.formatShare(3, 2), '100,0%');
    });

    test('part < total που στρογγυλεύει 100,0% → cap 99,9%', () {
      expect(PercentFormatter.formatShare(9999, 10000), '99,9%');
      expect(PercentFormatter.formatShare(99999, 100000), '99,9%');
    });

    test('όρια στρογγύλευσης δεκάτου', () {
      // 33.35% → 333.5 δέκατα → round() = 334 → 33,4%.
      expect(PercentFormatter.formatShare(3335, 10000), '33,4%');
      // 33.34% → 333.4 δέκατα → 333 → 33,3%.
      expect(PercentFormatter.formatShare(3334, 10000), '33,3%');
      // 0.05% → 0.5 δέκατο → 1 → 0,1% (όριο του `<0,1%`).
      expect(PercentFormatter.formatShare(1, 2000), '0,1%');
    });

    test('τυπικά μεγέθη πίτας (€/ποσότητα)', () {
      expect(PercentFormatter.formatShare(398, 498), '79,9%');
      expect(PercentFormatter.formatShare(100, 498), '20,1%');
      expect(PercentFormatter.formatShare(2.5, 3.5), '71,4%');
      expect(PercentFormatter.formatShare(1.0, 3.5), '28,6%');
    });
  });
}
