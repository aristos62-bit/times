/// Υλοποίηση του [CartDraftRepository] πάνω σε SharedPreferences (#5).
///
/// Οι εγγραφές σειριοποιούνται (`_queue`) ώστε save/clear να εκτελούνται με
/// τη σειρά που ζητήθηκαν· κανένα throw προς τον καλούντα (log + swallow).
/// Το χαλασμένο JSON σβήνεται κατά την ανάγνωση (αυτο-ίαση) με log `[UI]`.
library;

import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/app_constants.dart';
import '../../core/logging/app_logger.dart';
import '../models/cart_draft.dart';
import 'cart_draft_repository.dart';

final class CartDraftRepositoryImpl implements CartDraftRepository {
  CartDraftRepositoryImpl(this._prefs);

  final SharedPreferences _prefs;

  /// Αλυσίδα εγγραφών: εκτελούνται με τη σειρά που ζητήθηκαν.
  Future<void> _queue = Future<void>.value();

  @override
  CartDraft? read() {
    try {
      final raw = _prefs.getString(AppConstants.cartDraftKey);
      if (raw == null) return null;
      final draft = CartDraft.fromJson(jsonDecode(raw));
      if (draft != null) return draft;
      AppLogger.error(LogTag.ui, 'Άκυρο προσχέδιο καλαθιού — διαγραφή');
    } catch (e, s) {
      AppLogger.error(LogTag.ui, 'Ανάγνωση προσχεδίου απέτυχε', e, s);
    }
    unawaited(clear());
    return null;
  }

  @override
  Future<void> save(CartDraft draft) => draft.lines.isEmpty
      ? clear()
      : _enqueue(
          () => _prefs.setString(
            AppConstants.cartDraftKey,
            jsonEncode(draft.toJson()),
          ),
        );

  @override
  Future<void> clear() =>
      _enqueue(() => _prefs.remove(AppConstants.cartDraftKey));

  Future<void> _enqueue(Future<bool> Function() write) {
    return _queue = _queue.then((_) async {
      try {
        if (!await write()) {
          AppLogger.error(LogTag.db, 'Εγγραφή προσχεδίου απορρίφθηκε');
        }
      } catch (e, s) {
        AppLogger.error(LogTag.db, 'Εγγραφή προσχεδίου απέτυχε', e, s);
      }
    });
  }
}
