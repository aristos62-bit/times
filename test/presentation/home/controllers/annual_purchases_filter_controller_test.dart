/// Unit tests — `AnnualPurchasesFilterController` (§2.1 · 31-10-2026 —
/// 7ο γράφημα Κεντρικής).
///
/// Καθαρό `Notifier` χωρίς DB/prefs → plain `ProviderContainer` (pattern
/// `home_chart_config_controller_test`). Ελέγχονται οι κανόνες αλυσίδας:
/// supplier ορθογώνιος · category/subCategory μηδενίζουν τα παιδιά · clearAll.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:times/presentation/home/controllers/annual_purchases_filter_controller.dart';
import 'package:times/presentation/home/state/annual_purchases_filter.dart';

void main() {
  late ProviderContainer container;
  late AnnualPurchasesFilterController controller;

  setUp(() {
    container = ProviderContainer();
    addTearDown(container.dispose);
    controller = container.read(annualPurchasesFilterProvider.notifier);
  });

  AnnualPurchasesFilter read() => container.read(annualPurchasesFilterProvider);

  group('AnnualPurchasesFilterController', () {
    test('αρχική κατάσταση: κανένα φίλτρο (isEmpty)', () {
      expect(read().isEmpty, isTrue);
      expect(read().hasCatalogFilter, isFalse);
    });

    test('προμηθευτής: κρατά τα βαθύτερα φίλτρα (orthogonal άξονας)', () {
      controller.selectCategory(1);
      controller.selectSubCategory(2);
      controller.selectItemGroup(3);
      controller.selectSupplier(9);
      expect(read().supplierId, 9);
      expect(read().categoryId, 1);
      expect(read().subCategoryId, 2);
      expect(read().itemGroupId, 3);
      // Αλλαγή προμηθευτή → τα υπόλοιπα μένουν.
      controller.selectSupplier(10);
      expect(read().supplierId, 10);
      expect(read().itemGroupId, 3);
    });

    test('κατηγορία: μηδενίζει υποκατηγορία + τμήμα', () {
      controller.selectCategory(1);
      controller.selectSubCategory(2);
      controller.selectItemGroup(3);
      controller.selectCategory(4);
      expect(read().categoryId, 4);
      expect(read().subCategoryId, isNull);
      expect(read().itemGroupId, isNull);
    });

    test('υποκατηγορία: μηδενίζει τμήμα (κρατά κατηγορία)', () {
      controller.selectCategory(1);
      controller.selectSubCategory(2);
      controller.selectItemGroup(3);
      controller.selectSubCategory(5);
      expect(read().categoryId, 1);
      expect(read().subCategoryId, 5);
      expect(read().itemGroupId, isNull);
    });

    test('τμήμα: μόνο αυτό', () {
      controller.selectCategory(1);
      controller.selectItemGroup(3);
      expect(read().categoryId, 1);
      expect(read().itemGroupId, 3);
    });

    test('clearAll: πλήρες reset (null σε όλα)', () {
      controller.selectSupplier(9);
      controller.selectCategory(1);
      controller.selectSubCategory(2);
      controller.clearAll();
      expect(read().isEmpty, isTrue);
    });

    test('hasCatalogFilter: true μόνο με φίλτρο καταλόγου', () {
      controller.selectSupplier(9);
      expect(read().hasCatalogFilter, isFalse);
      controller.selectItemGroup(3);
      expect(read().hasCatalogFilter, isTrue);
    });

    test('equality gate: ίδια επιλογή → καμία ειδοποίηση', () {
      var notifications = 0;
      container.listen(annualPurchasesFilterProvider, (_, _) {
        notifications++;
      });
      controller.selectSupplier(null); // ήδη null
      controller.selectCategory(null);
      controller.clearAll(); // ήδη κενό
      expect(notifications, 0);
      controller.selectSupplier(1);
      expect(notifications, 1);
      controller.selectSupplier(1); // ίδιο
      expect(notifications, 1);
    });
  });
}
