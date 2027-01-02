/// Συντονιστής προσχεδίου καλαθιού νέας απόδειξης (#5 · 02-01-2027).
///
/// Ξεχωριστό αρχείο από τον `ReceiptFormController` (όριο 500 γραμμών —
/// κανόνας 7 AGENTS). Ρόλοι:
///   * `startLoad` (μετά το build): sync `read()` από SharedPreferences →
///     async επίλυση ids από τη βάση (είδη/μονάδες/προμηθευτής) → επικύρωση
///     κάθε γραμμής με το SPoT `ReceiptValidator.validateLine` + όριο
///     `maxReceiptLines` → εφαρμογή state + επανα-αποθήκευση «καθαρού»
///     προσχεδίου (ώστε το `skippedLines` να μη ξαναϋπολογίζεται).
///   * `onChanged` (κάθε μετάλλαξη φόρμας): γράφει προσχέδιο ΜΟΝΟ μετά τη
///     φόρτωση και εκτός edit mode· άδειες γραμμές → διαγραφή.
///   * `onReset`/`onEditLoaded`: σβήνει το persisted προσχέδιο. Το
///     `loadReceiptForEdit` σβήνει ΜΟΝΟ αφού πετύχει (`onEditLoaded`).
///   * `_revision` (generation counter): κάθε μετάλλαξη/έναρξη edit/reset
///     ακυρώνει pending φόρτωση. Όσο `!_loaded` καμία εγγραφή/διαγραφή (η
///     άδεια φόρμα δεν σβήνει το προσχέδιο).
///   * `removeLinesForItem`: in-session διαγραφή είδους → αφαίρεση άκυρων
///     γραμμών από το καλάθι + notice για SnackBar.
/// Σημειώσεις για SnackBar: consume-once getters (`takeRestoreSkipped`,
/// `takeRemovedCount`) — τους καλεί η σελίδα (ποτέ ο controller).
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/logging/app_logger.dart';
import '../../../data/models/cart_draft.dart';
import '../../../data/providers/cart_draft_providers.dart';
import '../../../data/providers/database_providers.dart';
import '../../../data/repositories/cart_draft_repository.dart';
import '../../../domain/validators/receipt_validator.dart';
import '../state/receipt_form_state.dart';

/// Ρυθμίζει φόρτωση/αποθήκευση/καθαρισμό του προσχεδίου για τη φόρμα.
class CartDraftCoordinator {
  /// [applyState]/[readState] γεφυρώνουν το state του controller (setter/getter).
  CartDraftCoordinator(
    this._ref,
    this._applyState,
    this._readState,
  );

  final Ref _ref;
  final void Function(ReceiptFormState) _applyState;
  final ReceiptFormState Function() _readState;

  CartDraftRepository? _repo;

  /// `true` όταν ολοκληρώθηκε η αρχική φόρτωση (ή δεν υπάρχει repo).
  bool _loaded = false;

  /// Αυξάνεται σε κάθε μετάλλαξη/reset/έναρξη edit — ακυρώνει pending load.
  int _revision = 0;

  /// Πόσες άκυρες γραμμές παραλείφθηκαν στην τελευταία επαναφορά (null = καμία).
  int? _restoreSkipped;

  /// Γραμμές που αφαιρέθηκαν λόγω διαγραφής είδους (consume-once).
  int _removedCount = 0;

  /// Φορτώνει το προσχέδιο· καλείται μία φορά μετά το build του controller.
  void startLoad() {
    try {
      _repo = _ref.read(cartDraftRepositoryProvider);
    } catch (e, s) {
      _loaded = true;
      AppLogger.error(LogTag.ui, 'Προσχέδιο: repository μη διαθέσιμο', e, s);
      return;
    }
    final repo = _repo!;
    final draft = repo.read();
    if (draft == null || draft.lines.isEmpty) {
      _loaded = true;
      if (draft != null) unawaited(repo.clear());
      return;
    }
    unawaited(_restore(repo, draft, _revision));
  }

  /// Επαναφορά: επίλυση από DB + επικύρωση + εφαρμογή + καθαρή επαν-αποθήκευση.
  Future<void> _restore(
    CartDraftRepository repo,
    CartDraft draft,
    int rev,
  ) async {
    try {
      final supplierId = draft.supplierId;
      final supplier = supplierId == null
          ? null
          : await _ref.read(supplierRepositoryProvider).getById(supplierId);
      if (!_ref.mounted) return;
      final itemRepo = _ref.read(itemRepositoryProvider);
      final unitRepo = _ref.read(unitRepositoryProvider);
      final lines = <DraftReceiptLine>[];
      var skipped = 0;
      for (final l in draft.lines) {
        if (lines.length >= AppConstants.maxReceiptLines) {
          skipped++;
          continue;
        }
        final item = await itemRepo.getById(l.itemId);
        if (!_ref.mounted) return;
        final unit = await unitRepo.getById(l.unitId);
        if (!_ref.mounted) return;
        if (item == null || unit == null) {
          skipped++;
          continue;
        }
        final error = ReceiptValidator.validateLine(
          quantity: l.quantity,
          priceCents: l.priceCents,
          discountCents: l.discountCents,
          allowsDecimal: unit.allowsDecimal,
        );
        if (error != null) {
          skipped++;
          continue;
        }
        lines.add(
          DraftReceiptLine(
            itemId: item.id,
            unitId: unit.id,
            quantity: l.quantity,
            priceCents: l.priceCents,
            discountCents: l.discountCents,
            itemName: item.name,
            unitAbbreviation: unit.abbreviation,
            unitAllowsDecimal: unit.allowsDecimal,
            enteredTotalCents: l.enteredTotalCents,
          ),
        );
      }
      if (!_ref.mounted) return;
      if (_revision != rev) {
        // Μεσολάβησε αλλαγή/reset/edit: το αποτέλεσμα πετιέται. Αν ο χρήστης
        // πρόσθεσε ήδη γραμμές, γράφονται τώρα· αλλιώς το παλιό προσχέδιο μένει.
        _loaded = true;
        final current = _readState();
        if (current.editingId == null && current.draftLines.isNotEmpty) {
          _persist(repo, current);
        }
        return;
      }
      _loaded = true;
      if (lines.isEmpty) {
        unawaited(repo.clear());
        return;
      }
      _restoreSkipped = skipped;
      final restored = ReceiptFormState(
        date: draft.date,
        supplier: supplier,
        draftLines: lines,
      );
      _applyState(restored);
      _persist(repo, restored);
      AppLogger.info(
        LogTag.ui,
        'Επαναφορά προσχεδίου καλαθιού (${lines.length} γραμμές, $skipped εκτός)',
      );
    } catch (e, s) {
      if (_ref.mounted) _loaded = true;
      AppLogger.error(LogTag.ui, 'Φόρτωση προσχεδίου καλαθιού απέτυχε', e, s);
    }
  }

  /// Μετά από μετάλλαξη φόρμας (ημερομηνία/προμηθευτής/γραμμές).
  void onChanged(ReceiptFormState state) {
    _revision++;
    if (!_loaded || state.editingId != null) return;
    final repo = _repo;
    if (repo != null) _persist(repo, state);
  }

  /// `resetForm` (exit-«Ναι», save, restore, cancel edit): σβήνει προσχέδιο.
  void onReset() {
    _revision++;
    _loaded = true;
    final repo = _repo;
    if (repo != null) unawaited(repo.clear());
  }

  /// Έναρξη `loadReceiptForEdit`: ακυρώνει pending φόρτωση προσχεδίου.
  void onEditStarted() => _revision++;

  /// Επιτυχής `loadReceiptForEdit`: το προσχέδιο σβήνεται ΜΟΝΟ τώρα.
  void onEditLoaded() {
    _revision++;
    _loaded = true;
    final repo = _repo;
    if (repo != null) unawaited(repo.clear());
  }

  /// Αφαιρεί γραμμές διαγραμμένου είδους (in-session) + notice SnackBar.
  void removeLinesForItem(int itemId) {
    final current = _readState();
    final kept = [
      for (final l in current.draftLines)
        if (l.itemId != itemId) l,
    ];
    final removed = current.draftLines.length - kept.length;
    if (removed == 0) return;
    _revision++;
    _removedCount += removed;
    final next = current.copyWith(draftLines: kept);
    _applyState(next);
    if (_loaded && next.editingId == null) {
      final repo = _repo;
      if (repo != null) _persist(repo, next);
    }
    AppLogger.info(
      LogTag.ui,
      'Αφαίρεση $removed γραμμών καλαθιού (διαγραφή είδους #$itemId)',
    );
  }

  /// Γραμμές που παραλείφθηκαν στην επαναφορά (null = δεν έγινε επαναφορά).
  int? takeRestoreSkipped() {
    final value = _restoreSkipped;
    _restoreSkipped = null;
    return value;
  }

  /// Πόσες γραμμές αφαιρέθηκαν από διαγραφή είδους (μηδενίζεται στο read).
  int takeRemovedCount() {
    final value = _removedCount;
    _removedCount = 0;
    return value;
  }

  /// Γράφει (ή σβήνει, αν άδειο) το προσχέδιο του [state] — fire-and-forget.
  void _persist(CartDraftRepository repo, ReceiptFormState state) {
    if (state.draftLines.isEmpty) {
      unawaited(repo.clear());
      return;
    }
    unawaited(
      repo.save(
        CartDraft(
          date: state.date,
          supplierId: state.supplier?.id,
          lines: [
            for (final l in state.draftLines)
              CartDraftLine(
                itemId: l.itemId,
                unitId: l.unitId,
                quantity: l.quantity,
                priceCents: l.priceCents,
                discountCents: l.discountCents,
                enteredTotalCents: l.enteredTotalCents,
              ),
          ],
        ),
      ),
    );
  }
}
