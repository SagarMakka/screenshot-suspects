import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_suspects/data/local/app_database.dart';
import 'package:screenshot_suspects/data/local/case_repository.dart';
import 'package:screenshot_suspects/domain/game_engine/case_generator.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
  });

  test('archive stores completed case and migration metadata exists', () async {
    final database = await AppDatabase.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    addTearDown(database.close);
    final repository = LocalCaseRepository(
      database: database,
      seedLoader: const SeedCaseLoader(),
    );
    final date = DateTime.utc(2026, 5, 8);
    final gameCase = await repository.caseForDate(date);
    final result = await repository.completeCase(
      gameCase: gameCase,
      elapsedSeconds: 90,
      wrongTaps: 0,
      wrongPlacements: 0,
      wrongAccusations: 0,
      hintsUsed: 0,
    );

    expect(await database.getMeta('schema_version'), '1');
    expect(await database.resultForDate(dateKey(date)), isNotNull);
    final archive = await repository.archive(today: date, days: 1);
    expect(archive.single.result?.caseId, result.caseId);
  });

  test('Android manifest does not request INTERNET permission', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest.contains('android.permission.INTERNET'), isFalse);
  });

  test('no Firebase, ad, analytics, backend, or HTTP dependencies are declared', () {
    final pubspec = File('pubspec.yaml').readAsStringSync().toLowerCase();
    for (final forbidden in [
      'firebase',
      'google_mobile_ads',
      'appsflyer',
      'analytics',
      'remote_config',
      'http:',
      'dio:',
    ]) {
      expect(pubspec.contains(forbidden), isFalse, reason: '$forbidden found');
    }
  });
}
