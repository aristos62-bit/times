/// Tests `BackupRestoreController` — ProviderContainer με file-backed DB +
/// fake picker + FakePathProvider (Φάση 4 Βήμα 5, §2.3). Χωρίς FakeAsync:
/// real IO σε temp files, κανένα pending timer.
library;

import 'dart:io';

import 'package:drift/native.dart';
import 'package:excel/excel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:times/core/constants/app_constants.dart';
import 'package:times/core/errors/app_exceptions.dart';
import 'package:times/core/logging/app_logger.dart';
import 'package:times/data/local/app_database.dart';
import 'package:times/data/local/daos/category_dao.dart';
import 'package:times/data/local/daos/item_dao.dart';
import 'package:times/data/local/daos/item_group_dao.dart';
import 'package:times/data/local/daos/sub_category_dao.dart';
import 'package:times/data/local/daos/unit_dao.dart';
import 'package:times/data/providers/backup_file_picker.dart';
import 'package:times/data/providers/database_providers.dart';
import 'package:times/data/providers/settings_providers.dart';
import 'package:times/data/repositories/settings_repository.dart';
import 'package:times/domain/services/backup_service.dart';
import 'package:times/presentation/price_entry/controllers/receipt_form_controller.dart';
import 'package:times/presentation/settings/controllers/backup_restore_controller.dart';

import '../../../helpers/fake_path_provider.dart';

/// Fake picker — προγραμματιζόμενο save/pick αποτέλεσμα.
final class FakeBackupPicker implements BackupFilePicker {
  bool saveResult = true;
  bool throwOnSave = false;
  String? lastFileName;
  List<int>? lastBytes;

  @override
  Future<bool> saveBytes({
    required String fileName,
    required List<int> bytes,
  }) async {
    if (throwOnSave) throw Exception('picker boom');
    lastFileName = fileName;
    lastBytes = bytes;
    return saveResult;
  }

  @override
  Future<String?> pickSingleFile() async => null;
}

/// Fake settings repo — μόνο η αποθήκευση της τελευταίας εξαγωγής πετάει.
final class _FailingExportSaveRepository implements SettingsRepository {
  @override
  DateTime? readLastBackupExport() => null;

  @override
  Future<void> saveLastBackupExport(DateTime value) async {
    throw StateError('save fail');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('not used');
}

void main() {
  late Directory tmpRoot;
  late AppDatabase db;
  late FakeBackupPicker picker;
  late ProviderContainer container;
  late SharedPreferences prefs;
  var n = 0;

  setUpAll(() {
    tmpRoot = Directory.systemTemp.createTempSync('backup_ctrl_test_');
    PathProviderPlatform.instance = FakePathProvider(tmpRoot.path);
  });

  tearDownAll(() async {
    // Windows κρατά καμιά φορά το file handle (house precedent seed test:
    // καθαρισμός best-effort, χωρίς flaky αποτυχία).
    for (var i = 0; i < 3; i++) {
      try {
        tmpRoot.deleteSync(recursive: true);
        return;
      } on PathAccessException {
        await Future<void>.delayed(const Duration(milliseconds: 500));
      }
    }
    try {
      tmpRoot.deleteSync(recursive: true);
    } catch (_) {
      // Best-effort (βλ. seed_database_test).
    }
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    db = AppDatabase(
      executor: NativeDatabase(File('${tmpRoot.path}/c${n++}.sqlite')),
      skipSeed: true,
    );
    picker = FakeBackupPicker();
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        backupFilePickerProvider.overrideWithValue(picker),
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
    );
  });

  tearDown(() {
    container.dispose();
    return db.closeSafely();
  });

  BackupRestoreController controller() =>
      container.read(backupRestoreControllerProvider.notifier);

  group('BackupRestoreController.exportBackup', () {
    test('επιτυχία → ok + filename.sqlite + bytes', () async {
      final result = await controller().exportBackup();
      expect(result.ok, isTrue);
      expect(picker.lastFileName, endsWith('.sqlite'));
      expect(picker.lastFileName, startsWith('times_backup_'));
      expect(picker.lastBytes, isNotEmpty);
      expect(container.read(lastBackupExportProvider), isNotNull);
      expect(
        container.read(settingsRepositoryProvider).readLastBackupExport(),
        isNotNull,
      );
      expect(
        container.read(backupRestoreControllerProvider).isWorking,
        isFalse,
      );
    });

    test(
      'ακύρωση picker → (ok:false, error:null), χωρίς snackbar-λόγο',
      () async {
        picker.saveResult = false;
        final result = await controller().exportBackup();
        expect(result.ok, isFalse);
        expect(result.error, isNull);
        expect(container.read(lastBackupExportProvider), isNull);
      },
    );

    test(
      'ακύρωση μετά από επιτυχημένη εξαγωγή → κρατά την προηγούμενη',
      () async {
        final first = await controller().exportBackup();
        expect(first.ok, isTrue);
        final saved = container.read(lastBackupExportProvider);
        expect(saved, isNotNull);

        picker.saveResult = false;
        final second = await controller().exportBackup();

        expect(second.ok, isFalse);
        expect(container.read(lastBackupExportProvider), saved);
      },
    );

    test('αποτυχία αποθήκευσης ημερομηνίας → η εξαγωγή παραμένει ok', () async {
      final lines = <String>[];
      AppLogger.testSink = lines.add;
      addTearDown(AppLogger.resetTestSink);
      final c = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          backupFilePickerProvider.overrideWithValue(picker),
          sharedPreferencesProvider.overrideWithValue(prefs),
          settingsRepositoryProvider.overrideWithValue(
            _FailingExportSaveRepository(),
          ),
        ],
      );
      addTearDown(c.dispose);

      final result = await c
          .read(backupRestoreControllerProvider.notifier)
          .exportBackup();

      expect(result.ok, isTrue);
      expect(c.read(lastBackupExportProvider), isNotNull);
      expect(lines.join('\n'), contains('Αποθήκευση τελευταίας εξαγωγής'));
    });

    test(
      'σφάλμα picker → BackupCreationException (isWorking σβήνει)',
      () async {
        picker.throwOnSave = true;
        await expectLater(
          controller().exportBackup(),
          throwsA(isA<BackupCreationException>()),
        );
        expect(
          container.read(backupRestoreControllerProvider).isWorking,
          isFalse,
        );
      },
    );
  });

  group('BackupRestoreController.exportCatalog (§2.3 · 30-09-2026)', () {
    Future<void> seedCatalog() async {
      final kiloId = await UnitDao(db)
          .insert(name: 'Κιλό', abbreviation: 'κιλ', allowsDecimal: true);
      final catId = await CategoryDao(db).insert(name: 'ΤΡΟΦΙΜΑ');
      final subId = await SubCategoryDao(db)
          .insert(categoryId: catId, name: 'Γαλακτοκομικά');
      final groupId = await ItemGroupDao(db)
          .insert(subCategoryId: subId, name: 'Φρέσκα');
      await ItemDao(db)
          .insert(itemGroupId: groupId, name: 'Γάλα', defaultUnitId: kiloId);
    }

    test('επιτυχία → ok + times_catalog_*.xlsx + 2 γραμμές', () async {
      await seedCatalog();
      final result = await controller().exportCatalog();
      expect(result.ok, isTrue);
      expect(picker.lastFileName, startsWith('times_catalog_'));
      expect(picker.lastFileName, endsWith('.xlsx'));
      expect(picker.lastBytes, isNotEmpty);
      expect(container.read(lastBackupExportProvider), isNull);
      final excel = Excel.decodeBytes(picker.lastBytes!);
      expect(excel.tables.keys.toList(), ['Κατάλογος']);
      expect(excel.tables['Κατάλογος']!.rows, hasLength(2));
      expect(
        container.read(backupRestoreControllerProvider).isWorking,
        isFalse,
      );
    });

    test('δεν αλλάζει την ημερομηνία μετά από εξαγωγή backup', () async {
      final backup = await controller().exportBackup();
      expect(backup.ok, isTrue);
      final saved = container.read(lastBackupExportProvider);
      expect(saved, isNotNull);

      final catalog = await controller().exportCatalog();

      expect(catalog.ok, isTrue);
      expect(container.read(lastBackupExportProvider), saved);
    });

    test('άδειος κατάλογος → headers only + ok', () async {
      final result = await controller().exportCatalog();
      expect(result.ok, isTrue);
      final excel = Excel.decodeBytes(picker.lastBytes!);
      expect(excel.tables['Κατάλογος']!.rows, hasLength(1));
    });

    test('ακύρωση picker → (ok:false, error:null)', () async {
      picker.saveResult = false;
      final result = await controller().exportCatalog();
      expect(result.ok, isFalse);
      expect(result.error, isNull);
    });

    test('σφάλμα picker → CatalogExportException (isWorking σβήνει)', () async {
      picker.throwOnSave = true;
      await expectLater(
        controller().exportCatalog(),
        throwsA(isA<CatalogExportException>()),
      );
      expect(
        container.read(backupRestoreControllerProvider).isWorking,
        isFalse,
      );
    });
  });

  group('BackupRestoreController.validateCandidate', () {
    test('άκυρο path → (ok:false, error:invalidBackupFile)', () async {
      final result = await controller().validateCandidate(
        '${tmpRoot.path}/missing.sqlite',
      );
      expect(result.ok, isFalse);
      expect(result.error, isNotNull);
    });

    test('έγκυρο snapshot → (ok:true)', () async {
      final service = BackupService(db);
      final snap = '${tmpRoot.path}/cand.sqlite';
      await service.exportSnapshot(snap);
      final result = await controller().validateCandidate(snap);
      expect(result.ok, isTrue);
    });
  });

  group('BackupRestoreController.restoreBackup', () {
    test('επιτυχία → ok + auto-backup + reset φόρμας', () async {
      final service = BackupService(db);
      final snap = '${tmpRoot.path}/rest.sqlite';
      await service.exportSnapshot(snap);

      final result = await controller().restoreBackup(snap);
      expect(result.ok, isTrue);
      // Auto-backup δημιουργήθηκε στο (fake) docs.
      final autos = tmpRoot
          .listSync()
          .whereType<File>()
          .where((f) => f.path.contains('auto_times_backup_'))
          .toList();
      expect(autos, isNotEmpty);
      // Φόρμα μηδενισμένη (stale ids θα έσκαγαν σε FK).
      final form = container.read(receiptFormControllerProvider);
      expect(form.supplier, isNull);
      expect(form.draftLines, isEmpty);
      expect(form.editingId, isNull);
    });

    test('retention: 6 παλιά autos + restore → 5 (30-09-2026)', () async {
      // Καθαρισμός autos προηγούμενων tests (ίδιο second = ίδιο filename
      // → το `VACUUM INTO` αποτυγχάνει σε υπάρχον target, όπως στο R4).
      for (final f in tmpRoot.listSync().whereType<File>().where(
        (f) => f.path.contains('auto_times_backup_'),
      )) {
        f.deleteSync();
      }
      for (var i = 1; i <= 6; i++) {
        final day = i.toString().padLeft(2, '0');
        File('${tmpRoot.path}/auto_times_backup_202003${day}_000000.sqlite')
            .writeAsStringSync('old');
      }
      final service = BackupService(db);
      final snap = '${tmpRoot.path}/ret_snap.sqlite';
      await service.exportSnapshot(snap);
      final result = await controller().restoreBackup(snap);
      expect(result.ok, isTrue);
      final autos = tmpRoot
          .listSync()
          .whereType<File>()
          .where((f) => f.path.contains('auto_times_backup_'))
          .toList();
      expect(autos.length, AppConstants.autoBackupRetentionCount);
    });

    test('restore μηδενίζει persisted trend-επιλογή (R4 · 01-10)', () async {
      // Καθαρισμός autos (ίδιο second = ίδιο filename → VACUUM INTO σε
      // υπάρχον target, όπως P3/R4-retention).
      for (final f in tmpRoot.listSync().whereType<File>().where(
        (f) => f.path.contains('auto_times_backup_'),
      )) {
        f.deleteSync();
      }
      SharedPreferences.setMockInitialValues({});
      final mockPrefs = await SharedPreferences.getInstance();
      await mockPrefs.setInt(AppConstants.trendSelectedItemKey, 7);
      final c2 = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          backupFilePickerProvider.overrideWithValue(picker),
          sharedPreferencesProvider.overrideWithValue(mockPrefs),
        ],
      );
      addTearDown(c2.dispose);
      // Προεπιλογή ορατή στο state (build διάβασε prefs).
      expect(c2.read(selectedTrendItemProvider), 7);
      final service = BackupService(db);
      final snap = '${tmpRoot.path}/trend_snap.sqlite';
      await service.exportSnapshot(snap);
      final result = await c2
          .read(backupRestoreControllerProvider.notifier)
          .restoreBackup(snap);
      expect(result.ok, isTrue);
      // State + persist καθαρά (ξένη βάση + ίδιο id = σιωπηλά λάθος είδος).
      expect(c2.read(selectedTrendItemProvider), isNull);
      expect(mockPrefs.getInt(AppConstants.trendSelectedItemKey), isNull);
    });

    test('άκυρο αρχείο → InvalidBackupFileException, βάση ΑΝΟΙΧΤΗ', () async {
      await expectLater(
        controller().restoreBackup('${tmpRoot.path}/missing.sqlite'),
        throwsA(isA<InvalidBackupFileException>()),
      );
      // Η βάση δεν έκλεισε (abort πριν το close — καμία απώλεια).
      final cats = await db.select(db.categories).get();
      expect(cats, isEmpty);
    });

    test(
      'αποτυχία replace μετά το close → rethrow + finally (30-09-2026)',
      () async {
        final lines = <String>[];
        AppLogger.testSink = lines.add;
        addTearDown(AppLogger.resetTestSink);
        // Εμπόδιο: directory στη θέση του target → το rename αποτυγχάνει
        // determinιστικά (copy→temp ΟΚ, rename όχι — παντού, όχι μόνο Win).
        // Προηγούμενα tests μπορεί να άφησαν ΑΡΧΕΙΟ στο path (success).
        final obstaclePath = '${tmpRoot.path}/times.sqlite';
        final leftover = File(obstaclePath);
        if (leftover.existsSync()) leftover.deleteSync();
        Directory(obstaclePath).createSync();
        // Προηγούμενα tests αφήνουν auto_* με ανάλυση δευτερολέπτου —
        // το `VACUUM INTO` αποτυγχάνει σε υπάρχον target (ίδιο second =
        // ίδιο filename) → καθαρισμός για determinιστικό auto-backup.
        for (final f in tmpRoot.listSync().whereType<File>().where(
          (f) => f.path.contains('auto_times_backup_'),
        )) {
          f.deleteSync();
        }
        final service = BackupService(db);
        final snap = '${tmpRoot.path}/blk_snap.sqlite';
        await service.exportSnapshot(snap);
        await expectLater(
          controller().restoreBackup(snap),
          throwsA(isA<RestoreBackupException>()),
        );
        // Το _guarded flag έσβησε + το catch/finally έτρεξε (rollback markers).
        expect(
          container.read(backupRestoreControllerProvider).isWorking,
          isFalse,
        );
        expect(lines.join('\n'), contains('rollback'));
      },
    );
  });
}
