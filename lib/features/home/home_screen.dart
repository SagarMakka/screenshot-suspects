import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../core/widgets/polish_widgets.dart';
import '../../data/models/game_models.dart';
import '../game_controller.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(gameControllerProvider);
    if (controller.isLoading || controller.todayCase == null) {
      return const Scaffold(
        body: PremiumBackdrop(child: LoadingReveal()),
      );
    }
    final gameCase = controller.todayCase!;
    final completed = controller.todayResult != null;
    return PremiumBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxHeight < 690;
              return RefreshIndicator(
                color: AppColors.lime,
                backgroundColor: AppColors.panel,
                onRefresh: controller.load,
                child: ListView(
                  padding: EdgeInsets.fromLTRB(18, compact ? 12 : 18, 18, 24),
                  children: [
                    _HomeHeader(stats: controller.stats),
                    SizedBox(height: compact ? 14 : 20),
                    _DailyCard(gameCase: gameCase, completed: completed)
                        .animate()
                        .fadeIn(duration: 360.ms)
                        .slideY(begin: 0.08, end: 0),
                    const SizedBox(height: 14),
                    AppButton(
                      label: completed ? 'Review Today’s Receipts' : 'Start Daily Spill',
                      icon: completed ? Icons.replay_rounded : Icons.play_arrow_rounded,
                      expanded: true,
                      onTap: () => context.push('/case'),
                    ),
                    const SizedBox(height: 18),
                    _StatsRail(stats: controller.stats),
                    const SizedBox(height: 18),
                    _ShortcutGrid(),
                    const SizedBox(height: 18),
                    _WeekendCard(available: gameCase.difficulty == CaseDifficulty.savage),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.stats});

  final GameStats stats;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Screenshot Suspects',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontSize: 26,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                'Read the chat. Catch the liar.',
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: AppColors.muted),
              ),
            ],
          ),
        ),
        PressableScale(
          onTap: () {},
          child: _FlameBadge(streak: stats.currentStreak),
        ),
      ],
    );
  }
}

class _FlameBadge extends StatelessWidget {
  const _FlameBadge({required this.streak});

  final int streak;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 74, minHeight: 58),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.panelSoft,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.coral.withValues(alpha: 0.38)),
        boxShadow: [
          BoxShadow(
            color: AppColors.coral.withValues(alpha: 0.16),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('🔥', style: TextStyle(fontSize: 22))
              .animate()
              .scaleXY(begin: 0.92, end: 1.1, duration: 420.ms)
              .then()
              .scaleXY(begin: 1.1, end: 1, duration: 260.ms),
          const SizedBox(width: 7),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$streak',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      height: 1,
                      color: AppColors.text,
                    ),
              ),
              Text(
                'streak',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.muted,
                      height: 1,
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DailyCard extends StatelessWidget {
  const _DailyCard({required this.gameCase, required this.completed});

  final GameCase gameCase;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(0),
      borderColor: AppColors.purple.withValues(alpha: 0.42),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _DailyCardPainter())),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _Pill(
                        text: completed ? 'Solved' : 'Daily Spill',
                        color: completed ? AppColors.lime : AppColors.coral,
                      ),
                      const SizedBox(width: 8),
                      _Pill(
                        text: gameCase.difficulty.name.toUpperCase(),
                        color: AppColors.cyan,
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),
                  Text(
                    '#${gameCase.dailyNumber.toString().padLeft(3, '0')}',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: AppColors.lime,
                          fontWeight: FontWeight.w900,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    gameCase.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontSize: 30,
                          height: 1.02,
                        ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    gameCase.shortHook,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: AppColors.muted,
                          height: 1.3,
                        ),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _SignalChip(
                        icon: Icons.schedule_rounded,
                        label: '${(gameCase.estimatedPlayTimeSeconds / 60).ceil()} min',
                      ),
                      _SignalChip(
                        icon: Icons.groups_rounded,
                        label: '${gameCase.cast.length} suspects',
                      ),
                      const _SignalChip(
                        icon: Icons.offline_bolt_rounded,
                        label: 'offline',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.42)),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w900,
            ),
      ),
    );
  }
}

class _SignalChip extends StatelessWidget {
  const _SignalChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 38),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.outline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.cyan),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.text,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ],
      ),
    );
  }
}

class _StatsRail extends StatelessWidget {
  const _StatsRail({required this.stats});

  final GameStats stats;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            label: 'Tea Accuracy',
            value: stats.averageAccuracy == 0 ? '--' : '${stats.averageAccuracy}%',
            accent: AppColors.lime,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            label: 'Solved',
            value: '${stats.casesSolved}',
            accent: AppColors.cyan,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            label: 'Savers',
            value: '${stats.streakSavers}',
            accent: AppColors.coral,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: accent,
                  fontSize: 23,
                ),
          ),
          const SizedBox(height: 5),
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

class _ShortcutGrid extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ShortcutTile(
            icon: Icons.archive_rounded,
            label: 'Archive',
            color: AppColors.cyan,
            onTap: () => context.push('/archive'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ShortcutTile(
            icon: Icons.emoji_events_rounded,
            label: 'Badges',
            color: AppColors.warning,
            onTap: () => context.push('/achievements'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ShortcutTile(
            icon: Icons.person_rounded,
            label: 'Stats',
            color: AppColors.purple,
            onTap: () => context.push('/profile'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ShortcutTile(
            icon: Icons.tune_rounded,
            label: 'Settings',
            color: AppColors.lime,
            onTap: () => context.push('/settings'),
          ),
        ),
      ],
    );
  }
}

class _ShortcutTile extends StatelessWidget {
  const _ShortcutTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 8),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeekendCard extends StatelessWidget {
  const _WeekendCard({required this.available});

  final bool available;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: AppColors.purple.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(
              available ? Icons.local_fire_department_rounded : Icons.lock_rounded,
              color: available ? AppColors.coral : AppColors.muted,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Weekend Mega Drama',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  available ? 'Unlocked for savage cases.' : 'Unlocks with savage spills.',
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
        ],
      ),
    );
  }
}

class _DailyCardPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final gradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        AppColors.purple.withValues(alpha: 0.36),
        AppColors.panel,
        AppColors.cyan.withValues(alpha: 0.12),
      ],
    );
    canvas.drawRect(rect, Paint()..shader = gradient.createShader(rect));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withValues(alpha: 0.06);
    for (var i = 0; i < 8; i++) {
      canvas.drawLine(
        Offset(size.width * (i / 7), 0),
        Offset(size.width * ((i - 2) / 7), size.height),
        paint,
      );
    }
    final accent = Paint()
      ..color = AppColors.lime.withValues(alpha: 0.28)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..moveTo(size.width * 0.68, size.height * 0.2)
      ..quadraticBezierTo(
        size.width * 0.95,
        size.height * 0.32,
        size.width * 0.78,
        size.height * 0.68,
      );
    canvas.drawPath(path, accent);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
