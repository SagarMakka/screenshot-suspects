import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../core/widgets/polish_widgets.dart';
import '../../domain/game_engine/achievements.dart';
import '../game_controller.dart';

class AchievementsScreen extends ConsumerWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(gameControllerProvider);
    final engine = const AchievementEngine();
    final achievements = engine.all();
    final unlockedIds = engine
        .unlocked(controller.stats, controller.results)
        .map((item) => item.id)
        .toSet();
    return PremiumBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
            children: [
              _Header(onBack: () => context.pop()),
              const SizedBox(height: 16),
              if (controller.results.isEmpty)
                EmptyState(
                  icon: Icons.emoji_events_rounded,
                  title: 'Badges are warming up',
                  body: 'Close one case to start collecting titles.',
                  action: AppButton(
                    label: 'Start Daily Spill',
                    icon: Icons.play_arrow_rounded,
                    onTap: () => context.go('/case'),
                  ),
                )
              else
                for (var i = 0; i < achievements.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _AchievementTile(
                      achievement: achievements[i],
                      unlocked: unlockedIds.contains(achievements[i].id),
                    )
                        .animate(delay: (i * 20).ms)
                        .fadeIn(duration: 220.ms)
                        .slideY(begin: 0.04),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          tooltip: 'Back',
          onPressed: onBack,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Badges', style: Theme.of(context).textTheme.headlineMedium),
              Text(
                'Local achievements. No account, no server.',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: AppColors.muted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AchievementTile extends StatelessWidget {
  const _AchievementTile({
    required this.achievement,
    required this.unlocked,
  });

  final AchievementDefinition achievement;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      color: unlocked
          ? AppColors.panelSoft
          : AppColors.panelSoft.withValues(alpha: 0.58),
      borderColor: unlocked ? AppColors.lime.withValues(alpha: 0.4) : AppColors.outline,
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: unlocked
                  ? AppColors.lime.withValues(alpha: 0.14)
                  : AppColors.outline.withValues(alpha: 0.38),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              unlocked ? achievement.icon : '🔒',
              style: const TextStyle(fontSize: 24),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  achievement.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: unlocked ? AppColors.text : AppColors.muted,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  achievement.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: AppColors.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            unlocked ? Icons.check_circle_rounded : Icons.lock_rounded,
            color: unlocked ? AppColors.lime : AppColors.muted,
          ),
        ],
      ),
    );
  }
}
