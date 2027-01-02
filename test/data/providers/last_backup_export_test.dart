/// Unit tests — αποθήκευση/ανάγνωση τελευταίας εξαγωγής αντιγράφου
/// (#4α · 02-01-2027).
///
/// `lastBackupExportProvider`: sync read από SharedPreferences μέσω
/// `SettingsRepository`, best-effort `markExported` (ποτέ throw — σφάλμα
/// read → null, σφάλμα save → κρατά το state της συνεδρίας).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:times/core/constants/app_constants.dart';
import 'package:times/core/logging/app_logger.dart';
import 'package:times/data/providers/settings_providers.dart';
import 'package:times/data/repositories/settings_repository.dart';

/// Fake repository — προαιρετική αποτυχία σε read/save τελευταίας εξαγωγής.
final class _FailingBackupExportRepository implements SettingsRepository {
  _FailingBackupExportRepository({this.failRead = false, this.failSave = false});

  final bool failRead;
  final bool failSave;

  @override
  DateTime? readLastBackupExport() {
    if (failRead) throw StateError('read fail');
    return null;
  }

  @override
  Future<void> saveLastBackupExport(DateTime value) async {
    if (failSave) throw StateError('save fail');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('not used');
}

void main() {
  Future<ProviderContainer> makeContainer(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues(values);
    final prefs = await SharedPreferences.getInstance();
    return ProviderContainer.test(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
  }

  test('χωρίς τιμή → null', () async {
    final c = await makeContainer({});
    expect(c.read(lastBackupExportProvider), isNull);
  });

  test('άκυρη τιμή → null', () async {
    final c = await makeContainer({AppConstants.lastBackupExportKey: 'x'});
    expect(c.read(lastBackupExportProvider), isNull);
  });

  test('markExported → state + αποθήκευση + survives νέο container', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final c = ProviderContainer.test(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    final moment = DateTime(2027, 1, 2, 11, 30);

    await c.read(lastBackupExportProvider.notifier).markExported(moment);

    expect(c.read(lastBackupExportProvider), moment);
    expect(c.read(settingsRepositoryProvider).readLastBackupExport(), moment);
    expect(
      prefs.getString(AppConstants.lastBackupExportKey),
      moment.toIso8601String(),
    );
    final c2 = ProviderContainer.test(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    expect(c2.read(lastBackupExportProvider), moment);
  });

  test('read αποτυχία → null (χωρίς crash)', () {
    final lines = <String>[];
    AppLogger.testSink = lines.add;
    addTearDown(AppLogger.resetTestSink);
    final c = ProviderContainer.test(
      overrides: [
        settingsRepositoryProvider.overrideWithValue(
          _FailingBackupExportRepository(failRead: true),
        ),
      ],
    );

    expect(c.read(lastBackupExportProvider), isNull);
    expect(lines.join('\n'), contains('Ανάγνωση τελευταίας εξαγωγής'));
  });

  test('save αποτυχία → state μένει + ποτέ throw', () async {
    final lines = <String>[];
    AppLogger.testSink = lines.add;
    addTearDown(AppLogger.resetTestSink);
    final c = ProviderContainer.test(
      overrides: [
        settingsRepositoryProvider.overrideWithValue(
          _FailingBackupExportRepository(failSave: true),
        ),
      ],
    );
    final moment = DateTime(2027, 1, 2, 11, 30);

    await c.read(lastBackupExportProvider.notifier).markExported(moment);

    expect(c.read(lastBackupExportProvider), moment);
    expect(lines.join('\n'), contains('Αποθήκευση τελευταίας εξαγωγής'));
  });
}
