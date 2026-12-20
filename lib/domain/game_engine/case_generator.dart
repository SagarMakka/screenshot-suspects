import 'dart:convert';

import 'package:flutter/services.dart';

import '../../data/models/game_models.dart';

final launchEpoch = DateTime.utc(2026, 1, 1);
const totalDailyContentCount = 730;

String dateKey(DateTime date) {
  final utc = DateTime.utc(date.year, date.month, date.day);
  final month = utc.month.toString().padLeft(2, '0');
  final day = utc.day.toString().padLeft(2, '0');
  return '${utc.year}-$month-$day';
}

int dailyIndexForDate(DateTime date) {
  final normalized = DateTime.utc(date.year, date.month, date.day);
  final raw = normalized.difference(launchEpoch).inDays;
  return ((raw % totalDailyContentCount) + totalDailyContentCount) %
      totalDailyContentCount;
}

class HandcraftedSeed {
  const HandcraftedSeed({
    required this.title,
    required this.shortHook,
    required this.category,
    required this.difficulty,
    required this.culpritMotive,
    required this.coreClue,
    required this.resultFlavorText,
  });

  factory HandcraftedSeed.fromJson(Map<String, dynamic> json) {
    return HandcraftedSeed(
      title: json['title'] as String,
      shortHook: json['shortHook'] as String,
      category: json['category'] as String,
      difficulty: difficultyFromJson(json['difficulty'] as String),
      culpritMotive: json['culpritMotive'] as String,
      coreClue: json['coreClue'] as String,
      resultFlavorText: json['resultFlavorText'] as String,
    );
  }

  final String title;
  final String shortHook;
  final String category;
  final CaseDifficulty difficulty;
  final String culpritMotive;
  final String coreClue;
  final String resultFlavorText;
}

class SeedCaseLoader {
  const SeedCaseLoader({AssetBundle? bundle}) : _bundle = bundle;

  final AssetBundle? _bundle;

  Future<List<HandcraftedSeed>> load() async {
    final raw = await (_bundle ?? rootBundle)
        .loadString('assets/cases/handcrafted_cases.json');
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((item) => HandcraftedSeed.fromJson(
              (item as Map).cast<String, dynamic>(),
            ))
        .toList(growable: false);
  }
}

class ProceduralCaseGenerator {
  const ProceduralCaseGenerator();

  GameCase generate({
    required int dailyIndex,
    required DateTime date,
    HandcraftedSeed? seed,
  }) {
    final key = dateKey(date);
    final random = StableRandom.fromString('screenshot-suspects-v1-$key');
    final String category =
        seed?.category ?? random.pick<String>(_categories);
    final CaseDifficulty difficulty =
        seed?.difficulty ?? random.pick<CaseDifficulty>(CaseDifficulty.values);
    final cast = _buildCast(random);
    final culprit = cast[random.nextInt(cast.length)];
    final support = cast.where((item) => item.id != culprit.id).toList();
    final String title = seed?.title ?? _titleFor(category, dailyIndex, random);
    final String hook = seed?.shortHook ?? _hookFor(category, random);
    final String motive = seed?.culpritMotive ?? _motiveFor(category, random);
    final String coreClue =
        seed?.coreClue ?? _clueFor(category, culprit.name, random);
    final base = DateTime(date.year, date.month, date.day, 20, 5);
    final clueA = 'clue_${dailyIndex}_timestamp';
    final clueB = 'clue_${dailyIndex}_reply';
    final clueC = 'clue_${dailyIndex}_motive';
    final messages = _messagesFor(
      dailyIndex: dailyIndex,
      base: base,
      category: category,
      culprit: culprit,
      support: support,
      clues: [clueA, clueB, clueC],
      random: random,
    );
    final missingOptions = [
      MissingMessageOption(
        id: 'missing_${dailyIndex}_a',
        text: 'Wait, why does the receipt time say 8:03?',
        correctSlotId: 'slot_a',
      ),
      MissingMessageOption(
        id: 'missing_${dailyIndex}_b',
        text: '${culprit.name}, that screenshot is from before the final total.',
        correctSlotId: 'slot_b',
      ),
      MissingMessageOption(
        id: 'missing_${dailyIndex}_c',
        text: 'Also the reaction came before the excuse. Very normal behavior.',
        correctSlotId: 'slot_c',
      ),
    ];
    final motives = <String, String>{
      for (final character in cast)
        character.id: character.id == culprit.id
            ? motive
            : random.pick(_decoyMotives),
    };
    final evidenceIds = [clueA, clueB, clueC];

    return GameCase(
      id: 'daily_${dailyIndex.toString().padLeft(3, '0')}_$key',
      dailyNumber: dailyIndex + 1,
      dateKey: key,
      title: title,
      shortHook: hook,
      category: category,
      difficulty: difficulty,
      estimatedPlayTimeSeconds: _targetSeconds(difficulty),
      cast: cast,
      messages: messages,
      clues: [
        Clue(
          id: clueA,
          title: 'Timestamp receipt',
          body: coreClue,
          provesCharacterId: culprit.id,
        ),
        Clue(
          id: clueB,
          title: 'Reply preview',
          body: '${support.first.name} replied to a detail ${culprit.name} '
              'claims was never posted.',
          provesCharacterId: culprit.id,
        ),
        Clue(
          id: clueC,
          title: 'Motive match',
          body: '${culprit.name}: $motive',
          provesCharacterId: culprit.id,
        ),
      ],
      puzzleSteps: [
        PuzzleStep(
          id: 'step_${dailyIndex}_tap',
          type: PuzzleStepType.tapContradiction,
          prompt: 'Tap the two bubbles that do not line up.',
          correctMessageIds: [
            'm_${dailyIndex}_culprit_excuse',
            'm_${dailyIndex}_evidence_card',
          ],
        ),
        PuzzleStep(
          id: 'step_${dailyIndex}_arrange',
          type: PuzzleStepType.arrangeMissingMessages,
          prompt: 'Restore the missing receipts in order.',
          options: missingOptions,
        ),
        PuzzleStep(
          id: 'step_${dailyIndex}_motive',
          type: PuzzleStepType.motiveMatch,
          prompt: 'Match the motive that actually fits the suspect.',
          correctCharacterId: culprit.id,
          motiveByCharacterId: motives,
        ),
        PuzzleStep(
          id: 'step_${dailyIndex}_culprit',
          type: PuzzleStepType.culpritAccusation,
          prompt: 'Accuse the culprit.',
          correctCharacterId: culprit.id,
        ),
        PuzzleStep(
          id: 'step_${dailyIndex}_evidence',
          type: PuzzleStepType.evidenceSelection,
          prompt: 'Select the receipts that prove it.',
          correctEvidenceIds: evidenceIds.take(2).toList(growable: false),
        ),
      ],
      finalCulpritId: culprit.id,
      evidenceIds: evidenceIds,
      explanation: '${culprit.name} is the culprit. $coreClue The motive also '
          'fits: $motive The other screenshots are loud, but these receipts '
          'do the actual work.',
      resultFlavorText:
          seed?.resultFlavorText ?? random.pick(_resultFlavorTexts),
      hints: [
        'Start with timestamps. The messy one is usually hiding in plain sight.',
        'Look for a reply or reaction that happened before the excuse.',
        '${culprit.name} has the only motive that matches the receipt trail.',
      ],
    );
  }

  List<CharacterProfile> _buildCast(StableRandom random) {
    final shuffled = [..._characters]..shuffleWith(random);
    return List.generate(5, (index) {
      final source = shuffled[index];
      return CharacterProfile(
        id: 'c$index',
        name: source.name,
        handle: source.handle,
        avatarEmoji: source.avatarEmoji,
        colorHex: source.colorHex,
        trait: source.trait,
      );
    }, growable: false);
  }

  List<ChatMessage> _messagesFor({
    required int dailyIndex,
    required DateTime base,
    required String category,
    required CharacterProfile culprit,
    required List<CharacterProfile> support,
    required List<String> clues,
    required StableRandom random,
  }) {
    final everyone = [culprit, ...support];
    final cardType = random.pick([
      MessageType.paymentCard,
      MessageType.imageCard,
      MessageType.pollCard,
      MessageType.voiceNoteTranscript,
    ]);
    ChatMessage message(
      int order,
      CharacterProfile sender,
      String id,
      String text, {
      MessageType type = MessageType.text,
      bool suspicious = false,
      List<String> clueIds = const [],
      String? reactionEmoji,
      String? replyTo,
      Map<String, dynamic> attachment = const {},
    }) {
      return ChatMessage(
        messageId: 'm_${dailyIndex}_$id',
        senderId: sender.id,
        timestamp: base.add(Duration(minutes: order * 3 + random.nextInt(2))),
        type: type,
        text: text,
        visibleToPlayer: true,
        isSuspicious: suspicious,
        clueIds: clueIds,
        reactionEmoji: reactionEmoji,
        repliedToMessageId: replyTo,
        attachmentData: attachment,
        displayOrder: order,
      );
    }

    return [
      message(
        0,
        support[0],
        'open',
        'Okay, today’s drama is officially in evidence mode.',
        type: MessageType.system,
      ),
      message(
        1,
        support[1],
        'hook',
        _chatOpeningFor(category),
      ),
      message(
        2,
        culprit,
        'culprit_excuse',
        _culpritExcuseFor(category, culprit.name),
        suspicious: true,
        clueIds: [clues[0]],
      ),
      message(
        3,
        support[2],
        'question',
        'Then why does your story have two different times?',
        replyTo: 'm_${dailyIndex}_culprit_excuse',
      ),
      message(
        4,
        support[3],
        'deleted',
        'This message was deleted',
        type: MessageType.deleted,
        clueIds: [clues[1]],
      ),
      message(
        5,
        culprit,
        'deflect',
        'Arre I said what I said. Don’t turn this into a courtroom.',
      ),
      message(
        6,
        support[0],
        'receipt_callout',
        'Too late. The chat is already wearing a blazer.',
        reactionEmoji: '⚖️',
      ),
      message(
        7,
        culprit,
        'evidence_card',
        _cardTextFor(category),
        type: cardType,
        suspicious: true,
        clueIds: [clues[0], clues[2]],
        attachment: {
          'label': _attachmentLabelFor(cardType),
          'amount': '₹${299 + random.nextInt(400)}',
          'time': '20:03',
          'status': 'Saved screenshot',
        },
      ),
      message(
        8,
        support[1],
        'reaction',
        'Interesting how the “proof” is older than the final message.',
        type: MessageType.reaction,
        reactionEmoji: random.pick(['👀', '💀', '🫡', '📸']),
      ),
      message(
        9,
        support[2],
        'missing_slot',
        'Missing message slot',
        type: MessageType.deleted,
      ),
      message(
        10,
        support[3],
        'motive',
        'Also ${culprit.name} had a very specific reason to dodge this.',
        clueIds: [clues[2]],
      ),
      message(
        11,
        random.pick(everyone),
        'closer',
        'Someone is lying. Receipts are loading...',
      ),
    ];
  }

  String _titleFor(String category, int dailyIndex, StableRandom random) {
    final title = random.pick(_categoryTitles[category] ?? _genericTitles);
    return '$title #${(dailyIndex + 1).toString().padLeft(3, '0')}';
  }

  String _hookFor(String category, StableRandom random) {
    return random.pick(_categoryHooks[category] ?? _genericHooks);
  }

  String _motiveFor(String category, StableRandom random) {
    return random.pick(_categoryMotives[category] ?? _decoyMotives);
  }

  String _clueFor(String category, String name, StableRandom random) {
    final clue = random.pick(_categoryClues[category] ?? _genericClues);
    return clue.replaceAll('{name}', name);
  }

  int _targetSeconds(CaseDifficulty difficulty) => switch (difficulty) {
        CaseDifficulty.easy => 150,
        CaseDifficulty.medium => 210,
        CaseDifficulty.hard => 270,
        CaseDifficulty.savage => 330,
      };

  String _chatOpeningFor(String category) => switch (category) {
        'Who didn’t pay?' => 'The split is missing one payment. Very cute.',
        'Who leaked the plan?' =>
          'Only this group knew the plan. Somehow half the college knows.',
        'Who lied about sleeping?' =>
          'Someone slept through the plan but reacted to the memes.',
        'Who ate the last slice?' => 'One slice vanished. Everyone has alibis.',
        'Who copied the assignment?' =>
          'Two docs. Same typo. Same panic energy.',
        'Who changed the group name?' =>
          'The group name changed at the exact wrong time.',
        'Who sent screenshot to wrong person?' =>
          'A screenshot escaped containment.',
        'Who deleted the message?' =>
          'Deleted message. Loud reply. Beautiful mess.',
        'Who faked being offline?' =>
          'Offline people do not keep reacting this fast.',
        'Who ordered extra food and denied it?' =>
          'The bill has extra items and zero accountability.',
        'Who ruined the surprise?' =>
          'The surprise got leaked with suspicious timing.',
        'Who used someone else’s coupon?' =>
          'The coupon disappeared right before checkout.',
        'Who ghosted the group plan?' =>
          'Ghosted the plan, haunted the group chat.',
        'Who posted the private story?' =>
          'The private story found a public audience.',
        'Who lied about reaching home?' =>
          'Reached home, apparently from inside a cab.',
        'Who broke the streak?' => 'The streak died and nobody wants custody.',
        'Who muted the group?' =>
          'Muted the plan. Unmuted the gossip. Classic.',
        'Who started the rumor?' =>
          'The rumor entered the chat with suspicious confidence.',
        'Who took credit?' => 'Someone borrowed an idea and kept the applause.',
        'Who cancelled at the last minute?' =>
          'The cancellation happened before the excuse could exist.',
        _ => 'The chat has a liar hiding between the timestamps.',
      };

  String _culpritExcuseFor(String category, String name) => switch (category) {
        'Who didn’t pay?' => 'I paid already. Check properly before blaming me.',
        'Who leaked the plan?' => 'I didn’t send the location to anyone.',
        'Who lied about sleeping?' => 'I was asleep by 10. Fully gone.',
        'Who ate the last slice?' => 'I didn’t touch the last slice, promise.',
        'Who copied the assignment?' => 'My answer is original. Coincidences happen.',
        'Who changed the group name?' => 'I saw the rename after everyone else.',
        'Who sent screenshot to wrong person?' => 'I only saved it, didn’t forward.',
        'Who deleted the message?' => 'I deleted nothing important.',
        'Who faked being offline?' => 'Network was dead. I was not even online.',
        'Who ordered extra food and denied it?' => 'Those extras are not mine.',
        'Who ruined the surprise?' => 'I never mentioned the surprise to them.',
        'Who used someone else’s coupon?' => 'Coupon was already gone when I checked.',
        'Who ghosted the group plan?' => 'I replied when I saw it.',
        'Who posted the private story?' => 'I didn’t share anything private.',
        'Who lied about reaching home?' => 'I was outside at 8 sharp.',
        'Who broke the streak?' => 'I did my part. Don’t put this on me.',
        'Who muted the group?' => 'I never mute this group. Too much content.',
        'Who started the rumor?' => 'I only heard it from someone else.',
        'Who took credit?' => 'That idea was mine from the start.',
        'Who cancelled at the last minute?' => 'I cancelled only after the emergency.',
        _ => '$name says the receipts are fake.',
      };

  String _cardTextFor(String category) {
    if (category.contains('pay') || category.contains('food')) {
      return 'Payment receipt: completed at 20:03';
    }
    if (category.contains('sleep') || category.contains('offline')) {
      return 'Screenshot card: active 4 min ago';
    }
    if (category.contains('assignment')) {
      return 'File card: final_draft_v7_reallyfinal.doc';
    }
    if (category.contains('story') || category.contains('leaked')) {
      return 'Image card: cropped screenshot preview';
    }
    return 'Attachment card: saved at 20:03';
  }

  String _attachmentLabelFor(MessageType type) => switch (type) {
        MessageType.paymentCard => 'Payment clue',
        MessageType.imageCard => 'Screenshot clue',
        MessageType.pollCard => 'Poll clue',
        MessageType.voiceNoteTranscript => 'Voice note transcript',
        _ => 'Attachment clue',
      };
}

class StableRandom {
  StableRandom(this._state);

  factory StableRandom.fromString(String input) {
    var hash = 2166136261;
    for (final unit in input.codeUnits) {
      hash ^= unit;
      hash = (hash * 16777619) & 0xffffffff;
    }
    return StableRandom(hash);
  }

  int _state;

  int nextInt(int max) {
    _state = (1664525 * _state + 1013904223) & 0xffffffff;
    return _state % max;
  }

  T pick<T>(List<T> values) => values[nextInt(values.length)];
}

extension _StableShuffle<T> on List<T> {
  void shuffleWith(StableRandom random) {
    for (var i = length - 1; i > 0; i--) {
      final j = random.nextInt(i + 1);
      final temp = this[i];
      this[i] = this[j];
      this[j] = temp;
    }
  }
}

class _CharacterSeed {
  const _CharacterSeed(
    this.name,
    this.handle,
    this.avatarEmoji,
    this.colorHex,
    this.trait,
  );

  final String name;
  final String handle;
  final String avatarEmoji;
  final String colorHex;
  final String trait;
}

const _characters = [
  _CharacterSeed('Aarav', '@aarav.exe', '🧢', 'FF6B8A', 'Fast texter'),
  _CharacterSeed('Kiara', '@kiki_receipts', '💅', '8B5CF6', 'Screenshot queen'),
  _CharacterSeed('Kabir', '@kabir_kalm', '🎧', '35D0FF', 'Too calm'),
  _CharacterSeed('Meera', '@meeramode', '🌙', 'B8F34A', 'Night owl'),
  _CharacterSeed('Dev', '@dev_debugs', '🕹️', 'FFB703', 'Logic bro'),
  _CharacterSeed('Rhea', '@rhea_reads', '📚', 'FF8A3D', 'Detail hunter'),
  _CharacterSeed('Ishaan', '@ishaan_ish', '⚡', '7CFFCB', 'Instant reactor'),
  _CharacterSeed('Tara', '@tara_tells', '🪩', 'C084FC', 'Social radar'),
  _CharacterSeed('Naina', '@naina_notes', '📝', 'F472B6', 'Keeps notes'),
  _CharacterSeed('Vivaan', '@vivaan_vibes', '🍕', 'A3E635', 'Snack captain'),
];

const _categories = [
  'Who didn’t pay?',
  'Who leaked the plan?',
  'Who lied about sleeping?',
  'Who ate the last slice?',
  'Who copied the assignment?',
  'Who changed the group name?',
  'Who sent screenshot to wrong person?',
  'Who deleted the message?',
  'Who faked being offline?',
  'Who ordered extra food and denied it?',
  'Who ruined the surprise?',
  'Who used someone else’s coupon?',
  'Who ghosted the group plan?',
  'Who posted the private story?',
  'Who lied about reaching home?',
  'Who broke the streak?',
  'Who muted the group?',
  'Who started the rumor?',
  'Who took credit?',
  'Who cancelled at the last minute?',
];

const _genericTitles = [
  'The Screenshot Spiral',
  'The Midnight Receipt',
  'The Group Chat Trial',
  'The Timestamp Trap',
];

const _genericHooks = [
  'One chat. Five suspects. Too many alibis.',
  'A small excuse becomes a full courtroom situation.',
  'The group chat is messy, but the receipts are crisp.',
];

const _genericClues = [
  '{name} posts proof from before the thing they claim happened.',
  '{name} reacts inside the exact window they deny being active.',
  '{name} quotes a detail that was never visible to everyone.',
];

const _resultFlavorTexts = [
  'Case closed. Drama survived.',
  'Receipts are loading...',
  'Someone got folded by a timestamp.',
  'Certified Screenshot Lawyer.',
  'The chat has been legally side-eyed.',
];

const _decoyMotives = [
  'Wanted the group to stop tagging them.',
  'Was trying to keep the plan simple.',
  'Panicked and over-explained.',
  'Wanted snack credit with minimum effort.',
  'Did not want another voice note debate.',
];

const _categoryTitles = {
  'Who didn’t pay?': ['The Split Bill Suspicion', 'The Payment Ping'],
  'Who leaked the plan?': ['The Location Leak', 'The Party Pin Problem'],
  'Who lied about sleeping?': ['The Sleep Mode Lie', 'The Midnight Online Case'],
  'Who ate the last slice?': ['The Last Slice Trial', 'The Crust Crime'],
  'Who copied the assignment?': ['The Copycat Draft', 'The Same Typo Case'],
  'Who changed the group name?': ['The Rename Roast', 'The Group Name Switch'],
  'Who sent screenshot to wrong person?': [
    'The Wrong Chat Screenshot',
    'The Forward Fail',
  ],
  'Who deleted the message?': ['The Deleted Confession', 'The Vanishing Text'],
  'Who faked being offline?': ['The Offline Act', 'The Network Excuse'],
  'Who ordered extra food and denied it?': [
    'The Extra Add-On',
    'The Snack Split Scam',
  ],
  'Who ruined the surprise?': ['The Surprise Spill', 'The Cake Plan Leak'],
  'Who used someone else’s coupon?': ['The Coupon Swipe', 'The Discount Drama'],
  'Who ghosted the group plan?': ['The Ghosted Plan', 'The Vanishing RSVP'],
  'Who posted the private story?': ['The Private Story Leak', 'The Story Spill'],
  'Who lied about reaching home?': ['The Fake Arrival', 'The Outside Excuse'],
  'Who broke the streak?': ['The Broken Streak', 'The Streak Sabotage'],
  'Who muted the group?': ['The Selective Mute', 'The Notification Lie'],
  'Who started the rumor?': ['The Rumor Starter', 'The Whisper Screenshot'],
  'Who took credit?': ['The Borrowed Idea', 'The Credit Grab'],
  'Who cancelled at the last minute?': [
    'The Pre-Planned Cancel',
    'The Last-Minute Exit',
  ],
};

const _categoryHooks = {
  'Who didn’t pay?': ['A clean split. A dirty receipt.'],
  'Who leaked the plan?': ['The invite list was short. The leak was fast.'],
  'Who lied about sleeping?': ['The sleep excuse has notification fingerprints.'],
  'Who ate the last slice?': ['The plate is empty and the alibis are louder.'],
};

const _categoryMotives = {
  'Who didn’t pay?': [
    'Wanted the snack without the split.',
    'Reused old proof to avoid paying.',
  ],
  'Who leaked the plan?': [
    'Wanted to look like the organizer.',
    'Forwarded the plan to flex insider status.',
  ],
  'Who lied about sleeping?': [
    'Avoided the plan while still watching the chat.',
    'Wanted plausible deniability for ghosting.',
  ],
  'Who ate the last slice?': [
    'Wanted the last slice without getting roasted.',
    'Thought nobody would check the reflection.',
  ],
};

const _categoryClues = {
  'Who didn’t pay?': [
    '{name} shows a payment timestamp from before the final total.',
    '{name} uses a receipt ID that does not belong to this split.',
  ],
  'Who leaked the plan?': [
    '{name} posts a crop that still reveals the location preview.',
    '{name} knows the leaked wording before anyone posts it back.',
  ],
  'Who lied about sleeping?': [
    '{name} reacts to a poll during the claimed sleep window.',
    '{name} shares a screenshot with active status after the excuse.',
  ],
  'Who ate the last slice?': [
    '{name} has the empty plate reflection in their selfie card.',
    '{name} mentions a topping nobody else saw on the last slice.',
  ],
};
