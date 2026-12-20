import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../core/haptics/game_haptics.dart';
import '../core/storage/settings_store.dart';
import '../data/local/case_repository.dart';
import '../data/models/game_models.dart';

final gameControllerProvider = ChangeNotifierProvider<GameController>((ref) {
  throw UnimplementedError('GameController must be provided at app startup.');
});

class GameController extends ChangeNotifier {
  GameController({
    required this.repository,
    required this.settingsStore,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now {
    settings = settingsStore.load();
    GameHaptics.enabled = settings.hapticsOn;
  }

  final LocalCaseRepository repository;
  final SettingsStore settingsStore;
  final DateTime Function() _now;

  bool isLoading = true;
  GameSettings settings = GameSettings.defaults;
  GameCase? todayCase;
  CaseResult? todayResult;
  CaseResult? latestResult;
  GameStats stats = GameStats.empty;
  List<CaseResult> results = const [];
  List<ArchiveDay> archiveDays = const [];

  DateTime get today => _now();

  Future<void> load() async {
    isLoading = true;
    notifyListeners();
    final now = today;
    todayCase = await repository.caseForDate(now);
    todayResult = await repository.resultForDate(now);
    await _refreshDerived(now);
    isLoading = false;
    notifyListeners();
  }

  Future<GameCase> caseForDate(DateTime date) => repository.caseForDate(date);

  Future<CaseResult> completeCase({
    required GameCase gameCase,
    required int elapsedSeconds,
    required int wrongTaps,
    required int wrongPlacements,
    required int wrongAccusations,
    required int hintsUsed,
  }) async {
    final result = await repository.completeCase(
      gameCase: gameCase,
      elapsedSeconds: elapsedSeconds,
      wrongTaps: wrongTaps,
      wrongPlacements: wrongPlacements,
      wrongAccusations: wrongAccusations,
      hintsUsed: hintsUsed,
    );
    latestResult = result;
    if (gameCase.dateKey == todayCase?.dateKey) {
      todayResult = result;
    }
    await _refreshDerived(today);
    notifyListeners();
    return result;
  }

  Future<void> updateSettings(GameSettings next) async {
    settings = next;
    GameHaptics.enabled = next.hapticsOn;
    await settingsStore.save(next);
    notifyListeners();
  }

  Future<void> resetProgress() async {
    await repository.resetProgress();
    latestResult = null;
    await load();
  }

  Future<void> _refreshDerived(DateTime now) async {
    stats = await repository.stats(asOf: now);
    results = await repository.allResults();
    archiveDays = await repository.archive(today: now, days: 35);
  }
}
