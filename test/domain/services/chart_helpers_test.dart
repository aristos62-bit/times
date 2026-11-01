/// Unit tests για τους pure helpers `chart_helpers.dart`
/// (§2.1 · Φάση 5 Βήμα 3) — `resolvePeriodRange` + `toChartSlices`.
///
/// Καθαροί/σύγχρονοι → plain `test()`, χωρίς providers/DB (στυλ validators).
library;

import 'package:flutter_test/flutter_test.dart';

import 'package:times/core/constants/app_enums.dart';
import 'package:times/domain/services/chart_helpers.dart';

void main() {
  group('resolvePeriodRange', () {
    final now = DateTime(2026, 9, 16, 15, 30); // Τετάρτη

    test('day: ημέρα now (00:00 → +1)', () {
      final range = resolvePeriodRange(PeriodType.day, now: now);
      expect(range.from, DateTime(2026, 9, 16));
      expect(range.to, DateTime(2026, 9, 17));
    });

    test('week: Δευτέρα → +7 (now Τετάρτη)', () {
      final range = resolvePeriodRange(PeriodType.week, now: now);
      expect(range.from, DateTime(2026, 9, 14));
      expect(range.to, DateTime(2026, 9, 21));
    });

    test('week: Κυριακή ανήκει στην ίδια εβδομάδα (Δευτέρα)', () {
      final sunday = DateTime(2026, 9, 20, 23, 59);
      final range = resolvePeriodRange(PeriodType.week, now: sunday);
      expect(range.from, DateTime(2026, 9, 14));
      expect(range.to, DateTime(2026, 9, 21));
    });

    test('week: Δευτέρα → εαυτή (weekday edge)', () {
      final monday = DateTime(2026, 9, 14, 8);
      final range = resolvePeriodRange(PeriodType.week, now: monday);
      expect(range.from, DateTime(2026, 9, 14));
    });

    test('month: 1η → 1η επομένου', () {
      final range = resolvePeriodRange(PeriodType.month, now: now);
      expect(range.from, DateTime(2026, 9, 1));
      expect(range.to, DateTime(2026, 10, 1));
    });

    test('month: Δεκέμβριος → Ιανουάριος επόμενου έτους', () {
      final range = resolvePeriodRange(
        PeriodType.month,
        now: DateTime(2026, 12, 15),
      );
      expect(range.from, DateTime(2026, 12, 1));
      expect(range.to, DateTime(2027, 1, 1));
    });

    test('year: 1η Ιαν → 1η Ιαν επομένου', () {
      final range = resolvePeriodRange(PeriodType.year, now: now);
      expect(range.from, DateTime(2026, 1, 1));
      expect(range.to, DateTime(2027, 1, 1));
    });

    test('custom: ολόκληρες μέρες (to = επομένη customTo)', () {
      final range = resolvePeriodRange(
        PeriodType.custom,
        customFrom: DateTime(2026, 1, 10, 14),
        customTo: DateTime(2026, 1, 12, 9),
        now: now,
      );
      expect(range.from, DateTime(2026, 1, 10));
      expect(range.to, DateTime(2026, 1, 13));
    });

    test('custom ίδια μέρα → μία ημέρα', () {
      final range = resolvePeriodRange(
        PeriodType.custom,
        customFrom: DateTime(2026, 1, 10),
        customTo: DateTime(2026, 1, 10),
        now: now,
      );
      expect(range.from, DateTime(2026, 1, 10));
      expect(range.to, DateTime(2026, 1, 11));
    });

    test('custom null → άδειο (from == to, §2.1:185)', () {
      final range = resolvePeriodRange(PeriodType.custom, now: now);
      expect(range.from, range.to);
    });

    test('custom from > to → άδειο (defensive)', () {
      final range = resolvePeriodRange(
        PeriodType.custom,
        customFrom: DateTime(2026, 2, 1),
        customTo: DateTime(2026, 1, 1),
        now: now,
      );
      expect(range.from, range.to);
    });

    group('DST (Europe/Athens · 01-10-2026)', () {
    // ΣΗΜ.: σε UTC αυτά περνάνε και με `Duration` (midnight+24h == midnight).
    // Δαγκώνουν ΜΟΝΟ σε ζώνη με DST (τοπικά: GTB· αλλού `TZ=Europe/Athens
    // flutter test`). 29-03-2026 = 23ωρη (επόμενη 28-03-2027) ·
    // 25-10-2026 = 25ωρη.
    test('day στην 23ωρη: to = μεσάνυχτα (όχι 01:00)', () {
      final range = resolvePeriodRange(
        PeriodType.day,
        now: DateTime(2026, 3, 29, 10),
      );
      expect(range.from, DateTime(2026, 3, 29));
      expect(range.to, DateTime(2026, 3, 30));
      expect(range.to.hour, 0);
    });

    test('day στην 25ωρη: to = επομένη (όχι 23:00 ίδιας)', () {
      final range = resolvePeriodRange(
        PeriodType.day,
        now: DateTime(2026, 10, 25, 10),
      );
      expect(range.from, DateTime(2026, 10, 25));
      expect(range.to, DateTime(2026, 10, 26));
      expect(range.to.hour, 0);
    });

    test('week που περιέχει την 23ωρη: end μεσάνυχτα (όχι 01:00)', () {
      // now Τετάρτη 25-03: start Δευτέρα 23-03 (το subtract δεν διασχίζει
      // μετάβαση — οι μεταβάσεις είναι Κυριακές· το end +7 τη διασχίζει).
      final range = resolvePeriodRange(
        PeriodType.week,
        now: DateTime(2026, 3, 25, 10),
      );
      expect(range.from, DateTime(2026, 3, 23));
      expect(range.to, DateTime(2026, 3, 30));
      expect(range.to.hour, 0);
    });

    test('custom που τελειώνει στην 23ωρη: to = επομένη μεσάνυχτα', () {
      final range = resolvePeriodRange(
        PeriodType.custom,
        customFrom: DateTime(2026, 3, 27),
        customTo: DateTime(2026, 3, 29),
        now: now,
      );
      expect(range.from, DateTime(2026, 3, 27));
      expect(range.to, DateTime(2026, 3, 30));
      expect(range.to.hour, 0);
    });
  });
  });

  group('toChartSlices', () {
    List<({String name, int total})> rows(List<int> totals) => [
          for (var i = 0; i < totals.length; i++)
            (name: 'N$i', total: totals[i]),
        ];

    test('κενή λίστα → [] · limit <= 0 → []', () {
      expect(
        toChartSlices(
          rows([]),
          labelOf: (r) => r.name,
          totalOf: (r) => r.total,
          limit: 8,
          othersLabel: 'Λοιπά',
        ),
        isEmpty,
      );
      expect(
        toChartSlices(
          rows([10]),
          labelOf: (r) => r.name,
          totalOf: (r) => r.total,
          limit: 0,
          othersLabel: 'Λοιπά',
        ),
        isEmpty,
      );
    });

    test('λιγότερες από limit → όλες, χωρίς «Λοιπά»', () {
      final slices = toChartSlices(
        rows([30, 20]),
        labelOf: (r) => r.name,
        totalOf: (r) => r.total,
        limit: 8,
        othersLabel: 'Λοιπά',
      );
      expect(slices.map((s) => s.totalCents), [30, 20]);
    });

    test('ακριβώς limit → όλες, χωρίς «Λοιπά»', () {
      final slices = toChartSlices(
        rows([30, 20]),
        labelOf: (r) => r.name,
        totalOf: (r) => r.total,
        limit: 2,
        othersLabel: 'Λοιπά',
      );
      expect(slices.length, 2);
      expect(slices.any((s) => s.label == 'Λοιπά'), isFalse);
    });

    test('περισσότερες → top-N + «Λοιπά» με ΑΚΡΙΒΕΣ υπόλοιπο', () {
      final slices = toChartSlices(
        rows([50, 40, 30, 20, 10]),
        labelOf: (r) => r.name,
        totalOf: (r) => r.total,
        limit: 2,
        othersLabel: 'Λοιπά',
      );
      expect(slices.map((s) => s.label), ['N0', 'N1', 'Λοιπά']);
      expect(slices.last.totalCents, 30 + 20 + 10);
    });

    test('άθροισμα φετών = άθροισμα γραμμών (τίποτα δεν χάνεται)', () {
      const totals = [50, 40, 30, 20, 10, 5, 1];
      final slices = toChartSlices(
        rows(totals),
        labelOf: (r) => r.name,
        totalOf: (r) => r.total,
        limit: 3,
        othersLabel: 'Λοιπά',
      );
      final sum = slices.fold<int>(0, (acc, s) => acc + s.totalCents);
      expect(sum, totals.reduce((a, b) => a + b));
    });
  });

  group('toQtySlices (§2.1 · 29-09-2026 — mirror για doubles)', () {
    List<({String name, double qty})> rows(List<double> qtys) => [
          for (var i = 0; i < qtys.length; i++)
            (name: 'N$i', qty: qtys[i]),
        ];

    test('κενή λίστα → [] · limit <= 0 → []', () {
      expect(
        toQtySlices(
          rows([]),
          labelOf: (r) => r.name,
          qtyOf: (r) => r.qty,
          limit: 10,
          othersLabel: 'Λοιπά',
        ),
        isEmpty,
      );
      expect(
        toQtySlices(
          rows([1.5]),
          labelOf: (r) => r.name,
          qtyOf: (r) => r.qty,
          limit: 0,
          othersLabel: 'Λοιπά',
        ),
        isEmpty,
      );
    });

    test('λιγότερες από limit → όλες, χωρίς «Λοιπά»', () {
      final slices = toQtySlices(
        rows([2.5, 0.456]),
        labelOf: (r) => r.name,
        qtyOf: (r) => r.qty,
        limit: 10,
        othersLabel: 'Λοιπά',
      );
      expect([for (final s in slices) s.qty], [2.5, 0.456]);
    });

    test('περισσότερες → top-N + «Λοιπά» με ΑΚΡΙΒΕΣ υπόλοιπο', () {
      final slices = toQtySlices(
        rows([5, 4, 3, 2, 1]),
        labelOf: (r) => r.name,
        qtyOf: (r) => r.qty,
        limit: 2,
        othersLabel: 'Λοιπά',
      );
      expect(slices.map((s) => s.label), ['N0', 'N1', 'Λοιπά']);
      expect(slices.last.qty, 3 + 2 + 1);
    });

    test('άθροισμα φετών = άθροισμα γραμμών (τίποτα δεν χάνεται)', () {
      const qtys = [5.5, 4.25, 3.125, 2.0, 1.0, 0.5];
      final slices = toQtySlices(
        rows(qtys),
        labelOf: (r) => r.name,
        qtyOf: (r) => r.qty,
        limit: 3,
        othersLabel: 'Λοιπά',
      );
      final sum = slices.fold<double>(0, (acc, s) => acc + s.qty);
      expect(sum, qtys.reduce((a, b) => a + b));
    });
  });

  // ─── Ετήσια πορεία αγορών (§2.1 · 31-10-2026 — 7ο γράφημα) ───────────────
  group('toMonthlySeries', () {
    test('κενό map → 12 σημεία στο 0 (πάντα 12, απόφαση Α)', () {
      final series = toMonthlySeries(const {});
      expect(series, hasLength(12));
      expect([for (final p in series) p.month], [for (var m = 1; m <= 12; m++) m]);
      expect(series.every((p) => p.totalCents == 0), isTrue);
    });

    test('σπάνια δεδομένα → γεμίζει τους υπόλοιπους μήνες με 0', () {
      final series = toMonthlySeries(const {3: 1200, 12: 500});
      expect(series[2], (month: 3, totalCents: 1200));
      expect(series[11], (month: 12, totalCents: 500));
      expect(series[0], (month: 1, totalCents: 0));
      expect(series[11].month, 12);
    });

    test('άγνωστα κλειδιά (0, 13) αγνοούνται (defensive)', () {
      final series = toMonthlySeries(const {0: 999, 13: 888, 6: 7});
      expect(series.length, 12);
      expect(annualTotalCents(series), 7);
    });
  });

  group('hasAnyPurchase / annualTotalCents', () {
    test('όλα μηδέν → false · ένα θετικό → true', () {
      final empty = toMonthlySeries(const {});
      expect(hasAnyPurchase(empty), isFalse);
      final one = toMonthlySeries(const {8: 1});
      expect(hasAnyPurchase(one), isTrue);
    });

    test('άθροισμα έτους exact (int-only)', () {
      final series = toMonthlySeries(const {1: 100, 2: 250, 12: 7});
      expect(annualTotalCents(series), 357);
    });
  });
}
