import '../../data/models/game_models.dart';
import 'case_generator.dart';

class StreakService {
  const StreakService();

  GameStats buildStats({
    required Iterable<CaseResult> results,
    required DateTime asOf,
    int savedStreakSavers = 0,
  }) {
    final sorted = results.toList()
      ..sort((a, b) => a.dateKey.compareTo(b.dateKey));
    final completed = sorted.map((result) => result.dateKey).toSet();
    final today = dateKey(asOf);
    final yesterday = dateKey(asOf.subtract(const Duration(days: 1)));
    final anchor = completed.contains(today) ? today : yesterday;
    final current = _consecutiveEndingAt(completed, anchor);
    final best = _bestStreak(completed);
    final average = sorted.isEmpty
        ? 0
        : (sorted.fold<int>(0, (sum, result) => sum + result.teaAccuracy) /
                sorted.length)
            .round();
    final earnedSavers = sorted.length ~/ 7;
    return GameStats(
      currentStreak: current,
      bestStreak: best,
      casesSolved: sorted.length,
      averageAccuracy: average,
      streakSavers: savedStreakSavers + earnedSavers,
      completedDateKeys: completed,
    );
  }

  bool wouldResetWithoutSaver({
    required Set<String> completedDateKeys,
    required DateTime asOf,
  }) {
    final yesterday = dateKey(asOf.subtract(const Duration(days: 1)));
    return completedDateKeys.isNotEmpty && !completedDateKeys.contains(yesterday);
  }

  int _consecutiveEndingAt(Set<String> completed, String anchorKey) {
    if (!completed.contains(anchorKey)) {
      return 0;
    }
    var count = 0;
    var cursor = DateTime.parse(anchorKey);
    while (completed.contains(dateKey(cursor))) {
      count += 1;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return count;
  }

  int _bestStreak(Set<String> completed) {
    if (completed.isEmpty) {
      return 0;
    }
    final ordered = completed.map(DateTime.parse).toList()..sort();
    var best = 1;
    var current = 1;
    for (var i = 1; i < ordered.length; i++) {
      final previous = ordered[i - 1];
      final item = ordered[i];
      if (item.difference(previous).inDays == 1) {
        current += 1;
      } else {
        current = 1;
      }
      if (current > best) {
        best = current;
      }
    }
    return best;
  }
}
