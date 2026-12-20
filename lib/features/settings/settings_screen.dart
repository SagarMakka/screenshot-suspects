import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../core/storage/settings_store.dart';
import '../../core/widgets/polish_widgets.dart';
import '../game_controller.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(gameControllerProvider);
    final settings = controller.settings;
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
                      'Settings',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              GlassCard(
                child: Column(
                  children: [
                    _ToggleRow(
                      icon: Icons.volume_up_rounded,
                      title: 'Sound',
                      subtitle: 'Prepared for local audio cues.',
                      value: settings.soundOn,
                      onChanged: (value) => _update(
                        controller,
                        settings.copyWith(soundOn: value),
                      ),
                    ),
                    _Divider(),
                    _ToggleRow(
                      icon: Icons.vibration_rounded,
                      title: 'Haptics',
                      subtitle: 'Presses, locks, mistakes, and case close.',
                      value: settings.hapticsOn,
                      onChanged: (value) => _update(
                        controller,
                        settings.copyWith(hapticsOn: value),
                      ),
                    ),
                    _Divider(),
                    _ToggleRow(
                      icon: Icons.motion_photos_off_rounded,
                      title: 'Reduced Motion',
                      subtitle: 'Keeps transitions calmer.',
                      value: settings.reducedMotion,
                      onChanged: (value) => _update(
                        controller,
                        settings.copyWith(reducedMotion: value),
                      ),
                    ),
                    _Divider(),
                    _ToggleRow(
                      icon: Icons.contrast_rounded,
                      title: 'High Contrast',
                      subtitle: 'Sharper surfaces and stronger text.',
                      value: settings.highContrast,
                      onChanged: (value) => _update(
                        controller,
                        settings.copyWith(highContrast: value),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Theme', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _ThemeChip(
                          label: 'Neon',
                          selected: settings.themeId == 'neon',
                          onTap: () => _update(
                            controller,
                            settings.copyWith(themeId: 'neon'),
                          ),
                        ),
                        _ThemeChip(
                          label: 'Cyber Lime',
                          selected: settings.themeId == 'lime',
                          onTap: () => _update(
                            controller,
                            settings.copyWith(themeId: 'lime'),
                          ),
                        ),
                        _ThemeChip(
                          label: 'Coral Night',
                          selected: settings.themeId == 'coral',
                          onTap: () => _update(
                            controller,
                            settings.copyWith(themeId: 'coral'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              GlassCard(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.privacy_tip_rounded, color: AppColors.cyan),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'This game works offline and does not collect personal data.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              AppButton(
                label: 'Reset Progress',
                icon: Icons.restart_alt_rounded,
                variant: AppButtonVariant.danger,
                expanded: true,
                onTap: () => _confirmReset(context, controller),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _update(GameController controller, GameSettings settings) {
    return controller.updateSettings(settings);
  }

  Future<void> _confirmReset(
    BuildContext context,
    GameController controller,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.panel,
          title: const Text('Reset progress?'),
          content: const Text('This clears solved cases, streaks, and archive data on this device.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Reset'),
            ),
          ],
        );
      },
    );
    if (confirmed == true) {
      await controller.resetProgress();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Progress reset. Fresh receipts ready.'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.panelSoft,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        );
      }
    }
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: AppColors.cyan),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 2),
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
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _ThemeChip extends StatelessWidget {
  const _ThemeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.lime.withValues(alpha: 0.16)
              : AppColors.panelSoft,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: selected ? AppColors.lime : AppColors.outline),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: selected ? AppColors.lime : AppColors.text,
                fontWeight: FontWeight.w900,
              ),
        ),
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Divider(color: AppColors.outline.withValues(alpha: 0.75), height: 18);
  }
}
