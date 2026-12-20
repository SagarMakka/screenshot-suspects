import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../core/widgets/polish_widgets.dart';
import '../../domain/game_engine/case_generator.dart';
import '../game_controller.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(gameControllerProvider);
    return PremiumBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Back',
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Profile',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              GlassCard(
                child: Column(
                  children: [
                    Container(
                      width: 78,
                      height: 78,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.purple.withValues(alpha: 0.17),
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(color: AppColors.purple.withValues(alpha: 0.42)),
                      ),
                      child: const Text('⚖️', style: TextStyle(fontSize: 34)),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      controller.results.any((r) => r.teaAccuracy == 100)
                          ? 'God-Level Screenshot Lawyer'
                          : controller.stats.casesSolved >= 10
                              ? 'Group Chat Lawyer'
                              : 'Rookie Receipt Reader',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'All progress lives locally on this device.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _ProfileMetric(
                      label: 'Current streak',
                      value: '${controller.stats.currentStreak}',
                      color: AppColors.coral,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ProfileMetric(
                      label: 'Best streak',
                      value: '${controller.stats.bestStreak}',
                      color: AppColors.lime,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _ProfileMetric(
                      label: 'Cases solved',
                      value: '${controller.stats.casesSolved}',
                      color: AppColors.cyan,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ProfileMetric(
                      label: 'Avg accuracy',
                      value: controller.stats.averageAccuracy == 0
                          ? '--'
                          : '${controller.stats.averageAccuracy}%',
                      color: AppColors.purple,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Streak Heatmap', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 12),
                    _Heatmap(
                      completedDates: controller.stats.completedDateKeys,
                      today: controller.today,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileMetric extends StatelessWidget {
  const _ProfileMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context)
                .textTheme
                .headlineMedium
                ?.copyWith(color: color, fontSize: 30),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _Heatmap extends StatelessWidget {
  const _Heatmap({required this.completedDates, required this.today});

  final Set<String> completedDates;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final start = today.subtract(const Duration(days: 34));
    return LayoutBuilder(
      builder: (context, constraints) {
        final gap = constraints.maxWidth < 340 ? 5.0 : 7.0;
        final size = (constraints.maxWidth - gap * 6) / 7;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (var i = 0; i < 35; i++)
              _HeatCell(
                size: size.clamp(28, 42),
                completed: completedDates.contains(
                  dateKey(DateTime(start.year, start.month, start.day + i)),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _HeatCell extends StatelessWidget {
  const _HeatCell({required this.size, required this.completed});

  final double size;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: completed
            ? AppColors.lime.withValues(alpha: 0.72)
            : AppColors.outline.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: completed ? AppColors.lime : AppColors.outline,
        ),
      ),
    );
  }
}
