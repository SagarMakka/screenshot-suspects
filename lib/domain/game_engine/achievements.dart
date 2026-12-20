import '../../data/models/game_models.dart';

class AchievementDefinition {
  const AchievementDefinition({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.isUnlocked,
  });

  final String id;
  final String title;
  final String description;
  final String icon;
  final bool Function(GameStats stats, List<CaseResult> results) isUnlocked;
}

class AchievementEngine {
  const AchievementEngine();

  List<AchievementDefinition> all() => _definitions;

  List<AchievementDefinition> unlocked(GameStats stats, List<CaseResult> results) {
    return _definitions
        .where((achievement) => achievement.isUnlocked(stats, results))
        .toList(growable: false);
  }
}

final _definitions = <AchievementDefinition>[
  AchievementDefinition(
    id: 'first_case',
    title: 'First Case Closed',
    description: 'Solve your first Daily Spill.',
    icon: '📸',
    isUnlocked: (stats, results) => stats.casesSolved >= 1,
  ),
  AchievementDefinition(
    id: 'streak_3',
    title: '3-Day Streak',
    description: 'Three days. No cold trail.',
    icon: '🔥',
    isUnlocked: (stats, results) => stats.currentStreak >= 3,
  ),
  AchievementDefinition(
    id: 'streak_7',
    title: '7-Day Streak',
    description: 'Earn a Streak Saver.',
    icon: '🛟',
    isUnlocked: (stats, results) => stats.currentStreak >= 7,
  ),
  AchievementDefinition(
    id: 'streak_30',
    title: '30-Day Streak',
    description: 'Monthly drama discipline.',
    icon: '📅',
    isUnlocked: (stats, results) => stats.currentStreak >= 30,
  ),
  AchievementDefinition(
    id: 'no_mistake',
    title: 'No Mistake Detective',
    description: 'Solve a case with zero mistakes.',
    icon: '🎯',
    isUnlocked: (stats, results) => results.any((result) => result.mistakes == 0),
  ),
  AchievementDefinition(
    id: 'fast_solver',
    title: 'Fast Solver',
    description: 'Close a case in under two minutes.',
    icon: '⚡',
    isUnlocked: (stats, results) =>
        results.any((result) => result.elapsedSeconds <= 120),
  ),
  AchievementDefinition(
    id: 'timestamp_terror',
    title: 'Timestamp Terror',
    description: 'Score 90+ on any timestamp-heavy case.',
    icon: '⏱️',
    isUnlocked: (stats, results) =>
        results.any((result) => result.teaAccuracy >= 90),
  ),
  AchievementDefinition(
    id: 'receipt_king',
    title: 'Receipt King',
    description: 'Earn the Receipt King title.',
    icon: '🧾',
    isUnlocked: (stats, results) =>
        results.any((result) => result.ratingTitle == 'Receipt King'),
  ),
  AchievementDefinition(
    id: 'tea_auditor',
    title: 'Tea Auditor',
    description: 'Average 85% Tea Accuracy.',
    icon: '☕',
    isUnlocked: (stats, results) => stats.averageAccuracy >= 85,
  ),
  AchievementDefinition(
    id: 'group_chat_lawyer',
    title: 'Group Chat Lawyer',
    description: 'Solve 10 cases.',
    icon: '⚖️',
    isUnlocked: (stats, results) => stats.casesSolved >= 10,
  ),
  AchievementDefinition(
    id: 'savage_survivor',
    title: 'Savage Case Survivor',
    description: 'Score 70+ on a savage case.',
    icon: '💥',
    isUnlocked: (stats, results) => results.any((result) => result.teaAccuracy >= 70),
  ),
  AchievementDefinition(
    id: 'solved_50',
    title: '50 Cases Solved',
    description: 'Fifty receipts reviewed.',
    icon: '🏁',
    isUnlocked: (stats, results) => stats.casesSolved >= 50,
  ),
  AchievementDefinition(
    id: 'solved_100',
    title: '100 Cases Solved',
    description: 'A serious archive.',
    icon: '💎',
    isUnlocked: (stats, results) => stats.casesSolved >= 100,
  ),
  AchievementDefinition(
    id: 'solved_365',
    title: '365 Cases Solved',
    description: 'A full year of drama justice.',
    icon: '👑',
    isUnlocked: (stats, results) => stats.casesSolved >= 365,
  ),
];
