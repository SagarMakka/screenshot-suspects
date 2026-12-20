import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../app/theme.dart';
import '../haptics/game_haptics.dart';

class PressableScale extends StatefulWidget {
  const PressableScale({
    super.key,
    required this.child,
    required this.onTap,
    this.enabled = true,
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool enabled;
  final String? semanticLabel;

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (!widget.enabled || widget.onTap == null) {
      return;
    }
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.semanticLabel,
      enabled: widget.enabled,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) {
          GameHaptics.select();
          _setPressed(true);
        },
        onTapCancel: () => _setPressed(false),
        onTapUp: (_) => _setPressed(false),
        onTap: widget.enabled ? widget.onTap : null,
        child: AnimatedScale(
          scale: _pressed ? 0.965 : 1,
          duration: const Duration(milliseconds: 115),
          curve: Curves.easeOutCubic,
          child: AnimatedOpacity(
            opacity: widget.enabled ? 1 : 0.48,
            duration: const Duration(milliseconds: 160),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.variant = AppButtonVariant.primary,
    this.expanded = false,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final AppButtonVariant variant;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final color = switch (variant) {
      AppButtonVariant.primary => AppColors.lime,
      AppButtonVariant.secondary => AppColors.panelSoft,
      AppButtonVariant.danger => AppColors.coral,
      AppButtonVariant.ghost => Colors.transparent,
    };
    final foreground = switch (variant) {
      AppButtonVariant.primary => AppColors.ink,
      AppButtonVariant.secondary => AppColors.text,
      AppButtonVariant.danger => AppColors.text,
      AppButtonVariant.ghost => AppColors.text,
    };
    final border = switch (variant) {
      AppButtonVariant.ghost => AppColors.outline,
      AppButtonVariant.secondary => AppColors.outline,
      _ => Colors.transparent,
    };
    final content = Container(
      constraints: const BoxConstraints(minHeight: 52, minWidth: 52),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: border),
        boxShadow: variant == AppButtonVariant.primary
            ? [
                BoxShadow(
                  color: AppColors.lime.withValues(alpha: 0.22),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
              ]
            : null,
      ),
      child: Row(
        mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 20, color: foreground),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: foreground,
                fontWeight: FontWeight.w900,
                fontSize: 15,
                letterSpacing: 0,
              ),
            ),
          ),
        ],
      ),
    );

    return PressableScale(
      onTap: onTap == null
          ? null
          : () {
              GameHaptics.light();
              onTap!();
            },
      enabled: onTap != null,
      child: expanded ? SizedBox(width: double.infinity, child: content) : content,
    );
  }
}

enum AppButtonVariant { primary, secondary, danger, ghost }

class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.color,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? AppColors.glass,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderColor ?? AppColors.outline),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 26,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: child,
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.action,
  });

  final IconData icon;
  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.cyan.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.cyan.withValues(alpha: 0.35)),
            ),
            child: Icon(icon, color: AppColors.cyan, size: 30),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            body,
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: AppColors.muted),
          ),
          if (action != null) ...[
            const SizedBox(height: 16),
            action!,
          ],
        ],
      ),
    ).animate().fadeIn(duration: 280.ms).slideY(begin: 0.06, end: 0);
  }
}

class PremiumBackdrop extends StatelessWidget {
  const PremiumBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(child: CustomPaint(painter: _BackdropPainter())),
        child,
      ],
    );
  }
}

class _BackdropPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final gradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        AppColors.ink,
        const Color(0xFF0C111B),
        const Color(0xFF0B0D12),
      ],
    );
    canvas.drawRect(rect, Paint()..shader = gradient.createShader(rect));

    final linePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = AppColors.outline.withValues(alpha: 0.55);
    for (var i = -2; i < 8; i++) {
      final y = size.height * (i / 7);
      canvas.drawLine(
        Offset(-30, y + 50),
        Offset(size.width + 30, y - 120),
        linePaint,
      );
    }

    final accentPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..color = AppColors.purple.withValues(alpha: 0.25);
    final path = Path()
      ..moveTo(size.width * 0.08, size.height * 0.18)
      ..quadraticBezierTo(
        size.width * 0.52,
        size.height * 0.05,
        size.width * 0.92,
        size.height * 0.2,
      );
    canvas.drawPath(path, accentPaint);

    final limePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = AppColors.lime.withValues(alpha: 0.18);
    canvas.drawArc(
      Rect.fromCircle(
        center: Offset(size.width * 0.15, size.height * 0.76),
        radius: math.min(size.width, size.height) * 0.22,
      ),
      -0.8,
      1.4,
      false,
      limePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class LoadingReveal extends StatelessWidget {
  const LoadingReveal({super.key, this.label = 'Receipts are loading...'});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(
            dimension: 58,
            child: CircularProgressIndicator(
              strokeWidth: 4,
              color: AppColors.lime,
              backgroundColor: AppColors.outline,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            label,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(color: AppColors.text),
          ),
        ],
      ).animate().fadeIn(duration: 260.ms).scale(begin: const Offset(0.96, 0.96)),
    );
  }
}
