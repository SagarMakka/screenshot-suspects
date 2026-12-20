import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/theme.dart';
import '../../core/haptics/game_haptics.dart';
import '../../core/widgets/polish_widgets.dart';
import '../../data/models/game_models.dart';
import '../game_controller.dart';

class ResultScreen extends ConsumerStatefulWidget {
  const ResultScreen({super.key, this.result});

  final CaseResult? result;

  @override
  ConsumerState<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends ConsumerState<ResultScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _partyController;
  final ScreenshotController _screenshotController = ScreenshotController();

  @override
  void initState() {
    super.initState();
    _partyController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..forward();
  }

  @override
  void dispose() {
    _partyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.watch(gameControllerProvider);
    final result = widget.result ?? controller.latestResult ?? controller.todayResult;
    final gameCase = controller.todayCase;
    if (result == null || gameCase == null) {
      return PremiumBackdrop(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: EmptyState(
                icon: Icons.emoji_events_rounded,
                title: 'No case closed yet',
                body: 'Start today’s Daily Spill and this screen gets dramatic.',
                action: AppButton(
                  label: 'Start Case',
                  icon: Icons.play_arrow_rounded,
                  onTap: () => context.go('/case'),
                ),
              ),
            ),
          ),
        ),
      );
    }
    return PremiumBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Stack(
            children: [
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _partyController,
                  builder: (context, _) {
                    return CustomPaint(
                      painter: _CelebrationPainter(_partyController.value),
                    );
                  },
                ),
              ),
              ListView(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Home',
                        onPressed: () => context.go('/'),
                        icon: const Icon(Icons.close_rounded),
                      ),
                      const Spacer(),
                      _ResultPill(text: 'Case Closed', color: AppColors.lime),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _ScoreHero(result: result)
                      .animate()
                      .fadeIn(duration: 260.ms)
                      .scale(begin: const Offset(0.96, 0.96)),
                  const SizedBox(height: 16),
                  _ResultDetails(result: result, gameCase: gameCase),
                  const SizedBox(height: 16),
                  Screenshot(
                    controller: _screenshotController,
                    child: ShareCard(result: result, gameCase: gameCase),
                  ),
                  const SizedBox(height: 16),
                  AppButton(
                    label: 'Share Receipts',
                    icon: Icons.ios_share_rounded,
                    expanded: true,
                    onTap: () => _share(result, gameCase),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: AppButton(
                          label: 'Archive',
                          icon: Icons.archive_rounded,
                          variant: AppButtonVariant.secondary,
                          onTap: () => context.push('/archive'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: AppButton(
                          label: 'Home',
                          icon: Icons.home_rounded,
                          variant: AppButtonVariant.ghost,
                          onTap: () => context.go('/'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _share(CaseResult result, GameCase gameCase) async {
    GameHaptics.medium();
    Uint8List? bytes;
    try {
      bytes = await _screenshotController.capture(pixelRatio: 3);
    } catch (_) {
      bytes = null;
    }
    final params = ShareParams(
      subject: 'Screenshot Suspects #${result.dailyNumber.toString().padLeft(3, '0')}',
      text: _shareText(result, gameCase),
      files: bytes == null
          ? null
          : [
              XFile.fromData(
                bytes,
                mimeType: 'image/png',
                name:
                    'screenshot_suspects_${result.dailyNumber.toString().padLeft(3, '0')}.png',
              ),
            ],
    );
    await SharePlus.instance.share(params);
  }
}

class _ScoreHero extends StatelessWidget {
  const _ScoreHero({required this.result});

  final CaseResult result;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      borderColor: AppColors.lime.withValues(alpha: 0.5),
      child: Column(
        children: [
          Text(
            'Tea Accuracy',
            style: Theme.of(context)
                .textTheme
                .labelLarge
                ?.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: 8),
          TweenAnimationBuilder<int>(
            tween: IntTween(begin: 0, end: result.teaAccuracy),
            duration: const Duration(milliseconds: 950),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) {
              return Text(
                '$value%',
                style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      fontSize: 68,
                      color: AppColors.lime,
                      height: 0.95,
                    ),
              );
            },
          ),
          const SizedBox(height: 8),
          Text(
            result.ratingTitle,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            children: [
              for (final block in result.resultGrid)
                Text(block, style: const TextStyle(fontSize: 24)),
            ],
          ),
        ],
      ),
    );
  }
}

class _ResultDetails extends StatelessWidget {
  const _ResultDetails({required this.result, required this.gameCase});

  final CaseResult result;
  final GameCase gameCase;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(gameCase.resultFlavorText, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          Text(
            gameCase.explanation,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _MiniMetric(
                  icon: Icons.timer_rounded,
                  label: 'Time',
                  value: _formatTime(result.elapsedSeconds),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MiniMetric(
                  icon: Icons.close_rounded,
                  label: 'Mistakes',
                  value: '${result.mistakes}',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MiniMetric(
                  icon: Icons.lightbulb_rounded,
                  label: 'Hints',
                  value: '${result.hintsUsed}',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  const _MiniMetric({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.panelSoft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        children: [
          Icon(icon, size: 18, color: AppColors.cyan),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium,
          ),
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

class ShareCard extends StatelessWidget {
  const ShareCard({super.key, required this.result, required this.gameCase});

  final CaseResult result;
  final GameCase gameCase;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.panel,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(Icons.camera_alt_rounded, color: AppColors.lime),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Screenshot Suspects #${result.dailyNumber.toString().padLeft(3, '0')}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            gameCase.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          Text(
            'Caught the liar in ${_formatTime(result.elapsedSeconds)}',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: 8),
          Text(
            'Tea Accuracy: ${result.teaAccuracy}%',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(color: AppColors.lime),
          ),
          const SizedBox(height: 10),
          Text(result.resultGrid.join(), style: const TextStyle(fontSize: 22)),
          const SizedBox(height: 10),
          Text(
            '“${gameCase.resultFlavorText}”',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _ResultPill extends StatelessWidget {
  const _ResultPill({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.38)),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: color,
              fontWeight: FontWeight.w900,
            ),
      ),
    );
  }
}

class _CelebrationPainter extends CustomPainter {
  _CelebrationPainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    const colors = [
      AppColors.lime,
      AppColors.coral,
      AppColors.cyan,
      AppColors.purple,
      AppColors.warning,
    ];
    for (var i = 0; i < 80; i++) {
      final seed = i * 37.19;
      final x = (math.sin(seed) * 0.5 + 0.5) * size.width;
      final fall = Curves.easeOut.transform(progress);
      final y = (math.cos(seed * 1.7) * 0.14 + fall) * size.height * 0.9;
      final opacity = (1 - progress).clamp(0.0, 1.0);
      paint.color = colors[i % colors.length].withValues(alpha: opacity * 0.55);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(seed + progress * math.pi);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-3, -6, 6, 12),
          const Radius.circular(2),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _CelebrationPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

String _shareText(CaseResult result, GameCase gameCase) {
  return [
    'Screenshot Suspects #${result.dailyNumber.toString().padLeft(3, '0')}',
    'Caught the liar in ${_formatTime(result.elapsedSeconds)}',
    'Tea Accuracy: ${result.teaAccuracy}%',
    result.resultGrid.join(),
    '“${gameCase.resultFlavorText}”',
  ].join('\n');
}

String _formatTime(int seconds) {
  final minutes = seconds ~/ 60;
  final remaining = seconds % 60;
  return '$minutes:${remaining.toString().padLeft(2, '0')}';
}
