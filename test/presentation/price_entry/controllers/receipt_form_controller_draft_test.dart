/// Unit tests — προσχέδιο καλαθιού μέσω `ReceiptFormController` (#5 · 02-01-2027).
///
/// Πραγματική in-memory βάση (Drift) + mock SharedPreferences + ο
/// `CartDraftCoordinator` του controller. Καλύπτει: αποθήκευση σε κάθε
/// αλλαγή, διαγραφή σε άδειο καλάθι, επαναφορά με επίλυση ονομάτων από DB,
/// παράλειψη άκυρων/ορφανών γραμμών + καθαρή επαν-αποθήκευση, όριο γραμμών,
/// reset/restore ακύρωση φόρτωσης, edit mode (διαγραφή προσχεδίου ΜΟΝΟ μετά
/// την επιτυχία) και διαγραφή είδους (αφαίρεση γραμμών + notice).
library;

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:times/core/constants/app_constants.dart';
import 'package:times/core/logging/app_logger.dart';
import 'package:times/data/local/app_database.dart';
import 'package:times/data/local/daos/category_dao.dart';
import 'package:times/data/local/daos/item_dao.dart';
import 'package:times/data/local/daos/item_group_dao.dart';
import 'package:times/data/local/daos/sub_category_dao.dart';
import 'package:times/data/local/daos/supplier_dao.dart';
import 'package:times/data/local/daos/unit_dao.dart';
import 'package:times/data/models/cart_draft.dart';
import 'package:times/data/providers/database_providers.dart';
import 'package:times/data/providers/settings_providers.dart';
import 'package:times/presentation/price_entry/controllers/receipt_form_controller.dart';
import 'package:times/presentation/price_entry/state/receipt_form_state.dart';
import 'package:times/presentation/settings/controllers/item_management_controller.dart';

import '../../../data/local/helpers/in_memory_db.dart';

/// Περιβάλλον δοκιμής: DB (seed 1 προμηθευτής, 2 είδη, 2 μονάδες) + prefs.
class _Env {
  _Env({
    required this.db,
    required this.prefs,
    required this.supplierId,
    required this.unitId,
    required this.itemId,
    required this.item2Id,
  });

  final AppDatabase db;
  final SharedPreferences prefs;
  final int supplierId;
  final int unitId;
  final int itemId;
  final int item2Id;

  Supplier supplier() => Supplier(
    id: supplierId,
    name: 'Μάρκος',
    normalizedName: 'μαρκος',
    createdAt: DateTime(2027, 1, 1),
  );

  ProviderContainer makeContainer() {
    final c = ProviderContainer.test(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
    );
    c.listen(receiptFormControllerProvider, (_, _) {});
    return c;
  }

  String? storedRaw() => prefs.getString(AppConstants.cartDraftKey);
}

Future<_Env> _makeEnv({Map<String, Object> prefs = const {}}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final sp = await SharedPreferences.getInstance();
  final db = inMemoryDb();
  addTearDown(db.close);
  final unitId = await UnitDao(db).insert(
    name: 'Κιλό',
    abbreviation: 'κιλ',
    allowsDecimal: true,
  );
  final unit2Id = await UnitDao(db).insert(
    name: 'Τεμάχιο',
    abbreviation: 'τεμ',
    allowsDecimal: false,
  );
  final supplierId = await SupplierDao(db).insert(name: 'Μάρκος');
  final categoryId = await CategoryDao(db).insert(name: 'ΤΡΟΦΙΜΑ');
  final subId = await SubCategoryDao(db)
      .insert(categoryId: categoryId, name: 'Γαλακτοκομικά');
  final groupId = await ItemGroupDao(db)
      .insert(subCategoryId: subId, name: 'Φρέσκα');
  final itemId = await ItemDao(db)
      .insert(itemGroupId: groupId, name: 'Γάλα', defaultUnitId: unitId);
  final item2Id = await ItemDao(db)
      .insert(itemGroupId: groupId, name: 'Ψωμί', defaultUnitId: unit2Id);
  return _Env(
    db: db,
    prefs: sp,
    supplierId: supplierId,
    unitId: unitId,
    itemId: itemId,
    item2Id: item2Id,
  );
}

Map<String, Object?> lineJson({
  required int itemId,
  required int unitId,
  double quantity = 1.5,
  int priceCents = 199,
  int discountCents = 10,
  int? enteredTotalCents = 284,
}) => {
  'itemId': itemId,
  'unitId': unitId,
  'quantity': quantity,
  'priceCents': priceCents,
  'discountCents': discountCents,
  'enteredTotalCents': enteredTotalCents,
};

String draftRaw({
  required List<Map<String, Object?>> lines,
  int? supplierId,
  String date = '2027-01-02T00:00:00.000',
}) => jsonEncode({
  'version': CartDraft.version,
  'date': date,
  'supplierId': supplierId,
  'lines': lines,
});

/// Αναμονή για async DB/queue (flush microtasks/event queue — χωρίς timers).
Future<void> settle([int times = 100]) => pumpEventQueue(times: times);

void main() {
  setUp(() {
    AppLogger.resetTestSink();
    AppLogger.testSink = (_) {}; // σιωπηλό log capture
  });
  tearDown(AppLogger.resetTestSink);

  test('κάθε αλλαγή γράφει προσχέδιο· άδειο καλάθι → διαγραφή', () async {
    final env = await _makeEnv();
    final c = env.makeContainer();
    await settle();
    final n = c.read(receiptFormControllerProvider.notifier);

    n.setSupplier(env.supplier());
    n.setDate(DateTime(2027, 1, 1));
    n.addDraftLine(
      DraftReceiptLine(
        itemId: env.itemId,
        unitId: env.unitId,
        quantity: 2.0,
        priceCents: 150,
        discountCents: 5,
        itemName: 'Γάλα',
        unitAbbreviation: 'κιλ',
        enteredTotalCents: 295,
      ),
    );
    await settle();
    final saved = CartDraft.fromJson(jsonDecode(env.storedRaw()!))!;
    expect(saved.date, DateTime(2027, 1, 1));
    expect(saved.supplierId, env.supplierId);
    expect(saved.lines.single.itemId, env.itemId);
    expect(saved.lines.single.quantity, 2.0);
    expect(saved.lines.single.discountCents, 5);
    expect(saved.lines.single.enteredTotalCents, 295);

    n.removeDraftLine(0);
    await settle();
    expect(env.storedRaw(), isNull);
  });

  test('επαναφορά στην εκκίνηση: ids → ονόματα από DB + consume-once', () async {
    final env0 = await _makeEnv();
    // Δεύτερο env με προσχέδιο που δείχνει στα ids του πρώτου (ίδια DB).
    final raw = draftRaw(
      supplierId: env0.supplierId,
      lines: [
        lineJson(itemId: env0.itemId, unitId: env0.unitId, quantity: 2),
      ],
    );
    // Νέα prefs mock με το προσχέδιο — κρατάμε την ίδια DB του env0.
    SharedPreferences.setMockInitialValues({AppConstants.cartDraftKey: raw});
    final prefs = await SharedPreferences.getInstance();
    final c = ProviderContainer.test(
      overrides: [
        appDatabaseProvider.overrideWithValue(env0.db),
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
    );
    c.listen(receiptFormControllerProvider, (_, _) {});
    await settle();

    final state = c.read(receiptFormControllerProvider);
    expect(state.date, DateTime(2027, 1, 2));
    expect(state.supplier?.id, env0.supplierId);
    expect(state.supplier?.name, 'Μάρκος');
    expect(state.draftLines, hasLength(1));
    final line = state.draftLines.single;
    expect(line.itemName, 'Γάλα');
    expect(line.unitAbbreviation, 'κιλ');
    expect(line.unitAllowsDecimal, isTrue);
    expect(line.quantity, 2.0);
    expect(line.priceCents, 199);
    expect(line.discountCents, 10);
    expect(line.enteredTotalCents, 284);
    // Consume-once notice: 0 = επαναφορά χωρίς παραλείψεις.
    final n = c.read(receiptFormControllerProvider.notifier);
    expect(n.cartDraft.takeRestoreSkipped(), 0);
    expect(n.cartDraft.takeRestoreSkipped(), isNull);
  });

  test('άκυρες/ορφανές γραμμές + σβησμένος προμηθευτής → skip + καθαρή '
      'επαν-αποθήκευση', () async {
    final env = await _makeEnv();
    final raw = draftRaw(
      supplierId: 9999, // δεν υπάρχει
      lines: [
        lineJson(itemId: env.itemId, unitId: env.unitId),
        lineJson(itemId: 8888, unitId: env.unitId), // ορφανό είδος
        lineJson(itemId: env.itemId, unitId: env.unitId, quantity: 0),
        lineJson(
          itemId: env.item2Id,
          unitId: 9999, // ορφανή μονάδα
        ),
      ],
    );
    SharedPreferences.setMockInitialValues({AppConstants.cartDraftKey: raw});
    final prefs = await SharedPreferences.getInstance();
    final c = ProviderContainer.test(
      overrides: [
        appDatabaseProvider.overrideWithValue(env.db),
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
    );
    c.listen(receiptFormControllerProvider, (_, _) {});
    await settle();

    final state = c.read(receiptFormControllerProvider);
    expect(state.supplier, isNull);
    expect(state.draftLines, hasLength(1));
    final n = c.read(receiptFormControllerProvider.notifier);
    expect(n.cartDraft.takeRestoreSkipped(), 3);
    expect(n.cartDraft.takeRestoreSkipped(), isNull);

    // Το «καθαρό» προσχέδιο γράφτηκε πίσω (χωρίς τις άκυρες γραμμές).
    final resaved = CartDraft.fromJson(
      jsonDecode(prefs.getString(AppConstants.cartDraftKey)!),
    )!;
    expect(resaved.lines, hasLength(1));
    expect(resaved.supplierId, isNull);
  });

  test('όλες οι γραμμές άκυρες → διαγραφή, καμία επαναφορά', () async {
    final env = await _makeEnv();
    final raw = draftRaw(
      lines: [
        lineJson(itemId: 7777, unitId: env.unitId),
        lineJson(itemId: env.itemId, unitId: env.unitId, priceCents: 0),
      ],
    );
    SharedPreferences.setMockInitialValues({AppConstants.cartDraftKey: raw});
    final prefs = await SharedPreferences.getInstance();
    final c = ProviderContainer.test(
      overrides: [
        appDatabaseProvider.overrideWithValue(env.db),
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
    );
    c.listen(receiptFormControllerProvider, (_, _) {});
    await settle();

    expect(c.read(receiptFormControllerProvider).draftLines, isEmpty);
    expect(prefs.containsKey(AppConstants.cartDraftKey), isFalse);
    expect(
      c.read(receiptFormControllerProvider.notifier)
          .cartDraft
          .takeRestoreSkipped(),
      isNull,
    );
  });

  test('όριο maxReceiptLines: περίσσεια γραμμών παραλείπεται', () async {
    final env = await _makeEnv();
    const extra = 2;
    final raw = draftRaw(
      lines: [
        for (var i = 0; i < AppConstants.maxReceiptLines + extra; i++)
          lineJson(itemId: env.itemId, unitId: env.unitId),
      ],
    );
    SharedPreferences.setMockInitialValues({AppConstants.cartDraftKey: raw});
    final prefs = await SharedPreferences.getInstance();
    final c = ProviderContainer.test(
      overrides: [
        appDatabaseProvider.overrideWithValue(env.db),
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
    );
    c.listen(receiptFormControllerProvider, (_, _) {});
    await settle(300);

    expect(
      c.read(receiptFormControllerProvider).draftLines,
      hasLength(AppConstants.maxReceiptLines),
    );
    expect(
      c.read(receiptFormControllerProvider.notifier)
          .cartDraft
          .takeRestoreSkipped(),
      extra,
    );
  });

  test('resetForm σε εκκρεμή φόρτωση → ακυρώνει + σβήνει προσχέδιο', () async {
    final env = await _makeEnv();
    final raw = draftRaw(
      supplierId: env.supplierId,
      lines: [lineJson(itemId: env.itemId, unitId: env.unitId)],
    );
    SharedPreferences.setMockInitialValues({AppConstants.cartDraftKey: raw});
    final prefs = await SharedPreferences.getInstance();
    final c = ProviderContainer.test(
      overrides: [
        appDatabaseProvider.overrideWithValue(env.db),
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
    );
    c.listen(receiptFormControllerProvider, (_, _) {});
    // Πριν προλάβει να ολοκληρωθεί η async επαναφορά:
    c.read(receiptFormControllerProvider.notifier).resetForm();
    await settle();

    expect(c.read(receiptFormControllerProvider).draftLines, isEmpty);
    expect(c.read(receiptFormControllerProvider).supplier, isNull);
    expect(prefs.containsKey(AppConstants.cartDraftKey), isFalse);
    expect(
      c.read(receiptFormControllerProvider.notifier)
          .cartDraft
          .takeRestoreSkipped(),
      isNull,
    );
  });

  test('loadReceiptForEdit: σβήνει προσχέδιο ΜΟΝΟ μετά την επιτυχία', () async {
    final env = await _makeEnv();
    // Αποθηκευμένη απόδειξη προς επεξεργασία.
    final seed = ProviderContainer.test(
      overrides: [appDatabaseProvider.overrideWithValue(env.db)],
    );
    final receiptId = await seed
        .read(receiptRepositoryProvider)
        .insertReceiptWithLines(
          date: DateTime(2027, 1, 2),
          supplierId: env.supplierId,
          lines: [
            (
              itemId: env.itemId,
              unitId: env.unitId,
              quantity: 1.0,
              priceCents: 200,
              discountCents: 0,
            ),
          ],
        );
    final raw = draftRaw(
      supplierId: env.supplierId,
      lines: [lineJson(itemId: env.itemId, unitId: env.unitId)],
    );
    SharedPreferences.setMockInitialValues({AppConstants.cartDraftKey: raw});
    final prefs = await SharedPreferences.getInstance();
    final c = ProviderContainer.test(
      overrides: [
        appDatabaseProvider.overrideWithValue(env.db),
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
    );
    c.listen(receiptFormControllerProvider, (_, _) {});
    await settle();
    expect(c.read(receiptFormControllerProvider).draftLines, hasLength(1));

    final n = c.read(receiptFormControllerProvider.notifier);
    final missing = await n.loadReceiptForEdit(99999);
    expect(missing.ok, isFalse);
    await settle();
    expect(prefs.containsKey(AppConstants.cartDraftKey), isTrue);

    final ok = await n.loadReceiptForEdit(receiptId);
    expect(ok.ok, isTrue);
    await settle();
    expect(prefs.containsKey(AppConstants.cartDraftKey), isFalse);
    expect(c.read(receiptFormControllerProvider).editingId, receiptId);

    // cancelEdit (resetForm) → σβήνει/κρατά καθαρό και επιστρέφει σε create.
    n.cancelEdit();
    await settle();
    expect(c.read(receiptFormControllerProvider).editingId, isNull);
    expect(prefs.containsKey(AppConstants.cartDraftKey), isFalse);
  });

  test('διαγραφή είδους → αφαιρεί μόνο τις γραμμές του + notice', () async {
    final env = await _makeEnv();
    final c = env.makeContainer();
    await settle();
    final n = c.read(receiptFormControllerProvider.notifier);
    n.setSupplier(env.supplier());
    n.addDraftLine(
      DraftReceiptLine(
        itemId: env.itemId,
        unitId: env.unitId,
        quantity: 1.0,
        priceCents: 200,
        itemName: 'Γάλα',
        unitAbbreviation: 'κιλ',
      ),
    );
    n.addDraftLine(
      DraftReceiptLine(
        itemId: env.item2Id,
        unitId: env.unitId,
        quantity: 1.0,
        priceCents: 100,
        itemName: 'Ψωμί',
        unitAbbreviation: 'κιλ',
      ),
    );
    await settle();
    expect(n.cartDraft.takeRemovedCount(), 0);

    final result = await c
        .read(itemManagementControllerProvider.notifier)
        .deleteItem(env.itemId);
    expect(result.ok, isTrue);
    await settle();

    final state = c.read(receiptFormControllerProvider);
    expect(state.draftLines, hasLength(1));
    expect(state.draftLines.single.itemId, env.item2Id);
    expect(n.cartDraft.takeRemovedCount(), 1);
    expect(n.cartDraft.takeRemovedCount(), 0);
    final saved = CartDraft.fromJson(jsonDecode(env.storedRaw()!))!;
    expect(saved.lines.single.itemId, env.item2Id);
  });

  test('νέο προσχέδιο χωρίς prefs override → καμία έκρηξη (defensive)', () async {
    final db = inMemoryDb();
    addTearDown(db.close);
    final c = ProviderContainer.test(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    c.listen(receiptFormControllerProvider, (_, _) {});
    await settle();
    expect(c.read(receiptFormControllerProvider).draftLines, isEmpty);
    // Κανονικές αλλαγές συνεχίζουν να δουλεύουν χωρίς repo.
    final n = c.read(receiptFormControllerProvider.notifier);
    n.addDraftLine(
      DraftReceiptLine(
        itemId: 1,
        unitId: 1,
        quantity: 1.0,
        priceCents: 200,
        itemName: 'Γάλα',
        unitAbbreviation: 'κιλ',
      ),
    );
    await settle();
    expect(c.read(receiptFormControllerProvider).draftLines, hasLength(1));
  });
}
