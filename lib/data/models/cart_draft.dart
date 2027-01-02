/// Προσχέδιο καλαθιού νέας απόδειξης (#5 · 02-01-2027).
///
/// Αποθηκεύονται ΜΟΝΟ ids και αριθμοί — ονόματα/μονάδες ξαναδιαβάζονται από
/// τη βάση στη φόρτωση (ώστε μετονομασίες να φαίνονται αυτόματα και
/// διαγραμμένα είδη να εντοπίζονται). Το μοντέλο ελέγχει ΜΟΝΟ σχήμα/τύπους·
/// οι κανόνες τιμών/ποσοτήτων ανήκουν στον `ReceiptValidator` (SPoT) και
/// εφαρμόζονται στη φόρτωση (coordinator).
library;

import '../../core/utils/dates.dart';

/// Μία γραμμή του προσχεδίου.
final class CartDraftLine {
  const CartDraftLine({
    required this.itemId,
    required this.unitId,
    required this.quantity,
    required this.priceCents,
    this.discountCents = 0,
    this.enteredTotalCents,
  });

  final int itemId;
  final int unitId;
  final double quantity;
  final int priceCents;
  final int discountCents;

  /// Snapshot συνόλου για προβολή (display-only)· αρνητικό → `null`.
  final int? enteredTotalCents;

  /// `null` όταν η γραμμή είναι χαλασμένη (παραλείπεται μόνο αυτή).
  static CartDraftLine? fromJson(Object? json) {
    if (json is! Map) return null;
    final itemId = json['itemId'];
    final unitId = json['unitId'];
    final quantity = json['quantity'];
    final priceCents = json['priceCents'];
    final discountCents = json['discountCents'];
    final total = json['enteredTotalCents'];
    if (itemId is! int ||
        unitId is! int ||
        quantity is! num ||
        priceCents is! int ||
        discountCents is! int ||
        (total != null && total is! int)) {
      return null;
    }
    return CartDraftLine(
      itemId: itemId,
      unitId: unitId,
      quantity: quantity.toDouble(),
      priceCents: priceCents,
      discountCents: discountCents,
      enteredTotalCents: total is int && total >= 0 ? total : null,
    );
  }

  Map<String, Object?> toJson() => {
    'itemId': itemId,
    'unitId': unitId,
    'quantity': quantity,
    'priceCents': priceCents,
    'discountCents': discountCents,
    'enteredTotalCents': enteredTotalCents,
  };
}

/// Ολόκληρο το προσχέδιο (ημερομηνία + προαιρετικός προμηθευτής + γραμμές).
final class CartDraft {
  const CartDraft({
    required this.date,
    required this.lines,
    this.supplierId,
    this.skippedLines = 0,
  });

  /// Έκδοση μορφής JSON.
  static const int version = 1;

  final DateTime date;
  final int? supplierId;
  final List<CartDraftLine> lines;

  /// Χαλασμένες γραμμές που παραλείφθηκαν (δεν αποθηκεύεται).
  final int skippedLines;

  /// `null` όταν το σύνολο είναι άχρηστο (λάθος σχήμα/έκδοση/τύποι).
  static CartDraft? fromJson(Object? json) {
    if (json is! Map) return null;
    final rawVersion = json['version'];
    if (rawVersion is! int || rawVersion != version) return null;
    final rawDate = json['date'];
    final rawLines = json['lines'];
    final supplierId = json['supplierId'];
    if (rawDate is! String ||
        rawLines is! List ||
        (supplierId != null && supplierId is! int)) {
      return null;
    }
    final date = DateTime.tryParse(rawDate);
    if (date == null) return null;
    final lines = [
      for (final raw in rawLines) ?CartDraftLine.fromJson(raw),
    ];
    return CartDraft(
      date: dayOnly(date),
      supplierId: supplierId as int?,
      lines: lines,
      skippedLines: rawLines.length - lines.length,
    );
  }

  Map<String, Object?> toJson() => {
    'version': version,
    'date': date.toIso8601String(),
    'supplierId': supplierId,
    'lines': [for (final line in lines) line.toJson()],
  };
}
