/// Συμβόλαιο αποθήκευσης του προσχεδίου καλαθιού (#5 · 02-01-2027).
library;

import '../models/cart_draft.dart';

abstract interface class CartDraftRepository {
  /// Σύγχρονη ανάγνωση (memory-read από SharedPreferences).
  /// `null` = δεν υπάρχει ή ήταν χαλασμένο — το χαλασμένο σβήνεται αυτόματα.
  CartDraft? read();

  /// Αποθήκευση (σειριοποιημένη, ποτέ throw). Κενό προσχέδιο → διαγραφή.
  Future<void> save(CartDraft draft);

  /// Διαγραφή (σειριοποιημένη, ποτέ throw).
  Future<void> clear();
}
