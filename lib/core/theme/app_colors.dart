/// SPoT: Χρωματική παλέτα — brand color + πίτες Φάσης 5.
/// Τα χρώματα δηλώνονται ΜΟΝΟ εδώ και ενσωματώνονται στο ColorScheme (§1.5)
/// — ποτέ raw Color σε widgets.
library;

import 'dart:ui' show Brightness, Color;

/// Abstract SPoT namespace — μόνο σταθερές, δεν instantiate (pattern AppConstants).
abstract final class AppColors {
  // ─── Brand (§0 DESIGN — teal, ταυτίζεται με splash §3 pubspec) ─────────────
  /// Seed του ColorScheme. Ήδη σε 2+ σημεία (§0 branding + app_feedback_test.dart).
  static const Color brandSeed = Color(0xFF00897B);

  // ─── Pie palette (§2.1 · Φάση 5) ──────────────────────────────────────────
  // Γεμάτα, διακριτά χρώματα φετών (όχι παστέλ containers — fix 26-09: οι
  // container αποχρώσεις ήταν αχνές). Teal πρώτο (brand §0) · dark λίστα με
  // ανοιχτές εκδοχές για κοντράστ σε σκούρο φόντο (§1.5). 10 θέσεις + 1
  // ουδέτερο «Λοιπά» = 11 → καλύπτουν max 8+1 και Top-10+1 χωρίς επαναλήψεις
  // (01-01-2027, v6). Κυκλική χρήση αμυντικά μέσω `pieSliceColor`.
  static const List<Color> pieSliceColors = [
    Color(0xFF00897B), // teal brand
    Color(0xFF1565C0), // μπλε
    Color(0xFFEF6C00), // πορτοκαλί
    Color(0xFF6A1B9A), // μοβ
    Color(0xFFC62828), // κόκκινο
    Color(0xFF558B2F), // πράσινο
    Color(0xFF795548), // καφέ
    Color(0xFF455A64), // γκρι-μπλε
    Color(0xFFAD1457), // φούξια
    Color(0xFFF9A825), // χρυσό/κίτρινο
  ];

  /// Dark εκδοχές παλέτας πιτών (ανοιχτές — κοντράστ σε σκούρο φόντο).
  static const List<Color> pieSliceColorsDark = [
    Color(0xFF4DB6AC),
    Color(0xFF64B5F6),
    Color(0xFFFFB74D),
    Color(0xFFCE93D8),
    Color(0xFFE57373),
    Color(0xFFAED581),
    Color(0xFFBCAAA4),
    Color(0xFFB0BEC5),
    Color(0xFFF48FB1),
    Color(0xFFFFE082),
  ];

  // Ουδέτερο «Λοιπά» — διαφορετικό από τα 10 (όχι blue-grey, υπάρχει ήδη).
  static const Color pieOthersSliceColor = Color(0xFF616161);
  static const Color pieOthersSliceColorDark = Color(0xFFBDBDBD);

  /// Χρώμα φέτας [index] για το τρέχον [brightness] — το ουδέτερο όταν
  /// [isOthers] (τελευταία φέτα με label `AppStrings.othersSliceLabel`).
  /// Modulo μόνο αμυντικά· δεν χρειάζεται Flutter import (Brightness: dart:ui).
  static Color pieSliceColor(
    Brightness brightness,
    int index, {
    bool isOthers = false,
  }) {
    final dark = brightness == Brightness.dark;
    if (isOthers) {
      return dark ? pieOthersSliceColorDark : pieOthersSliceColor;
    }
    final palette = dark ? pieSliceColorsDark : pieSliceColors;
    return palette[index % palette.length];
  }
}