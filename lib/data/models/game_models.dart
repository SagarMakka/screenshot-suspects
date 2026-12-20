import 'dart:convert';

enum CaseDifficulty { easy, medium, hard, savage }

enum MessageType {
  text,
  deleted,
  reaction,
  imageCard,
  paymentCard,
  pollCard,
  voiceNoteTranscript,
  system,
}

enum PuzzleStepType {
  tapContradiction,
  arrangeMissingMessages,
  motiveMatch,
  culpritAccusation,
  evidenceSelection,
}

CaseDifficulty difficultyFromJson(String value) => CaseDifficulty.values
    .firstWhere((item) => item.name == value, orElse: () => CaseDifficulty.easy);

MessageType messageTypeFromJson(String value) {
  final normalized = value.replaceAll('_', '').toLowerCase();
  return MessageType.values.firstWhere(
    (item) => item.name.toLowerCase() == normalized,
    orElse: () => MessageType.text,
  );
}

PuzzleStepType puzzleStepTypeFromJson(String value) {
  final normalized = value.replaceAll('_', '').toLowerCase();
  return PuzzleStepType.values.firstWhere(
    (item) => item.name.toLowerCase() == normalized,
    orElse: () => PuzzleStepType.tapContradiction,
  );
}

class CharacterProfile {
  const CharacterProfile({
    required this.id,
    required this.name,
    required this.handle,
    required this.avatarEmoji,
    required this.colorHex,
    required this.trait,
  });

  factory CharacterProfile.fromJson(Map<String, dynamic> json) {
    return CharacterProfile(
      id: json['id'] as String,
      name: json['name'] as String,
      handle: json['handle'] as String,
      avatarEmoji: json['avatarEmoji'] as String,
      colorHex: json['colorHex'] as String,
      trait: json['trait'] as String,
    );
  }

  final String id;
  final String name;
  final String handle;
  final String avatarEmoji;
  final String colorHex;
  final String trait;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'handle': handle,
        'avatarEmoji': avatarEmoji,
        'colorHex': colorHex,
        'trait': trait,
      };
}

class ChatMessage {
  const ChatMessage({
    required this.messageId,
    required this.senderId,
    required this.timestamp,
    required this.type,
    required this.text,
    required this.visibleToPlayer,
    required this.isSuspicious,
    required this.clueIds,
    required this.displayOrder,
    this.reactionEmoji,
    this.repliedToMessageId,
    this.attachmentData = const {},
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      messageId: json['messageId'] as String,
      senderId: json['senderId'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      type: messageTypeFromJson(json['type'] as String),
      text: json['text'] as String? ?? '',
      visibleToPlayer: json['visibleToPlayer'] as bool? ?? true,
      isSuspicious: json['isSuspicious'] as bool? ?? false,
      clueIds: (json['clueIds'] as List<dynamic>? ?? const [])
          .map((item) => item as String)
          .toList(growable: false),
      reactionEmoji: json['reactionEmoji'] as String?,
      repliedToMessageId: json['repliedToMessageId'] as String?,
      attachmentData:
          (json['attachmentData'] as Map?)?.cast<String, dynamic>() ?? const {},
      displayOrder: json['displayOrder'] as int,
    );
  }

  final String messageId;
  final String senderId;
  final DateTime timestamp;
  final MessageType type;
  final String text;
  final bool visibleToPlayer;
  final bool isSuspicious;
  final List<String> clueIds;
  final String? reactionEmoji;
  final String? repliedToMessageId;
  final Map<String, dynamic> attachmentData;
  final int displayOrder;

  Map<String, dynamic> toJson() => {
        'messageId': messageId,
        'senderId': senderId,
        'timestamp': timestamp.toIso8601String(),
        'type': type.name,
        'text': text,
        'visibleToPlayer': visibleToPlayer,
        'isSuspicious': isSuspicious,
        'clueIds': clueIds,
        'reactionEmoji': reactionEmoji,
        'repliedToMessageId': repliedToMessageId,
        'attachmentData': attachmentData,
        'displayOrder': displayOrder,
      };
}

class Clue {
  const Clue({
    required this.id,
    required this.title,
    required this.body,
    required this.provesCharacterId,
  });

  factory Clue.fromJson(Map<String, dynamic> json) {
    return Clue(
      id: json['id'] as String,
      title: json['title'] as String,
      body: json['body'] as String,
      provesCharacterId: json['provesCharacterId'] as String,
    );
  }

  final String id;
  final String title;
  final String body;
  final String provesCharacterId;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'provesCharacterId': provesCharacterId,
      };
}

class MissingMessageOption {
  const MissingMessageOption({
    required this.id,
    required this.text,
    required this.correctSlotId,
  });

  factory MissingMessageOption.fromJson(Map<String, dynamic> json) {
    return MissingMessageOption(
      id: json['id'] as String,
      text: json['text'] as String,
      correctSlotId: json['correctSlotId'] as String,
    );
  }

  final String id;
  final String text;
  final String correctSlotId;

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'correctSlotId': correctSlotId,
      };
}

class PuzzleStep {
  const PuzzleStep({
    required this.id,
    required this.type,
    required this.prompt,
    this.correctMessageIds = const [],
    this.options = const [],
    this.correctCharacterId,
    this.correctEvidenceIds = const [],
    this.motiveByCharacterId = const {},
  });

  factory PuzzleStep.fromJson(Map<String, dynamic> json) {
    return PuzzleStep(
      id: json['id'] as String,
      type: puzzleStepTypeFromJson(json['type'] as String),
      prompt: json['prompt'] as String,
      correctMessageIds:
          (json['correctMessageIds'] as List<dynamic>? ?? const [])
              .map((item) => item as String)
              .toList(growable: false),
      options: (json['options'] as List<dynamic>? ?? const [])
          .map((item) => MissingMessageOption.fromJson(
                (item as Map).cast<String, dynamic>(),
              ))
          .toList(growable: false),
      correctCharacterId: json['correctCharacterId'] as String?,
      correctEvidenceIds:
          (json['correctEvidenceIds'] as List<dynamic>? ?? const [])
              .map((item) => item as String)
              .toList(growable: false),
      motiveByCharacterId:
          (json['motiveByCharacterId'] as Map?)?.cast<String, String>() ??
              const {},
    );
  }

  final String id;
  final PuzzleStepType type;
  final String prompt;
  final List<String> correctMessageIds;
  final List<MissingMessageOption> options;
  final String? correctCharacterId;
  final List<String> correctEvidenceIds;
  final Map<String, String> motiveByCharacterId;

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'prompt': prompt,
        'correctMessageIds': correctMessageIds,
        'options': options.map((item) => item.toJson()).toList(),
        'correctCharacterId': correctCharacterId,
        'correctEvidenceIds': correctEvidenceIds,
        'motiveByCharacterId': motiveByCharacterId,
      };
}

class GameCase {
  const GameCase({
    required this.id,
    required this.dailyNumber,
    required this.dateKey,
    required this.title,
    required this.shortHook,
    required this.category,
    required this.difficulty,
    required this.estimatedPlayTimeSeconds,
    required this.cast,
    required this.messages,
    required this.clues,
    required this.puzzleSteps,
    required this.finalCulpritId,
    required this.evidenceIds,
    required this.explanation,
    required this.resultFlavorText,
    required this.hints,
  });

  factory GameCase.fromJson(Map<String, dynamic> json) {
    return GameCase(
      id: json['id'] as String,
      dailyNumber: json['dailyNumber'] as int,
      dateKey: json['dateKey'] as String,
      title: json['title'] as String,
      shortHook: json['shortHook'] as String,
      category: json['category'] as String,
      difficulty: difficultyFromJson(json['difficulty'] as String),
      estimatedPlayTimeSeconds: json['estimatedPlayTimeSeconds'] as int,
      cast: (json['cast'] as List<dynamic>)
          .map((item) => CharacterProfile.fromJson(
                (item as Map).cast<String, dynamic>(),
              ))
          .toList(growable: false),
      messages: (json['messages'] as List<dynamic>)
          .map((item) => ChatMessage.fromJson(
                (item as Map).cast<String, dynamic>(),
              ))
          .toList(growable: false),
      clues: (json['clues'] as List<dynamic>)
          .map((item) => Clue.fromJson((item as Map).cast<String, dynamic>()))
          .toList(growable: false),
      puzzleSteps: (json['puzzleSteps'] as List<dynamic>)
          .map((item) =>
              PuzzleStep.fromJson((item as Map).cast<String, dynamic>()))
          .toList(growable: false),
      finalCulpritId: json['finalCulpritId'] as String,
      evidenceIds: (json['evidenceIds'] as List<dynamic>)
          .map((item) => item as String)
          .toList(growable: false),
      explanation: json['explanation'] as String,
      resultFlavorText: json['resultFlavorText'] as String,
      hints: (json['hints'] as List<dynamic>)
          .map((item) => item as String)
          .toList(growable: false),
    );
  }

  final String id;
  final int dailyNumber;
  final String dateKey;
  final String title;
  final String shortHook;
  final String category;
  final CaseDifficulty difficulty;
  final int estimatedPlayTimeSeconds;
  final List<CharacterProfile> cast;
  final List<ChatMessage> messages;
  final List<Clue> clues;
  final List<PuzzleStep> puzzleSteps;
  final String finalCulpritId;
  final List<String> evidenceIds;
  final String explanation;
  final String resultFlavorText;
  final List<String> hints;

  CharacterProfile get culprit =>
      cast.firstWhere((character) => character.id == finalCulpritId);

  Map<String, dynamic> toJson() => {
        'id': id,
        'dailyNumber': dailyNumber,
        'dateKey': dateKey,
        'title': title,
        'shortHook': shortHook,
        'category': category,
        'difficulty': difficulty.name,
        'estimatedPlayTimeSeconds': estimatedPlayTimeSeconds,
        'cast': cast.map((item) => item.toJson()).toList(),
        'messages': messages.map((item) => item.toJson()).toList(),
        'clues': clues.map((item) => item.toJson()).toList(),
        'puzzleSteps': puzzleSteps.map((item) => item.toJson()).toList(),
        'finalCulpritId': finalCulpritId,
        'evidenceIds': evidenceIds,
        'explanation': explanation,
        'resultFlavorText': resultFlavorText,
        'hints': hints,
      };

  String encode() => jsonEncode(toJson());
}

class CaseResult {
  const CaseResult({
    required this.caseId,
    required this.dateKey,
    required this.dailyNumber,
    required this.elapsedSeconds,
    required this.mistakes,
    required this.hintsUsed,
    required this.teaAccuracy,
    required this.ratingTitle,
    required this.completedAt,
    required this.resultGrid,
  });

  factory CaseResult.fromJson(Map<String, dynamic> json) {
    return CaseResult(
      caseId: json['caseId'] as String,
      dateKey: json['dateKey'] as String,
      dailyNumber: json['dailyNumber'] as int,
      elapsedSeconds: json['elapsedSeconds'] as int,
      mistakes: json['mistakes'] as int,
      hintsUsed: json['hintsUsed'] as int,
      teaAccuracy: json['teaAccuracy'] as int,
      ratingTitle: json['ratingTitle'] as String,
      completedAt: DateTime.parse(json['completedAt'] as String),
      resultGrid: (json['resultGrid'] as List<dynamic>)
          .map((item) => item as String)
          .toList(growable: false),
    );
  }

  final String caseId;
  final String dateKey;
  final int dailyNumber;
  final int elapsedSeconds;
  final int mistakes;
  final int hintsUsed;
  final int teaAccuracy;
  final String ratingTitle;
  final DateTime completedAt;
  final List<String> resultGrid;

  Map<String, dynamic> toJson() => {
        'caseId': caseId,
        'dateKey': dateKey,
        'dailyNumber': dailyNumber,
        'elapsedSeconds': elapsedSeconds,
        'mistakes': mistakes,
        'hintsUsed': hintsUsed,
        'teaAccuracy': teaAccuracy,
        'ratingTitle': ratingTitle,
        'completedAt': completedAt.toIso8601String(),
        'resultGrid': resultGrid,
      };
}

class GameStats {
  const GameStats({
    required this.currentStreak,
    required this.bestStreak,
    required this.casesSolved,
    required this.averageAccuracy,
    required this.streakSavers,
    required this.completedDateKeys,
  });

  static const empty = GameStats(
    currentStreak: 0,
    bestStreak: 0,
    casesSolved: 0,
    averageAccuracy: 0,
    streakSavers: 0,
    completedDateKeys: {},
  );

  final int currentStreak;
  final int bestStreak;
  final int casesSolved;
  final int averageAccuracy;
  final int streakSavers;
  final Set<String> completedDateKeys;
}
