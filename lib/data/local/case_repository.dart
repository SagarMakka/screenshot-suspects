import '../../domain/game_engine/case_generator.dart';
import '../../domain/game_engine/scoring.dart';
import '../../domain/game_engine/streak_service.dart';
import '../models/game_models.dart';
import 'app_database.dart';

class ArchiveDay {
  const ArchiveDay({
    required this.date,
    required this.dateKey,
    required this.dailyNumber,
    required this.status,
    this.gameCase,
    this.result,
  });

  final DateTime date;
  final String dateKey;
  final int dailyNumber;
  final ArchiveStatus status;
  final GameCase? gameCase;
  final CaseResult? result;
}

enum ArchiveStatus { completed, today, missed, lockedFuture }

class LocalCaseRepository {
  LocalCaseRepository({
    required this.database,
    required this.seedLoader,
    this.generator = const ProceduralCaseGenerator(),
    this.scoring = const ScoringEngine(),
    this.streakService = const StreakService(),
  });

  final AppDatabase database;
  final SeedCaseLoader seedLoader;
  final ProceduralCaseGenerator generator;
  final ScoringEngine scoring;
  final StreakService streakService;

  List<HandcraftedSeed>? _seeds;

  Future<List<HandcraftedSeed>> seeds() async {
    return _seeds ??= await seedLoader.load();
  }

  Future<GameCase> caseForDate(DateTime date) async {
    final key = dateKey(date);
    final cached = await database.caseForDate(key);
    if (cached != null) {
      return cached;
    }
    final dailyIndex = dailyIndexForDate(date);
    final loadedSeeds = await seeds();
    final seed = dailyIndex < loadedSeeds.length ? loadedSeeds[dailyIndex] : null;
    final gameCase = generator.generate(
      dailyIndex: dailyIndex,
      date: date,
      seed: seed,
    );
    await database.upsertGeneratedCase(
      gameCase,
      isSeed: seed != null,
    );
    return gameCase;
  }

  Future<CaseResult?> resultForDate(DateTime date) {
    return database.resultForDate(dateKey(date));
  }

  Future<List<CaseResult>> allResults() => database.allResults();

  Future<GameStats> stats({DateTime? asOf}) async {
    final results = await allResults();
    return streakService.buildStats(
      results: results,
      asOf: asOf ?? DateTime.now(),
    );
  }

  Future<CaseResult> completeCase({
    required GameCase gameCase,
    required int elapsedSeconds,
    required int wrongTaps,
    required int wrongPlacements,
    required int wrongAccusations,
    required int hintsUsed,
  }) async {
    final score = scoring.score(
      gameCase: gameCase,
      wrongTaps: wrongTaps,
      wrongPlacements: wrongPlacements,
      wrongAccusations: wrongAccusations,
      hintsUsed: hintsUsed,
      elapsedSeconds: elapsedSeconds,
    );
    final base = CaseResult(
      caseId: gameCase.id,
      dateKey: gameCase.dateKey,
      dailyNumber: gameCase.dailyNumber,
      elapsedSeconds: elapsedSeconds,
      mistakes: wrongTaps + wrongPlacements + wrongAccusations,
      hintsUsed: hintsUsed,
      teaAccuracy: score.teaAccuracy,
      ratingTitle: score.ratingTitle,
      completedAt: DateTime.now(),
      resultGrid: const [],
    );
    final result = CaseResult(
      caseId: base.caseId,
      dateKey: base.dateKey,
      dailyNumber: base.dailyNumber,
      elapsedSeconds: base.elapsedSeconds,
      mistakes: base.mistakes,
      hintsUsed: base.hintsUsed,
      teaAccuracy: base.teaAccuracy,
      ratingTitle: base.ratingTitle,
      completedAt: base.completedAt,
      resultGrid: resultGridFor(base),
    );
    await database.saveResult(result);
    return result;
  }

  Future<List<ArchiveDay>> archive({required DateTime today, int days = 31}) async {
    final results = {for (final result in await allResults()) result.dateKey: result};
    final generated = {
      for (final gameCase in await database.generatedCases()) gameCase.dateKey: gameCase,
    };
    final start = today.subtract(Duration(days: days - 1));
    return List.generate(days, (index) {
      final date = DateTime(start.year, start.month, start.day + index);
      final key = dateKey(date);
      final dailyNumber = dailyIndexForDate(date) + 1;
      final result = results[key];
      final gameCase = generated[key];
      final status = result != null
          ? ArchiveStatus.completed
          : key == dateKey(today)
              ? ArchiveStatus.today
              : date.isAfter(today)
                  ? ArchiveStatus.lockedFuture
                  : ArchiveStatus.missed;
      return ArchiveDay(
        date: date,
        dateKey: key,
        dailyNumber: dailyNumber,
        status: status,
        gameCase: gameCase,
        result: result,
      );
    }).reversed.toList(growable: false);
  }

  Future<void> resetProgress() => database.clearProgress();
}
