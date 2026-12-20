import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_suspects/core/storage/settings_store.dart';
import 'package:screenshot_suspects/data/local/app_database.dart';
import 'package:screenshot_suspects/data/local/case_repository.dart';
import 'package:screenshot_suspects/domain/game_engine/case_generator.dart';
import 'package:screenshot_suspects/features/game_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(sqfliteFfiInit);

  test('app launch data loads local daily case without internet', () async {
    SharedPreferences.setMockInitialValues({});
    final database = await AppDatabase.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    addTearDown(database.close);
    final controller = GameController(
      repository: LocalCaseRepository(
        database: database,
        seedLoader: const SeedCaseLoader(),
      ),
      settingsStore: await SettingsStore.open(),
      now: () => DateTime.utc(2026, 1, 1),
    );

    await controller.load();

    expect(controller.todayCase?.title, 'The ₹499 Pizza Bill Mystery');
    expect(controller.isLoading, isFalse);
  });
}
