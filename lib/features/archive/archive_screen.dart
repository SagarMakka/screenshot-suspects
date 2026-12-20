import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';
import '../../core/widgets/polish_widgets.dart';
import '../../data/local/case_repository.dart';
import '../game_controller.dart';

class ArchiveScreen extends ConsumerWidget {
  const ArchiveScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(gameControllerProvider);
    final days = controller.archiveDays;
    return PremiumBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
            children: [
              _ScreenHeader(
                title: 'Archive',
                subtitle: 'Completed, missed, today, and locked future spills.',
                onBack: () => context.pop(),
              ),
              const SizedBox(height: 16),
              if (days.isEmpty)
                EmptyState(
                  icon: Icons.archive_rounded,
                  title: 'No receipts archived',
                  body: 'Open today’s case once and the archive starts filling up.',
                  action: AppButton(
                    label: 'Daily Spill',
                    icon: Icons.play_arrow_rounded,
                    onTap: () => context.go('/case'),
                  ),
                )
              else
                for (var i = 0; i < days.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _ArchiveTile(day: days[i])
                        .animate(delay: (i * 18).ms)
                        .fadeIn(duration: 220.ms)
                        .slideY(begin: 0.04, end: 0),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArchiveTile extends StatelessWidget {
  const _ArchiveTile({required this.day});

  final ArchiveDay day;

  @override
  Widget build(BuildContext context) {
    final color = switch (day.status) {
      ArchiveStatus.completed => AppColors.lime,
      ArchiveStatus.today => AppColors.cyan,
      ArchiveStatus.missed => AppColors.coral,
      ArchiveStatus.lockedFuture => AppColors.muted,
    };
    final label = switch (day.status) {
      ArchiveStatus.completed => 'Closed',
      ArchiveStatus.today => 'Today',
      ArchiveStatus.missed => 'Missed',
      ArchiveStatus.lockedFuture => 'Locked',
    };
    return GlassCard(
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: color.withValues(alpha: 0.36)),
            ),
            child: Icon(_iconFor(day.status), color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '#${day.dailyNumber.toString().padLeft(3, '0')} · ${DateFormat('MMM d').format(day.date)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 3),
                Text(
                  day.gameCase?.title ?? _subtitleFor(day.status),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: AppColors.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              day.result == null ? label : '${day.result!.teaAccuracy}%',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w900,
                  ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _iconFor(ArchiveStatus status) => switch (status) {
        ArchiveStatus.completed => Icons.check_circle_rounded,
        ArchiveStatus.today => Icons.play_circle_fill_rounded,
        ArchiveStatus.missed => Icons.cancel_rounded,
        ArchiveStatus.lockedFuture => Icons.lock_rounded,
      };

  String _subtitleFor(ArchiveStatus status) => switch (status) {
        ArchiveStatus.completed => 'Case closed.',
        ArchiveStatus.today => 'Available now.',
        ArchiveStatus.missed => 'The trail went cold.',
        ArchiveStatus.lockedFuture => 'Future drama is sealed.',
      };
}

class _ScreenHeader extends StatelessWidget {
  const _ScreenHeader({
    required this.title,
    required this.subtitle,
    required this.onBack,
  });

  final String title;
  final String subtitle;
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
              Text(title, style: Theme.of(context).textTheme.headlineMedium),
              Text(
                subtitle,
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
    );
  }
}
