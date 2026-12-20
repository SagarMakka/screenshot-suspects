import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';
import '../../core/haptics/game_haptics.dart';
import '../../core/widgets/polish_widgets.dart';
import '../../data/models/game_models.dart';
import '../game_controller.dart';

class CasePlayerScreen extends ConsumerStatefulWidget {
  const CasePlayerScreen({super.key});

  @override
  ConsumerState<CasePlayerScreen> createState() => _CasePlayerScreenState();
}

class _CasePlayerScreenState extends ConsumerState<CasePlayerScreen> {
  late final DateTime _startedAt;
  Timer? _timer;
  int _elapsedSeconds = 0;
  int _stepIndex = 0;
  int _wrongTaps = 0;
  int _wrongPlacements = 0;
  int _wrongAccusations = 0;
  int _hintsUsed = 0;
  String? _selectedCharacterId;
  final Set<String> _selectedMessages = {};
  final Set<String> _selectedEvidence = {};
  final Map<String, String> _placements = {};

  @override
  void initState() {
    super.initState();
    _startedAt = DateTime.now();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _elapsedSeconds = DateTime.now().difference(_startedAt).inSeconds;
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  int get _mistakes => _wrongTaps + _wrongPlacements + _wrongAccusations;

  @override
  Widget build(BuildContext context) {
    final controller = ref.watch(gameControllerProvider);
    final gameCase = controller.todayCase;
    if (controller.isLoading || gameCase == null) {
      return const Scaffold(body: PremiumBackdrop(child: LoadingReveal()));
    }
    final step = gameCase.puzzleSteps[_stepIndex];
    return PremiumBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxHeight < 700;
              return Column(
                children: [
                  _CaseTopBar(
                    title: gameCase.title,
                    elapsedSeconds: _elapsedSeconds,
                    mistakes: _mistakes,
                    compact: compact,
                    onBack: () => context.pop(),
                    onHint: () => _showHint(gameCase),
                  ),
                  Expanded(
                    child: PageView(
                      children: [
                        _ChatPage(
                          gameCase: gameCase,
                          selectedMessages: _selectedMessages,
                          tapEnabled: step.type == PuzzleStepType.tapContradiction,
                          onMessageTap: (message) => _toggleMessage(message, step),
                          onInspect: _inspectMessage,
                        ),
                        _EvidenceBoard(
                          gameCase: gameCase,
                          selectedEvidence: _selectedEvidence,
                          evidenceEnabled:
                              step.type == PuzzleStepType.evidenceSelection,
                          onEvidenceTap: (id) => _toggleEvidence(id, step),
                        ),
                      ],
                    ),
                  ),
                  _PuzzlePanel(
                    gameCase: gameCase,
                    step: step,
                    stepIndex: _stepIndex,
                    selectedCharacterId: _selectedCharacterId,
                    placements: _placements,
                    onSelectCharacter: (id) {
                      GameHaptics.select();
                      setState(() => _selectedCharacterId = id);
                    },
                    onPlace: (slotId, optionId) {
                      GameHaptics.light();
                      setState(() => _placements[slotId] = optionId);
                    },
                    onSubmit: _canSubmit(step) ? () => _submit(gameCase, step) : null,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _toggleMessage(ChatMessage message, PuzzleStep step) {
    if (step.type != PuzzleStepType.tapContradiction ||
        message.type == MessageType.system) {
      return;
    }
    GameHaptics.select();
    setState(() {
      if (_selectedMessages.contains(message.messageId)) {
        _selectedMessages.remove(message.messageId);
      } else {
        _selectedMessages.add(message.messageId);
      }
    });
  }

  void _toggleEvidence(String id, PuzzleStep step) {
    if (step.type != PuzzleStepType.evidenceSelection) {
      return;
    }
    GameHaptics.select();
    setState(() {
      if (_selectedEvidence.contains(id)) {
        _selectedEvidence.remove(id);
      } else {
        _selectedEvidence.add(id);
      }
    });
  }

  bool _canSubmit(PuzzleStep step) {
    return switch (step.type) {
      PuzzleStepType.tapContradiction =>
        _selectedMessages.length == step.correctMessageIds.length,
      PuzzleStepType.arrangeMissingMessages =>
        _placements.length == step.options.length,
      PuzzleStepType.motiveMatch => _selectedCharacterId != null,
      PuzzleStepType.culpritAccusation => _selectedCharacterId != null,
      PuzzleStepType.evidenceSelection =>
        _selectedEvidence.length == step.correctEvidenceIds.length,
    };
  }

  Future<void> _submit(GameCase gameCase, PuzzleStep step) async {
    final correct = switch (step.type) {
      PuzzleStepType.tapContradiction =>
        _sameSet(_selectedMessages, step.correctMessageIds.toSet()),
      PuzzleStepType.arrangeMissingMessages => step.options.every(
          (option) => _placements[option.correctSlotId] == option.id,
        ),
      PuzzleStepType.motiveMatch => _selectedCharacterId == step.correctCharacterId,
      PuzzleStepType.culpritAccusation =>
        _selectedCharacterId == step.correctCharacterId,
      PuzzleStepType.evidenceSelection =>
        _sameSet(_selectedEvidence, step.correctEvidenceIds.toSet()),
    };

    if (!correct) {
      GameHaptics.medium();
      setState(() {
        if (step.type == PuzzleStepType.arrangeMissingMessages) {
          _wrongPlacements += 1;
        } else if (step.type == PuzzleStepType.culpritAccusation ||
            step.type == PuzzleStepType.motiveMatch) {
          _wrongAccusations += 1;
        } else {
          _wrongTaps += 1;
        }
      });
      _showSnack('Not quite. Receipts still smell weird.');
      return;
    }

    GameHaptics.medium();
    if (_stepIndex < gameCase.puzzleSteps.length - 1) {
      setState(() {
        _stepIndex += 1;
        _selectedCharacterId = null;
        if (gameCase.puzzleSteps[_stepIndex].type !=
            PuzzleStepType.tapContradiction) {
          _selectedMessages.clear();
        }
      });
      _showSnack('Receipt accepted.');
      return;
    }

    _timer?.cancel();
    final result = await ref.read(gameControllerProvider).completeCase(
          gameCase: gameCase,
          elapsedSeconds: _elapsedSeconds,
          wrongTaps: _wrongTaps,
          wrongPlacements: _wrongPlacements,
          wrongAccusations: _wrongAccusations,
          hintsUsed: _hintsUsed,
        );
    if (!mounted) {
      return;
    }
    GameHaptics.heavy();
    context.go('/result', extra: result);
  }

  bool _sameSet(Set<String> a, Set<String> b) {
    return a.length == b.length && a.containsAll(b);
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.panelSoft,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  void _showHint(GameCase gameCase) {
    final nextHintIndex = _hintsUsed.clamp(0, gameCase.hints.length - 1);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Hint ${nextHintIndex + 1}', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 10),
              Text(
                gameCase.hints[nextHintIndex],
                style: Theme.of(context)
                    .textTheme
                    .bodyLarge
                    ?.copyWith(color: AppColors.muted),
              ),
              const SizedBox(height: 18),
              AppButton(
                label: 'Use Hint (-5)',
                icon: Icons.lightbulb_rounded,
                expanded: true,
                onTap: () {
                  setState(() {
                    if (_hintsUsed < gameCase.hints.length) {
                      _hintsUsed += 1;
                    }
                  });
                  Navigator.of(context).pop();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _inspectMessage(ChatMessage message, CharacterProfile? character) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Message Metadata', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              _MetaRow(label: 'Sender', value: character?.name ?? 'System'),
              _MetaRow(label: 'Time', value: DateFormat('h:mm a').format(message.timestamp)),
              _MetaRow(label: 'Type', value: message.type.name),
              if (message.repliedToMessageId != null)
                _MetaRow(label: 'Reply', value: message.repliedToMessageId!),
              if (message.attachmentData.isNotEmpty)
                _MetaRow(
                  label: 'Attachment',
                  value: message.attachmentData['label'] as String? ?? 'Saved card',
                ),
            ],
          ),
        );
      },
    );
  }
}

class _CaseTopBar extends StatelessWidget {
  const _CaseTopBar({
    required this.title,
    required this.elapsedSeconds,
    required this.mistakes,
    required this.compact,
    required this.onBack,
    required this.onHint,
  });

  final String title;
  final int elapsedSeconds;
  final int mistakes;
  final bool compact;
  final VoidCallback onBack;
  final VoidCallback onHint;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(12, compact ? 8 : 12, 12, compact ? 8 : 12),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back',
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          _TopMetric(icon: Icons.timer_rounded, label: _formatTime(elapsedSeconds)),
          const SizedBox(width: 8),
          _TopMetric(icon: Icons.close_rounded, label: '$mistakes'),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Hint',
            onPressed: onHint,
            icon: const Icon(Icons.lightbulb_rounded, color: AppColors.warning),
          ),
        ],
      ),
    );
  }
}

class _TopMetric extends StatelessWidget {
  const _TopMetric({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 38),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.panelSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.outline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppColors.cyan),
          const SizedBox(width: 5),
          Text(label, style: Theme.of(context).textTheme.labelLarge),
        ],
      ),
    );
  }
}

class _ChatPage extends StatelessWidget {
  const _ChatPage({
    required this.gameCase,
    required this.selectedMessages,
    required this.tapEnabled,
    required this.onMessageTap,
    required this.onInspect,
  });

  final GameCase gameCase;
  final Set<String> selectedMessages;
  final bool tapEnabled;
  final ValueChanged<ChatMessage> onMessageTap;
  final void Function(ChatMessage message, CharacterProfile? character) onInspect;

  @override
  Widget build(BuildContext context) {
    final messages = [...gameCase.messages]
      ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
      itemCount: messages.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _CaseIntro(gameCase: gameCase),
          );
        }
        final message = messages[index - 1];
        final character = gameCase.cast
            .where((item) => item.id == message.senderId)
            .cast<CharacterProfile?>()
            .firstOrNull;
        return _ChatBubble(
          message: message,
          character: character,
          selected: selectedMessages.contains(message.messageId),
          tapEnabled: tapEnabled,
          onTap: () => onMessageTap(message),
          onLongPress: () => onInspect(message, character),
        ).animate(delay: (20 * index).ms).fadeIn(duration: 220.ms).slideY(begin: 0.04);
      },
    );
  }
}

class _CaseIntro extends StatelessWidget {
  const _CaseIntro({required this.gameCase});

  final GameCase gameCase;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.coral.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(Icons.warning_amber_rounded, color: AppColors.coral),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(gameCase.category, style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 4),
                Text(
                  'Suspicious messages are not highlighted. Read like a detective.',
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

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({
    required this.message,
    required this.character,
    required this.selected,
    required this.tapEnabled,
    required this.onTap,
    required this.onLongPress,
  });

  final ChatMessage message;
  final CharacterProfile? character;
  final bool selected;
  final bool tapEnabled;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final isSystem = message.type == MessageType.system;
    final isDeleted = message.type == MessageType.deleted;
    final alignRight = !isSystem && message.senderId.hashCode.isEven;
    final maxWidth = MediaQuery.sizeOf(context).width * 0.78;
    final bubbleColor = isSystem
        ? AppColors.outline.withValues(alpha: 0.55)
        : alignRight
            ? AppColors.purple.withValues(alpha: 0.24)
            : AppColors.panelSoft;
    final borderColor = selected
        ? AppColors.lime
        : isDeleted
            ? AppColors.coral.withValues(alpha: 0.4)
            : AppColors.outline;

    return Align(
      alignment: isSystem
          ? Alignment.center
          : alignRight
              ? Alignment.centerRight
              : Alignment.centerLeft,
      child: Padding(
        padding: EdgeInsets.only(
          top: isSystem ? 10 : 6,
          bottom: isSystem ? 10 : 6,
          left: alignRight ? 44 : 0,
          right: alignRight ? 0 : 44,
        ),
        child: PressableScale(
          onTap: tapEnabled ? onTap : null,
          semanticLabel: 'Chat message from ${character?.name ?? 'system'}',
          child: GestureDetector(
            onLongPress: onLongPress,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              constraints: BoxConstraints(maxWidth: maxWidth, minHeight: 48),
              padding: const EdgeInsets.fromLTRB(13, 10, 13, 9),
              decoration: BoxDecoration(
                color: bubbleColor,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(20),
                  topRight: const Radius.circular(20),
                  bottomLeft: Radius.circular(alignRight || isSystem ? 20 : 7),
                  bottomRight: Radius.circular(alignRight && !isSystem ? 7 : 20),
                ),
                border: Border.all(color: borderColor, width: selected ? 2 : 1),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: AppColors.lime.withValues(alpha: 0.18),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ]
                    : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!isSystem && character != null) ...[
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(character!.avatarEmoji),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            character!.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                  color: _colorFromHex(character!.colorHex),
                                  fontWeight: FontWeight.w900,
                                ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                  ],
                  if (_isAttachment(message.type))
                    _AttachmentCard(message: message)
                  else
                    Text(
                      isDeleted ? 'This message was deleted' : message.text,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: isDeleted ? AppColors.muted : AppColors.text,
                            fontStyle: isDeleted ? FontStyle.italic : FontStyle.normal,
                          ),
                    ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        DateFormat('h:mm a').format(message.timestamp),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppColors.muted,
                            ),
                      ),
                      if (message.reactionEmoji != null) ...[
                        const SizedBox(width: 7),
                        Text(message.reactionEmoji!),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  bool _isAttachment(MessageType type) {
    return type == MessageType.imageCard ||
        type == MessageType.paymentCard ||
        type == MessageType.pollCard ||
        type == MessageType.voiceNoteTranscript;
  }
}

class _AttachmentCard extends StatelessWidget {
  const _AttachmentCard({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final label = message.attachmentData['label'] as String? ?? 'Saved clue';
    final amount = message.attachmentData['amount'] as String?;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cyan.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.receipt_long_rounded, color: AppColors.cyan, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(message.text, style: Theme.of(context).textTheme.bodyMedium),
          if (amount != null) ...[
            const SizedBox(height: 8),
            Text(
              amount,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.lime,
                  ),
            ),
          ],
        ],
      ),
    );
  }
}

class _EvidenceBoard extends StatelessWidget {
  const _EvidenceBoard({
    required this.gameCase,
    required this.selectedEvidence,
    required this.evidenceEnabled,
    required this.onEvidenceTap,
  });

  final GameCase gameCase;
  final Set<String> selectedEvidence;
  final bool evidenceEnabled;
  final ValueChanged<String> onEvidenceTap;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
      children: [
        Text('Evidence Board', style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 8),
        Text(
          'Swipe back to chat any time. Select receipts only when the objective asks.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.muted),
        ),
        const SizedBox(height: 16),
        for (final clue in gameCase.clues)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: PressableScale(
              onTap: evidenceEnabled ? () => onEvidenceTap(clue.id) : null,
              child: GlassCard(
                borderColor: selectedEvidence.contains(clue.id)
                    ? AppColors.lime
                    : AppColors.outline,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      selectedEvidence.contains(clue.id)
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: selectedEvidence.contains(clue.id)
                          ? AppColors.lime
                          : AppColors.muted,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(clue.title, style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 5),
                          Text(
                            clue.body,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: AppColors.muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _PuzzlePanel extends StatelessWidget {
  const _PuzzlePanel({
    required this.gameCase,
    required this.step,
    required this.stepIndex,
    required this.selectedCharacterId,
    required this.placements,
    required this.onSelectCharacter,
    required this.onPlace,
    required this.onSubmit,
  });

  final GameCase gameCase;
  final PuzzleStep step;
  final int stepIndex;
  final String? selectedCharacterId;
  final Map<String, String> placements;
  final ValueChanged<String> onSelectCharacter;
  final void Function(String slotId, String optionId) onPlace;
  final VoidCallback? onSubmit;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.panel,
        border: Border(top: BorderSide(color: AppColors.outline)),
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      padding: EdgeInsets.fromLTRB(
        16,
        14,
        16,
        14 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    minHeight: 8,
                    value: (stepIndex + 1) / gameCase.puzzleSteps.length,
                    color: AppColors.lime,
                    backgroundColor: AppColors.outline,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '${stepIndex + 1}/${gameCase.puzzleSteps.length}',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: AppColors.muted,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(step.prompt, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: _StepControls(
              key: ValueKey(step.id),
              gameCase: gameCase,
              step: step,
              selectedCharacterId: selectedCharacterId,
              placements: placements,
              onSelectCharacter: onSelectCharacter,
              onPlace: onPlace,
            ),
          ),
          const SizedBox(height: 12),
          AppButton(
            label: stepIndex == gameCase.puzzleSteps.length - 1
                ? 'Close Case'
                : 'Lock Receipt',
            icon: Icons.check_rounded,
            expanded: true,
            onTap: onSubmit,
          ),
        ],
      ),
    );
  }
}

class _StepControls extends StatelessWidget {
  const _StepControls({
    super.key,
    required this.gameCase,
    required this.step,
    required this.selectedCharacterId,
    required this.placements,
    required this.onSelectCharacter,
    required this.onPlace,
  });

  final GameCase gameCase;
  final PuzzleStep step;
  final String? selectedCharacterId;
  final Map<String, String> placements;
  final ValueChanged<String> onSelectCharacter;
  final void Function(String slotId, String optionId) onPlace;

  @override
  Widget build(BuildContext context) {
    if (step.type == PuzzleStepType.tapContradiction ||
        step.type == PuzzleStepType.evidenceSelection) {
      return Text(
        step.type == PuzzleStepType.tapContradiction
            ? 'Tap suspicious chat bubbles above.'
            : 'Swipe to the evidence board and pick the proof.',
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.muted),
      );
    }
    if (step.type == PuzzleStepType.arrangeMissingMessages) {
      return _ArrangeControls(step: step, placements: placements, onPlace: onPlace);
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final character in gameCase.cast)
          PressableScale(
            onTap: () => onSelectCharacter(character.id),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 170),
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: selectedCharacterId == character.id
                    ? AppColors.lime.withValues(alpha: 0.16)
                    : AppColors.panelSoft,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: selectedCharacterId == character.id
                      ? AppColors.lime
                      : AppColors.outline,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(character.avatarEmoji),
                  const SizedBox(width: 6),
                  Text(
                    character.name,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _ArrangeControls extends StatelessWidget {
  const _ArrangeControls({
    required this.step,
    required this.placements,
    required this.onPlace,
  });

  final PuzzleStep step;
  final Map<String, String> placements;
  final void Function(String slotId, String optionId) onPlace;

  @override
  Widget build(BuildContext context) {
    final slots = step.options.map((option) => option.correctSlotId).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final option in step.options)
              Draggable<String>(
                data: option.id,
                feedback: Material(
                  color: Colors.transparent,
                  child: _MissingChip(text: option.text, active: true),
                ),
                childWhenDragging: Opacity(
                  opacity: 0.35,
                  child: _MissingChip(text: option.text, active: false),
                ),
                child: _MissingChip(text: option.text, active: false),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (final slot in slots)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: DragTarget<String>(
                    onAcceptWithDetails: (details) => onPlace(slot, details.data),
                    builder: (context, candidate, rejected) {
                      final optionId = placements[slot];
                      final optionText = optionId == null
                          ? slot.replaceAll('_', ' ').toUpperCase()
                          : step.options.firstWhere((item) => item.id == optionId).text;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        constraints: const BoxConstraints(minHeight: 48),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: candidate.isNotEmpty
                              ? AppColors.cyan.withValues(alpha: 0.14)
                              : AppColors.panelSoft,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: optionId == null ? AppColors.outline : AppColors.lime,
                          ),
                        ),
                        child: Text(
                          optionText,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: optionId == null ? AppColors.muted : AppColors.text,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                      );
                    },
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _MissingChip extends StatelessWidget {
  const _MissingChip({required this.text, required this.active});

  final String text;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 210, minHeight: 42),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: active ? AppColors.lime : AppColors.panelSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: active ? AppColors.lime : AppColors.outline),
      ),
      child: Text(
        text,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: active ? AppColors.ink : AppColors.text,
              fontWeight: FontWeight.w900,
            ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: Theme.of(context)
                  .textTheme
                  .labelLarge
                  ?.copyWith(color: AppColors.muted),
            ),
          ),
          Expanded(
            child: Text(value, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}

String _formatTime(int seconds) {
  final minutes = seconds ~/ 60;
  final remaining = seconds % 60;
  return '$minutes:${remaining.toString().padLeft(2, '0')}';
}

Color _colorFromHex(String hex) {
  final value = hex.replaceFirst('#', '');
  return Color(int.parse('FF$value', radix: 16));
}
