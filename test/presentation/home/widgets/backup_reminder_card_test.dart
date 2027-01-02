/// Widget tests — `BackupReminderCard` (#4β · 02-01-2027).
///
/// Η κάρτα εμφανίζεται ΜΟΝΟ όταν υπάρχουν αποδείξεις και (ποτέ εξαγωγή ή
/// ≥14 ημέρες). Overrides: prefs (τελευταία εξαγωγή), `hasReceiptsProvider`,
/// `todayProvider` (σταθερή ημέρα, χωρίς Timer). Responsive 3 μεγέθη, dark,
/// semantics.
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:times/core/constants/app_constants.dart';
import 'package:times/core/constants/app_strings.dart';
import 'package:times/core/theme/app_theme.dart';
import 'package:times/data/providers/backup_reminder_providers.dart';
import 'package:times/data/providers/settings_providers.dart';
import 'package:times/data/providers/stream_providers.dart';
import 'package:times/presentation/home/widgets/backup_reminder_card.dart';

void main() {
  Future<void> pumpCard(
    WidgetTester tester, {
    required bool hasReceipts,
    DateTime? lastExport,
    ThemeData? theme,
    Size size = const Size(800, 600),
  }) async {
    SharedPreferences.setMockInitialValues({
      if (lastExport != null)
        AppConstants.lastBackupExportKey: lastExport.toIso8601String(),
    });
    final prefs = await SharedPreferences.getInstance();
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          hasReceiptsProvider.overrideWithValue(hasReceipts),
          todayProvider.overrideWithBuild((ref, self) => DateTime(2027, 1, 20)),
        ],
        child: MaterialApp(
          theme: theme,
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: BackupReminderCard(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('BackupReminderCard', () {
    testWidgets('χωρίς αποδείξεις → δεν εμφανίζεται', (tester) async {
      await pumpCard(tester, hasReceipts: false);
      expect(find.byType(Card), findsNothing);
      expect(find.text(AppStrings.backupReminderTitle), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('αποδείξεις + ποτέ εξαγωγή → μήνυμα «ποτέ» + υπόδειξη', (
      tester,
    ) async {
      await pumpCard(tester, hasReceipts: true);
      expect(find.text(AppStrings.backupReminderTitle), findsOneWidget);
      expect(
        find.text(
          '${AppStrings.backupReminderNever} '
          '${AppStrings.backupReminderHomeHint}',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('αποδείξεις + 15 ημέρες → μήνυμα με ημέρες', (tester) async {
      await pumpCard(
        tester,
        hasReceipts: true,
        lastExport: DateTime(2027, 1, 5, 10),
      );
      expect(
        find.text(
          '${AppStrings.backupReminderOverdue(15)} '
          '${AppStrings.backupReminderHomeHint}',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('αποδείξεις + πρόσφατη εξαγωγή (2 ημέρες) → δεν εμφανίζεται', (
      tester,
    ) async {
      await pumpCard(
        tester,
        hasReceipts: true,
        lastExport: DateTime(2027, 1, 18, 10),
      );
      expect(find.byType(Card), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('mobile (320×568) — κανένα overflow', (tester) async {
      await pumpCard(
        tester,
        hasReceipts: true,
        lastExport: DateTime(2026, 12, 20, 10),
        size: const Size(320, 568),
      );
      expect(find.text(AppStrings.backupReminderTitle), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tablet (800×600) — κανένα overflow', (tester) async {
      await pumpCard(tester, hasReceipts: true, size: const Size(800, 600));
      expect(tester.takeException(), isNull);
    });

    testWidgets('desktop (1200×800) — κανένα overflow', (tester) async {
      await pumpCard(tester, hasReceipts: true, size: const Size(1200, 800));
      expect(tester.takeException(), isNull);
    });

    testWidgets('dark: αποδίδεται σωστά', (tester) async {
      await pumpCard(
        tester,
        hasReceipts: true,
        lastExport: DateTime(2027, 1, 5, 10),
        theme: AppTheme.dark,
      );
      expect(find.text(AppStrings.backupReminderTitle), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('semantics: τίτλος προσβάσιμος (§1.6)', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpCard(tester, hasReceipts: true);
      expect(
        find.bySemanticsLabel(RegExp(AppStrings.backupReminderTitle)),
        findsOneWidget,
      );
      handle.dispose();
    });
  });
}
