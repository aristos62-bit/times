/// SPoT: μορφοποίηση ποσοστού συμμετοχής φέτας πίτας (§2.1 · v6).
///
/// Καθαρό Dart — κανένα Flutter import (όπως `CurrencyTextField.formatCents`
/// και `QuantityTextField.formatQuantity`). Η σύμβαση: ένα δεκαδικό με κόμμα
/// (`33,3%`), βάση `AppConstants.percentDecimalDigits`. Μηδενικό/αρνητικό
/// `part` ή `total` → `0,0%` · θετικό `part` που στρογγυλεύει σε 0 δέκατο →
/// `<0,1%` · `part == total` → `100,0%` · `part > total` → clamp `100,0%` ·
/// `part < total` που στρογγυλεύει σε `100,0%` → cap `99,9%` · non-finite →
/// `0,0%`. Το άθροισμα των εμφανιζόμενων ποσοστών μπορεί να μη βγαίνει
/// ακριβώς 100,0% (αποδεκτό — καμία τεχνητή διόρθωση τελευταίας φέτας).
library;

import '../../core/constants/app_constants.dart';

/// Abstract SPoT namespace — μόνο static helpers, δεν instantiate.
abstract final class PercentFormatter {
  /// Μορφοποιεί το `part / total` ως ποσοστό συμμετοχής (π.χ. `33,3%`).
  static String formatShare(num part, num total) {
    final digits = AppConstants.percentDecimalDigits;
    final scale = _pow10(digits);
    final zero = '0,${'0' * digits}%';
    final full = '100,${'0' * digits}%';
    if (!part.isFinite || !total.isFinite) return zero;
    if (part <= 0 || total <= 0) return zero;
    if (part >= total) return full;
    final share = part / total * 100;
    final tenths = (share * scale).round();
    if (tenths <= 0) return '<0,${'0' * (digits - 1)}1%';
    final capped = tenths >= 100 * scale ? 100 * scale - 1 : tenths;
    final whole = capped ~/ scale;
    final fraction = (capped % scale).toString().padLeft(digits, '0');
    return '$whole,$fraction%';
  }

  /// 10^[digits] ως int (χωρίς `dart:math`/`pow` — ακέραιο scaling).
  static int _pow10(int digits) {
    var value = 1;
    for (var i = 0; i < digits; i++) {
      value *= 10;
    }
    return value;
  }
}
