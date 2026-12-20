import '../../data/models/game_models.dart';

class ScoreBreakdown {
  const ScoreBreakdown({
    required this.teaAccuracy,
    required this.ratingTitle,
    required this.noMistakeBonus,
    required this.speedBonus,
  });

  final int teaAccuracy;
  final String ratingTitle;
  final bool noMistakeBonus;
  final bool speedBonus;
}

class ScoringEngine {
  const ScoringEngine();

  ScoreBreakdown score({
    required GameCase gameCase,
    required int wrongTaps,
    required int wrongPlacements,
    required int wrongAccusations,
    required int hintsUsed,
    required int elapsedSeconds,
  }) {
    var score = 100;
    score -= wrongTaps * 8;
    score -= wrongPlacements * 12;
    score -= wrongAccusations * 15;
    score -= hintsUsed * 5;
    final noMistakeBonus =
        wrongTaps + wrongPlacements + wrongAccusations + hintsUsed == 0;
    final speedBonus = elapsedSeconds <= gameCase.estimatedPlayTimeSeconds;
    if (noMistakeBonus) {
      score += 5;
    }
    if (speedBonus) {
      score += 5;
    }
    final clamped = score.clamp(0, 100);
    return ScoreBreakdown(
      teaAccuracy: clamped,
      ratingTitle: ratingFor(clamped),
      noMistakeBonus: noMistakeBonus,
      speedBonus: speedBonus,
    );
  }

  String ratingFor(int score) {
    if (score == 100) {
      return 'God-Level Screenshot Lawyer';
    }
    if (score >= 90) {
      return 'Receipt King';
    }
    if (score >= 80) {
      return 'Drama Analyst';
    }
    if (score >= 70) {
      return 'Almost Detective';
    }
    if (score >= 60) {
      return 'Tea Intern';
    }
    return 'Suspect Yourself';
  }
}

List<String> resultGridFor(CaseResult result) {
  final safe = result.teaAccuracy >= 85 ? '🟩' : '🟨';
  final mistakes = result.mistakes == 0 ? '🟩' : '🟧';
  final hints = result.hintsUsed == 0 ? '🟩' : '🟨';
  final speed = result.elapsedSeconds <= 210 ? '🟩' : '🟨';
  return [safe, mistakes, hints, speed];
}
