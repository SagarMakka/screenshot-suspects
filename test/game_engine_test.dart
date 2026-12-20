import 'package:flutter_test/flutter_test.dart';
import 'package:screenshot_suspects/domain/game_engine/case_generator.dart';
import 'package:screenshot_suspects/domain/game_engine/scoring.dart';
import 'package:screenshot_suspects/domain/game_engine/streak_service.dart';

import 'package:screenshot_suspects/data/models/game_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('daily case generation', () {
    test('730 daily cases can be generated without duplicate fatal IDs', () async {
      final seeds = await const SeedCaseLoader().load();
      final generator = const ProceduralCaseGenerator();
      final ids = <String>{};

      for (var i = 0; i < totalDailyContentCount; i++) {
        final date = launchEpoch.add(Duration(days: i));
        final gameCase = generator.generate(
          dailyIndex: dailyIndexForDate(date),
          date: date,
          seed: i < seeds.length ? seeds[i] : null,
        );
        expect(ids.add(gameCase.id), isTrue);
        _expectValidCase(gameCase);
      }
    });

    test('same date produces the same case', () async {
      final seeds = await const SeedCaseLoader().load();
      final generator = const ProceduralCaseGenerator();
      final date = DateTime.utc(2026, 5, 8);
      final index = dailyIndexForDate(date);
      final first = generator.generate(
        dailyIndex: index,
        date: date,
        seed: index < seeds.length ? seeds[index] : null,
      );
      final second = generator.generate(
        dailyIndex: index,
        date: date,
        seed: index < seeds.length ? seeds[index] : null,
      );

      expect(first.toJson(), second.toJson());
    });

    test('handcrafted seed catalog includes 30 cases', () async {
      final seeds = await const SeedCaseLoader().load();
      expect(seeds, hasLength(30));
    });
  });

  group('scoring and streaks', () {
    test('scoring clamps between 0 and 100', () {
      final gameCase = const ProceduralCaseGenerator().generate(
        dailyIndex: 0,
        date: launchEpoch,
      );
      final scoring = const ScoringEngine();

      expect(
        scoring
            .score(
              gameCase: gameCase,
              wrongTaps: 0,
              wrongPlacements: 0,
              wrongAccusations: 0,
              hintsUsed: 0,
              elapsedSeconds: 1,
            )
            .teaAccuracy,
        100,
      );
      expect(
        scoring
            .score(
              gameCase: gameCase,
              wrongTaps: 20,
              wrongPlacements: 20,
              wrongAccusations: 20,
              hintsUsed: 20,
              elapsedSeconds: 999,
            )
            .teaAccuracy,
        0,
      );
    });

    test('streak increments for consecutive completions', () {
      final service = const StreakService();
      final stats = service.buildStats(
        asOf: DateTime.utc(2026, 1, 3),
        results: [
          _result('2026-01-01', 1),
          _result('2026-01-02', 2),
          _result('2026-01-03', 3),
        ],
      );

      expect(stats.currentStreak, 3);
      expect(stats.bestStreak, 3);
    });

    test('streak resets when a day is missed', () {
      final service = const StreakService();
      final stats = service.buildStats(
        asOf: DateTime.utc(2026, 1, 4),
        results: [
          _result('2026-01-01', 1),
          _result('2026-01-03', 3),
        ],
      );

      expect(stats.currentStreak, 1);
      expect(stats.bestStreak, 1);
    });
  });
}

void _expectValidCase(GameCase gameCase) {
  expect(gameCase.cast.map((item) => item.id), contains(gameCase.finalCulpritId));
  expect(gameCase.evidenceIds, isNotEmpty);
  for (final evidenceId in gameCase.evidenceIds) {
    expect(gameCase.clues.map((item) => item.id), contains(evidenceId));
  }
  final contradiction = gameCase.puzzleSteps.firstWhere(
    (step) => step.type == PuzzleStepType.tapContradiction,
  );
  expect(contradiction.correctMessageIds, isNotEmpty);
  for (final messageId in contradiction.correctMessageIds) {
    expect(gameCase.messages.map((item) => item.messageId), contains(messageId));
  }
  final culpritEvidence = gameCase.clues.where(
    (clue) => clue.provesCharacterId == gameCase.finalCulpritId,
  );
  expect(culpritEvidence, isNotEmpty);
}

CaseResult _result(String dateKey, int dailyNumber) {
  return CaseResult(
    caseId: 'case_$dateKey',
    dateKey: dateKey,
    dailyNumber: dailyNumber,
    elapsedSeconds: 120,
    mistakes: 0,
    hintsUsed: 0,
    teaAccuracy: 100,
    ratingTitle: 'God-Level Screenshot Lawyer',
    completedAt: DateTime.parse(dateKey),
    resultGrid: const ['🟩', '🟩', '🟩', '🟩'],
  );
}
