/// Unit tests — `CartDraftRepositoryImpl` + μοντέλο `CartDraft` (#5 · 02-01-2027).
///
/// In-memory SharedPreferences μέσω `setMockInitialValues` (χωρίς widget —
/// το store είναι pure Dart, δεν χρειάζεται binding). Ελέγχονται: roundtrip
/// με κάθε πεδίο, ακέραια ποσότητα → double, χαλασμένες γραμμές, σχήμα/τύποι
/// JSON (χωρίς crash), αυτόματη διαγραφή χαλασμένου, κενό/αρνητικό snapshot,
/// save με άδειες γραμμές → clear, και «ποτέ throw» σε μη κωδικοποιήσιμα
/// (NaN) δεδομένα.
library;

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:times/core/constants/app_constants.dart';
import 'package:times/core/logging/app_logger.dart';
import 'package:times/data/models/cart_draft.dart';
import 'package:times/data/repositories/cart_draft_repository_impl.dart';

void main() {
  late SharedPreferences prefs;

  setUp(() {
    AppLogger.resetTestSink();
    AppLogger.testSink = (_) {}; // σιωπηλό log capture — καθαρό output
  });
  tearDown(AppLogger.resetTestSink);

  Future<CartDraftRepositoryImpl> makeRepo([String? raw]) async {
    SharedPreferences.setMockInitialValues({
      AppConstants.cartDraftKey: ?raw,
    });
    prefs = await SharedPreferences.getInstance();
    return CartDraftRepositoryImpl(prefs);
  }

  const line = CartDraftLine(
    itemId: 1,
    unitId: 2,
    quantity: 1.5,
    priceCents: 199,
    discountCents: 10,
    enteredTotalCents: 284,
  );
  final draft = CartDraft(
    date: DateTime(2027, 1, 2),
    supplierId: 3,
    lines: const [line],
  );

  test('save → read: ίδιες τιμές + skippedLines δεν γράφεται στο JSON', () async {
    final repo = await makeRepo();
    await repo.save(
      CartDraft(
        date: draft.date,
        supplierId: draft.supplierId,
        lines: draft.lines,
        skippedLines: 4,
      ),
    );
    final read = repo.read()!;
    expect(read.date, draft.date);
    expect(read.supplierId, 3);
    expect(read.lines.single.toJson(), line.toJson());
    expect(read.skippedLines, 0);
    final stored = prefs.getString(AppConstants.cartDraftKey)!;
    expect(stored, isNot(contains('skippedLines')));
  });

  test('roundtrip με enteredTotalCents null', () async {
    final repo = await makeRepo();
    final noTotal = CartDraft(
      date: DateTime(2027, 1, 2),
      lines: const [
        CartDraftLine(itemId: 1, unitId: 2, quantity: 2, priceCents: 350),
      ],
    );
    await repo.save(noTotal);
    final read = repo.read()!;
    expect(read.supplierId, isNull);
    expect(read.lines.single.enteredTotalCents, isNull);
    expect(read.lines.single.discountCents, 0);
  });

  test('ακέραια ποσότητα στο JSON → double', () async {
    final json = draft.toJson();
    json['lines'] = [
      {...line.toJson(), 'quantity': 2},
    ];
    final repo = await makeRepo(jsonEncode(json));
    final read = repo.read()!;
    expect(read.lines.single.quantity, 2.0);
    expect(read.lines.single.quantity, isA<double>());
  });

  test('χαλασμένη γραμμή → παραλείπεται μόνο αυτή', () async {
    final json = draft.toJson();
    json['lines'] = [
      line.toJson(),
      {'itemId': 'x'},
    ];
    final repo = await makeRepo(jsonEncode(json));
    final read = repo.read()!;
    expect(read.lines, hasLength(1));
    expect(read.skippedLines, 1);
  });

  test('αρνητικό enteredTotalCents → null (display-only snapshot)', () async {
    final json = draft.toJson();
    json['lines'] = [
      {...line.toJson(), 'enteredTotalCents': -5},
    ];
    final repo = await makeRepo(jsonEncode(json));
    expect(repo.read()!.lines.single.enteredTotalCents, isNull);
  });

  test('κενά prefs → null χωρίς εγγραφή', () async {
    final repo = await makeRepo();
    expect(repo.read(), isNull);
    expect(prefs.containsKey(AppConstants.cartDraftKey), isFalse);
  });

  final invalidRaws = <String, String>{
    'σκουπίδια': 'σκουπίδια',
    '[]': '[]',
    'νέα έκδοση': '{"version":2}',
    'version float': '{"version":1.0,"date":"2027-01-02"}',
    'χωρίς date/lines': '{"version":1}',
    'μη-int supplierId':
        '{"version":1,"date":"2027-01-02","supplierId":"x","lines":[]}',
  };
  for (final entry in invalidRaws.entries) {
    test('άκυρο (${entry.key}) → null και ΑΥΤΟΜΑΤΗ διαγραφή', () async {
      final repo = await makeRepo(entry.value);
      expect(repo.read(), isNull);
      await pumpEventQueue(); // flush του unawaited(clear()) του read()
      expect(prefs.containsKey(AppConstants.cartDraftKey), isFalse);
    });
  }

  test('save με άδειες γραμμές → clear (invariant repository) ', () async {
    final repo = await makeRepo();
    await repo.save(draft);
    await repo.save(CartDraft(date: draft.date, lines: const []));
    expect(repo.read(), isNull);
    expect(prefs.containsKey(AppConstants.cartDraftKey), isFalse);
  });

  test('save με NaN ποσότητα → δεν πετά, η ουρά ζει', () async {
    final repo = await makeRepo();
    await repo.save(
      CartDraft(
        date: draft.date,
        lines: const [
          CartDraftLine(
            itemId: 1,
            unitId: 2,
            quantity: double.nan,
            priceCents: 100,
          ),
        ],
      ),
    );
    expect(prefs.containsKey(AppConstants.cartDraftKey), isFalse);
    await repo.save(draft);
    expect(repo.read()!.lines.single.itemId, 1);
    await repo.clear();
    expect(prefs.containsKey(AppConstants.cartDraftKey), isFalse);
  });

  test('save και μετά clear χωρίς await → κρατά τη σειρά', () async {
    final repo = await makeRepo();
    final saved = repo.save(draft);
    final cleared = repo.clear();
    await Future.wait([saved, cleared]);
    expect(repo.read(), isNull);
  });
}
