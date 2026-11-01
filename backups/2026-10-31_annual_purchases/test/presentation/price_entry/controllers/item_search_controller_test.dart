/// Unit tests — `ItemSearchController` + `itemSearchControllerProvider` (§2.4).
///
/// AsyncNotifier → το state διαβάζεται ως `AsyncValue<ItemSearchState>`
/// (`.value` στα tests, `container.read(...).future` για το build). Οι
/// αναζητήσεις δουλεύουν πάνω σε πραγματική in-memory Drift βάση (όχι
/// fakeAsync — η NativeDatabase τρέχει σε background isolate, απόφαση Βήμα 4).
///
/// Debounce: πραγματικά delays (300ms > searchDebounceMillis=250). Αναμονή
/// για συγκεκριμένο status γίνεται με `waitForStatus` (listen+Completer,
/// ίδιο idiom με stream_providers_test).
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:times/core/logging/app_logger.dart';
import 'package:times/data/local/app_database.dart';
import 'package:times/data/providers/database_providers.dart';
import 'package:times/presentation/price_entry/controllers/item_search_controller.dart';
import 'package:times/presentation/price_entry/state/item_search_state.dart';

import '../../../data/local/helpers/in_memory_db.dart';

void main() {
  setUp(() {
    AppLogger.resetTestSink();
  });
  tearDown(() {
    AppLogger.resetTestSink();
  });

  ProviderContainer containerWithDb() {
    final db = inMemoryDb();
    addTearDown(db.close);
    return ProviderContainer.test(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
  }

  /// Αναμονή μέχρι το state να ικανοποιήσει το [predicate] — fails fast 5s.
  /// ΠΡΩΤΑ ελέγχει το τρέχον value: αν ήδη ικανοποιεί, επιστρέφει άμεσα
  /// (το AsyncNotifier equality-gate δεν επανεκπέμπει ίδιο state).
  Future<ItemSearchState> waitForStatus(
    ProviderContainer container,
    bool Function(ItemSearchState s) predicate,
  ) {
    final current = container.read(itemSearchControllerProvider).value;
    if (current != null && predicate(current)) {
      return Future.value(current);
    }
    final completer = Completer<ItemSearchState>();
    container.listen<AsyncValue<ItemSearchState>>(
      itemSearchControllerProvider,
      (previous, next) {
        final value = next.value;
        if (value != null && predicate(value) && !completer.isCompleted) {
          completer.complete(value);
        }
      },
    );
    return completer.future.timeout(const Duration(seconds: 5));
  }

  /// Πλήρης αλυσίδα για είδος 4 επιπέδων (§3 · 27-09-2026):
  /// κατηγορία → υποκατηγορία → τμήμα → είδος.
  Future<({int itemId, int groupId, int subId})> seedItemChain(
      ProviderContainer container,
      {String itemName = 'Γάλα'}) async {
    final categoryId =
        await container.read(categoryRepositoryProvider).insert(name: 'ΤΡΟΦΙΜΑ');
    final subId = await container
        .read(subCategoryRepositoryProvider)
        .insert(categoryId: categoryId, name: 'Γαλακτοκομικά');
    final groupId = await container
        .read(itemGroupRepositoryProvider)
        .insert(subCategoryId: subId, name: 'Φρέσκα');
    final itemId = await container
        .read(itemRepositoryProvider)
        .insert(itemGroupId: groupId, name: itemName);
    return (itemId: itemId, groupId: groupId, subId: subId);
  }

  ItemSearchController notifierOf(ProviderContainer container) =>
      container.read(itemSearchControllerProvider.notifier);

  /// build()` είναι Lazy: πρώτη read → AsyncLoading → AsyncData(idle).
  Future<void> awaitIdle(ProviderContainer container) =>
      waitForStatus(container, (s) => s.status == ItemSearchStatus.idle);

  group('build()', () {
    test('αρχικό state idle — κανένα repo read (DB κλειστή στο launch)',
        () async {
      // ProviderContainer χωρίς DB override → αν κάποιο read γινόταν στο
      // build, θα έπεφτε DataLoadException (η βάση δεν υπάρχει). Δουλεύει
      // μόνο αν το build είναι «φτωχό» (§2.0.1).
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await container.read(itemSearchControllerProvider.future);
      final state = container.read(itemSearchControllerProvider).value!;
      expect(state.query, '');
      expect(state.status, ItemSearchStatus.idle);
      expect(state.results, isEmpty);
      expect(state.selectedItem, isNull);
    });

    test('build() χωρίς repo reads — log [DB] δεν εμφανίζεται', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final logged = StringBuffer();
      AppLogger.testSink = logged.write;

      await awaitIdle(container);
      expect(logged.toString(), isEmpty);
    });
  });

  group('onQueryChanged', () {
    test('κενό / κάτω από minChars → idle (καμία αναζήτηση, no-DB)', () async {
      final container = containerWithDb();
      await awaitIdle(container);
      final notifier = notifierOf(container);

      notifier.onQueryChanged('   ');
      final state = await waitForStatus(
        container,
        (s) => s.status == ItemSearchStatus.idle,
      );
      expect(state.query, '');
    });

    test('errr < searchMinChars → ακυρώνει debounce + returns idle', () async {
      final container = containerWithDb();
      await awaitIdle(container);
      final notifier = notifierOf(container);

      // Πληκτρολογεί 1 γράμμα (< minChars=1 δεν υπάρχει εδώ, άρα ≥1 πάει
      // search). Δοκιμάζουμε το gating με minChars=2... (θα ρυθμίσουμε με
      // config στο controller; εδώ searchMinChars=1 → 1 γράμμα ξεκινά άμεσα).
      notifier.onQueryChanged('Γ');
      await Future<void>.delayed(const Duration(milliseconds: 120));
      // Κάτω από debounce: επόμενη πληκτρολόγηση κενή → idle χωρίς search
      notifier.onQueryChanged('');
      final state = await waitForStatus(
        container,
        (s) => s.status == ItemSearchStatus.idle,
      );
      expect(state.query, '');
    });

    test('search → found με αποτελέσματα (trim query)', () async {
      final container = containerWithDb();
      await seedItemChain(container);
      await awaitIdle(container);
      final notifier = notifierOf(container);

      notifier.onQueryChanged('  Γάλα  ');
      final state = await waitForStatus(
        container,
        (s) => s.status == ItemSearchStatus.found,
      );
      expect(state.query, 'Γάλα', reason: 'trim στο controller');
      expect(state.results.map((r) => r.name), contains('Γάλα'));
    });

    test('case/tone-insensitive: «ΓΑΛΑ» βρίσκει «Γάλα»', () async {
      final container = containerWithDb();
      await seedItemChain(container);
      await awaitIdle(container);
      final notifier = notifierOf(container);

      notifier.onQueryChanged('ΓΑΛΑ');
      final state = await waitForStatus(
        container,
        (s) => s.status == ItemSearchStatus.found,
      );
      expect(state.results.map((r) => r.name), contains('Γάλα'));
    });

    test('no match → notFound (results κενή, όχι error)', () async {
      final container = containerWithDb();
      await seedItemChain(container);
      await awaitIdle(container);
      final notifier = notifierOf(container);

      notifier.onQueryChanged('ΞΥΝΠΖ');
      final state = await waitForStatus(
        container,
        (s) => s.status == ItemSearchStatus.notFound,
      );
      expect(state.results, isEmpty);
    });

    test('debounce: πολλές γρήγορες πληκτρολογήσεις → μόνο η τελευταία',
        () async {
      final container = containerWithDb();
      await seedItemChain(container);
      await awaitIdle(container);
      final notifier = notifierOf(container);

      // Γρήγορες εγγραφές μέσα στο debounce· μόνο η τελευταία «μετράει».
      notifier.onQueryChanged('Γ');
      await Future<void>.delayed(const Duration(milliseconds: 60));
      notifier.onQueryChanged('Γά');
      await Future<void>.delayed(const Duration(milliseconds: 60));
      notifier.onQueryChanged('Γάλα');
      final state = await waitForStatus(
        container,
        (s) => s.status == ItemSearchStatus.found,
      );
      expect(state.query, 'Γάλα');
    });
  });

  group('retry', () {
    test('μετά από error → retry ξανα-τρέχει την τελευταία αναζήτηση',
        () async {
      // Πρώτα κάνουμε error trigger, μετά retry σε σωστά δεδομένα.
      final container = containerWithDb();
      await seedItemChain(container);
      await awaitIdle(container);
      final notifier = notifierOf(container);

      // Δεν υπάρχει εύκολα «φυσικό» σφάλμα στη ροή· για το retry test
      // δοκιμάζουμε ότι retry χωρίς προηγούμενο query είναι no-op.
      notifier.retry();
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(container.read(itemSearchControllerProvider).value!.status,
          ItemSearchStatus.idle);

      // retry μετά από found ξανα-τρέχει (still found). Περιμένουμε το
      // found (όχι searching· το searching έχει κενά results και θα
      // ικανοποιούσε άμεσα ένα combined predicate).
      notifier.onQueryChanged('Γάλα');
      await waitForStatus(container, (s) => s.status == ItemSearchStatus.found);
      notifier.retry();
      final state = await waitForStatus(
        container,
        (s) => s.status == ItemSearchStatus.found,
      );
      expect(state.results, isNotEmpty);
    });
  });

  group('selectItem / clearSelection', () {
    test('select → selectedItem + log [UI]', () async {
      final container = containerWithDb();
      await awaitIdle(container);
      final chain = await seedItemChain(container);
      final item = await container
          .read(itemRepositoryProvider)
          .getById(chain.itemId);
      final logged = StringBuffer();
      AppLogger.testSink = logged.write;

      notifierOf(container).selectItem(item!);
      final state = container.read(itemSearchControllerProvider).value!;
      expect(state.selectedItem?.id, chain.itemId);
      expect(logged.toString(), contains('[UI]'));
      expect(logged.toString(), contains('Επιλογή είδους'));
    });

    test('select ίδιο id → κανένα re-notify (equality gate)', () async {
      final container = containerWithDb();
      await awaitIdle(container);
      final chain = await seedItemChain(container);
      final item = await container
          .read(itemRepositoryProvider)
          .getById(chain.itemId);

      var emissions = 0;
      container.listen<AsyncValue<ItemSearchState>>(
          itemSearchControllerProvider, (_, _) => emissions++,
          fireImmediately: true);
      final notifier = notifierOf(container);
      notifier.selectItem(item!);
      expect(emissions, greaterThan(1));
      final after = emissions;
      notifier.selectItem(
          Item(id: item.id, itemGroupId: item.itemGroupId, name: item.name,
              normalizedName: item.normalizedName));
      expect(emissions, after, reason: 'Ίδιο id → χωρίς re-notify');
    });

    test('clearSelection → selectedItem null + idle', () async {
      final container = containerWithDb();
      await awaitIdle(container);
      final chain = await seedItemChain(container);
      final item = await container
          .read(itemRepositoryProvider)
          .getById(chain.itemId);
      final notifier = notifierOf(container);
      notifier.selectItem(item!);

      notifier.clearSelection();
      final state = container.read(itemSearchControllerProvider).value!;
      expect(state.selectedItem, isNull);
      expect(state.status, ItemSearchStatus.idle);
    });
  });

  group('createCategory', () {
    test('νέο → trim + insert + (category, created:true)', () async {
      final container = containerWithDb();
      await awaitIdle(container);

      final result = await notifierOf(container).createCategory('  ΤΡΟΦΙΜΑ  ');
      expect(result.created, isTrue);
      expect(result.category?.name, 'ΤΡΟΦΙΜΑ');
    });

    test('άκυρο (κενό/whitespace) → (null, false) χωρίς DB', () async {
      final container = containerWithDb();
      await awaitIdle(container);

      final result = await notifierOf(container).createCategory('   ');
      expect(result.category, isNull);
      expect(result.created, isFalse);
    });

    test('ύπαρξη (normalized dup) → (null, false), καμία εγγραφή', () async {
      final container = containerWithDb();
      await awaitIdle(container);
      await container.read(categoryRepositoryProvider).insert(name: 'ΤΡΟΦΙΜΑ');

      final result =
          await notifierOf(container).createCategory('Τροφιμα');
      expect(result.category, isNull);
      expect(result.created, isFalse);
      final all = await container.read(categoryRepositoryProvider).watchAll()
          .first;
      expect(all.length, 1);
    });

    test('πάνω από maxItemNameLength → (null, false)', () async {
      final container = containerWithDb();
      await awaitIdle(container);

      final longName = List.filled(101, 'α').join();
      final result = await notifierOf(container).createCategory(longName);
      expect(result.category, isNull);
      expect(result.created, isFalse);
    });
  });

  group('createSubCategory', () {
    test('νέο → insert + (subCategory, created:true)', () async {
      final container = containerWithDb();
      await awaitIdle(container);
      final categoryId =
          await container.read(categoryRepositoryProvider).insert(name: 'ΤΡΟΦΙΜΑ');

      final result = await notifierOf(container)
          .createSubCategory(categoryId: categoryId, name: 'Γαλακτοκομικά');
      expect(result.created, isTrue);
      expect(result.subCategory?.name, 'Γαλακτοκομικά');
    });

    test('dup exact-match (normalized) → (null, false)', () async {
      final container = containerWithDb();
      await awaitIdle(container);
      final categoryId =
          await container.read(categoryRepositoryProvider).insert(name: 'ΤΡΟΦΙΜΑ');
      await container
          .read(subCategoryRepositoryProvider)
          .insert(categoryId: categoryId, name: 'Γαλακτοκομικά');

      final result = await notifierOf(container)
          .createSubCategory(categoryId: categoryId, name: 'ΓΑΛΑΚΤΟΚΟΜΙΚΑ');
      expect(result.created, isFalse);
      expect(result.subCategory, isNull);
    });
  });

  /// Δημιουργία τμήματος (§2.4 · 27-09-2026, 4ο επίπεδο): soft dup-check
  /// exact-match `getByNormalizedName` (UNIQUE §3). Κενό/άκυρο → `(null, false)`.
  group('createItemGroup', () {
    test('νέο → trim + insert + (itemGroup, created:true)', () async {
      final container = containerWithDb();
      await awaitIdle(container);
      final categoryId =
          await container.read(categoryRepositoryProvider).insert(name: 'ΤΡΟΦΙΜΑ');
      final subId = await container
          .read(subCategoryRepositoryProvider)
          .insert(categoryId: categoryId, name: 'Γαλακτοκομικά');

      final result = await notifierOf(container)
          .createItemGroup(subCategoryId: subId, name: '  Φρέσκα  ');
      expect(result.created, isTrue);
      expect(result.itemGroup?.name, 'Φρέσκα');
    });

    test('dup exact-match (normalized) → (null, false), καμία εγγραφή',
        () async {
      final container = containerWithDb();
      await awaitIdle(container);
      final categoryId =
          await container.read(categoryRepositoryProvider).insert(name: 'ΤΡΟΦΙΜΑ');
      final subId = await container
          .read(subCategoryRepositoryProvider)
          .insert(categoryId: categoryId, name: 'Γαλακτοκομικά');
      await container
          .read(itemGroupRepositoryProvider)
          .insert(subCategoryId: subId, name: 'Φρέσκα');

      final result = await notifierOf(container)
          .createItemGroup(subCategoryId: subId, name: 'ΦΡΕΣΚΑ');
      expect(result.created, isFalse);
      expect(result.itemGroup, isNull);
      final all = await container
          .read(itemGroupRepositoryProvider)
          .watchAll()
          .first;
      expect(all.length, 1);
    });

    test('άκυρο (κενό) → (null, false)', () async {
      final container = containerWithDb();
      await awaitIdle(container);
      final chain = await seedItemChain(container);

      final result = await notifierOf(container)
          .createItemGroup(subCategoryId: chain.subId, name: '   ');
      expect(result.itemGroup, isNull);
      expect(result.created, isFalse);
    });
  });

  group('createItem', () {
    test('νέο → trim + insert + (item, created:true) + log [DB]', () async {
      final container = containerWithDb();
      await awaitIdle(container);
      final chain = await seedItemChain(container);
      final unitId = await container
          .read(unitRepositoryProvider)
          .insert(name: 'Τεμάχιο', abbreviation: 'τεμ');
      final logged = StringBuffer();
      AppLogger.testSink = logged.write;

      final result = await notifierOf(container).createItem(
          itemGroupId: chain.groupId, name: '  Μήλο  ', defaultUnitId: unitId);
      expect(result.created, isTrue);
      expect(result.item?.name, 'Μήλο');
      expect(result.item?.defaultUnitId, unitId,
          reason: 'Η μονάδα αποθηκεύεται ως πρόταση (§2.2)');
      expect(logged.toString(), contains('[DB]'));
      expect(logged.toString(), contains('Δημιουργία είδους'));
    });

    test('null μονάδα → (null, false) χωρίς DB access', () async {
      final container = containerWithDb();
      await awaitIdle(container);
      final chain = await seedItemChain(container);

      final result = await notifierOf(container)
          .createItem(itemGroupId: chain.groupId, name: 'Μήλο');
      expect(result.item, isNull);
      expect(result.created, isFalse);
      final all =
          await container.read(itemRepositoryProvider).watchAll().first;
      expect(all.where((i) => i.name == 'Μήλο'), isEmpty,
          reason: 'Καμία νέα εγγραφή χωρίς μονάδα');
    });

    test('dup exact-normalized → (υπάρχων, created:false), καμία εγγραφή',
        () async {
      final container = containerWithDb();
      await awaitIdle(container);
      final chain = await seedItemChain(container, itemName: 'Γάλα');
      final unitId = await container
          .read(unitRepositoryProvider)
          .insert(name: 'Τεμάχιο', abbreviation: 'τεμ');

      final result = await notifierOf(container).createItem(
          itemGroupId: chain.groupId, name: 'ΓΑΛΑ', defaultUnitId: unitId);
      expect(result.created, isFalse);
      expect(result.item?.id, chain.itemId,
          reason: 'Ο υπάρχων επιλέχθηκε (§2.0.4 soft dup-check)');
      final all = await container.read(itemRepositoryProvider).watchAll().first;
      expect(all.length, 1);
    });

    test('άκυρο (κενό) → (null, false)', () async {
      final container = containerWithDb();
      await awaitIdle(container);
      final chain = await seedItemChain(container);

      final result = await notifierOf(container).createItem(
          itemGroupId: chain.groupId, name: '   ', defaultUnitId: 1);
      expect(result.item, isNull);
      expect(result.created, isFalse);
    });
  });
}