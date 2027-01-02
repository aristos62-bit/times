/// Widget tests — SnackBar προσχεδίου καλαθιού στη `PriceEntryPage`
/// (#5 · 02-01-2027).
///
/// Πραγματική in-memory βάση (Drift) + mock SharedPreferences με έτοιμο
/// προσχέδιο. Ελέγχονται: (α) επαναφορά → SnackBar «Το καλάθι επανήλθε από
/// το προσχέδιο» + γραμμή ορατή, (β) επαναφορά με παράλειψη άκυρης γραμμής
/// → αντίστοιχο μήνυμα, (γ) αφαίρεση γραμμών διαγραμμένου είδους ενώ η
/// σελίδα είναι ανοιχτή → SnackBar, (δ) χωρίς προσχέδιο → κανένα SnackBar.
library;

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:times/core/constants/app_constants.dart';
import 'package:times/core/constants/app_messages.dart';
import 'package:times/core/logging/app_logger.dart';
import 'package:times/data/local/app_database.dart';
import 'package:times/data/local/daos/category_dao.dart';
import 'package:times/data/local/daos/item_dao.dart';
import 'package:times/data/local/daos/item_group_dao.dart';
import 'package:times/data/local/daos/sub_category_dao.dart';
import 'package:times/data/local/daos/unit_dao.dart';
import 'package:times/data/models/cart_draft.dart';
import 'package:times/data/providers/database_providers.dart';
import 'package:times/data/providers/settings_providers.dart';
import 'package:times/presentation/price_entry/controllers/receipt_form_controller.dart';
import 'package:times/presentation/price_entry/price_entry_page.dart';

import '../../data/local/helpers/in_memory_db.dart';

/// Seed: 1 μονάδα (δεκαδική) + 1 είδος «Γάλα».
class Seed {
  Seed({
    required this.db,
    required this.itemId,
    required this.unitId,
  });

  final AppDatabase db;
  final int itemId;
  final int unitId;
}

Future<Seed> seedDb() async {
  final db = inMemoryDb();
  addTearDown(db.close);
  final unitId = await UnitDao(db).insert(
    name: 'Κιλό',
    abbreviation: 'κιλ',
    allowsDecimal: true,
  );
  final categoryId = await CategoryDao(db).insert(name: 'ΤΡΟΦΙΜΑ');
  final subId = await SubCategoryDao(db)
      .insert(categoryId: categoryId, name: 'Γαλακτοκομικά');
  final groupId = await ItemGroupDao(db)
      .insert(subCategoryId: subId, name: 'Φρέσκα');
  final itemId = await ItemDao(db)
      .insert(itemGroupId: groupId, name: 'Γάλα', defaultUnitId: unitId);
  return Seed(db: db, itemId: itemId, unitId: unitId);
}

String draftJson({
  required List<Map<String, Object?>> lines,
}) => jsonEncode({
  'version': CartDraft.version,
  'date': '2027-01-02T00:00:00.000',
  'supplierId': null,
  'lines': lines,
});

Map<String, Object?> lineJson(int itemId, int unitId) => {
  'itemId': itemId,
  'unitId': unitId,
  'quantity': 2.0,
  'priceCents': 199,
  'discountCents': 0,
  'enteredTotalCents': 398,
};

void main() {
  setUp(() {
    AppLogger.resetTestSink();
    AppLogger.testSink = (_) {}; // σιωπηλό capture
  });
  tearDown(AppLogger.resetTestSink);

  Future<ProviderContainer> pumpPage(
    WidgetTester tester,
    Seed seed,
    SharedPreferences prefs,
  ) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(seed.db),
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const MaterialApp(home: PriceEntryPage()),
      ),
    );
    // Άφησε το async restore (DB ids → γραμμές) να ολοκληρωθεί.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byType(PriceEntryPage)));
  }

  testWidgets('επαναφορά προσχεδίου → SnackBar + γραμμή στην οθόνη',
      (tester) async {
    final seed = await seedDb();
    SharedPreferences.setMockInitialValues({
      AppConstants.cartDraftKey: draftJson(
        lines: [lineJson(seed.itemId, seed.unitId)],
      ),
    });
    final prefs = await SharedPreferences.getInstance();

    await pumpPage(tester, seed, prefs);

    expect(find.text(AppMessages.cartDraftRestored), findsOneWidget);
    expect(find.textContaining('Γάλα'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('επαναφορά με άκυρη γραμμή → μήνυμα παράλειψης', (tester) async {
    final seed = await seedDb();
    SharedPreferences.setMockInitialValues({
      AppConstants.cartDraftKey: draftJson(
        lines: [
          lineJson(seed.itemId, seed.unitId),
          lineJson(99999, seed.unitId), // ορφανό είδος
        ],
      ),
    });
    final prefs = await SharedPreferences.getInstance();

    await pumpPage(tester, seed, prefs);

    expect(find.text(AppMessages.cartDraftRestoredSkipped(1)), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('διαγραφή είδους ενώ η σελίδα είναι ανοιχτή → SnackBar αφαίρεσης',
      (tester) async {
    final seed = await seedDb();
    SharedPreferences.setMockInitialValues({
      AppConstants.cartDraftKey: draftJson(
        lines: [lineJson(seed.itemId, seed.unitId)],
      ),
    });
    final prefs = await SharedPreferences.getInstance();

    final container = await pumpPage(tester, seed, prefs);
    expect(find.text(AppMessages.cartDraftRestored), findsOneWidget);
    // «Εξαφάνισε» το SnackBar της επαναφοράς πριν το επόμενο μήνυμα.
    ScaffoldMessenger.of(
      tester.element(find.byType(PriceEntryPage)),
    ).removeCurrentSnackBar();
    await tester.pumpAndSettle();

    container
        .read(receiptFormControllerProvider.notifier)
        .cartDraft
        .removeLinesForItem(seed.itemId);
    await tester.pumpAndSettle();

    expect(find.text(AppMessages.draftLinesRemoved(1)), findsOneWidget);
    expect(container.read(receiptFormControllerProvider).draftLines, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('χωρίς προσχέδιο → κανένα SnackBar', (tester) async {
    final seed = await seedDb();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await pumpPage(tester, seed, prefs);

    expect(find.byType(SnackBar), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
