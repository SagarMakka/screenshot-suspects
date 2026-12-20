import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/storage/settings_store.dart';
import 'data/local/app_database.dart';
import 'data/local/case_repository.dart';
import 'domain/game_engine/case_generator.dart';
import 'features/game_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final database = await AppDatabase.open();
  final settingsStore = await SettingsStore.open();
  final repository = LocalCaseRepository(
    database: database,
    seedLoader: const SeedCaseLoader(),
  );
  final controller = GameController(
    repository: repository,
    settingsStore: settingsStore,
  );
  await controller.load();

  runApp(
    ProviderScope(
      overrides: [
        gameControllerProvider.overrideWith((ref) => controller),
      ],
      child: const ScreenshotSuspectsApp(),
    ),
  );
}
