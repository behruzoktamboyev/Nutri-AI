class ChatTurn {
  const ChatTurn({required this.role, required this.content});

  final String role;
  final String content;

  Map<String, dynamic> toJson() => {'role': role, 'content': content};
}

class ChatReply {
  const ChatReply({
    required this.reply,
    required this.provider,
    this.fallbackUsed = false,
  });

  factory ChatReply.fromJson(Map<String, dynamic> json) {
    final reply = json['reply'];
    if (reply is! String) {
      throw const FormatException('Chat reply is missing a string reply field');
    }
    return ChatReply(
      reply: reply,
      provider: json['provider'] as String? ?? 'mock',
      fallbackUsed: json['fallback_used'] as bool? ?? false,
    );
  }

  final String reply;
  final String provider;
  final bool fallbackUsed;
}

class ChatStatus {
  const ChatStatus({required this.provider, required this.available});

  factory ChatStatus.fromJson(Map<String, dynamic> json) {
    return ChatStatus(
      provider: json['provider'] as String? ?? 'mock',
      available: json['available'] as bool? ?? true,
    );
  }

  final String provider;
  final bool available;
}

enum AiMemoryCategory {
  dislike('dislike'),
  like('like'),
  allergy('allergy'),
  dietHabit('diet_habit'),
  healthFact('health_fact'),
  general('general');

  const AiMemoryCategory(this.wire);
  final String wire;

  static AiMemoryCategory fromWire(String? value) {
    return AiMemoryCategory.values.firstWhere(
      (item) => item.wire == value,
      orElse: () => AiMemoryCategory.general,
    );
  }
}

class AiMemoryItem {
  const AiMemoryItem({
    required this.id,
    required this.content,
    required this.createdAt,
    required this.updatedAt,
    this.category = AiMemoryCategory.general,
    this.subjectKey = '',
  });

  factory AiMemoryItem.fromJson(Map<String, dynamic> json) {
    final created = DateTime.tryParse(json['created_at'] as String? ?? '') ??
        DateTime.now();
    return AiMemoryItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      content: json['content'] as String? ?? '',
      category: AiMemoryCategory.fromWire(json['category'] as String?),
      subjectKey: json['subject_key'] as String? ?? '',
      createdAt: created,
      updatedAt:
          DateTime.tryParse(json['updated_at'] as String? ?? '') ?? created,
    );
  }

  final int id;
  final String content;
  final AiMemoryCategory category;
  final String subjectKey;
  final DateTime createdAt;
  final DateTime updatedAt;

  AiMemoryItem copyWith({
    String? content,
    AiMemoryCategory? category,
    String? subjectKey,
    DateTime? updatedAt,
  }) {
    return AiMemoryItem(
      id: id,
      content: content ?? this.content,
      category: category ?? this.category,
      subjectKey: subjectKey ?? this.subjectKey,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'content': content,
        'category': category.wire,
        'subject_key': subjectKey,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };
}

class AiMemoryPayload {
  const AiMemoryPayload({
    required this.summaryLines,
    required this.memories,
  });

  factory AiMemoryPayload.fromJson(Map<String, dynamic> json) {
    return AiMemoryPayload(
      summaryLines: (json['summary_lines'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      memories: (json['memories'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(AiMemoryItem.fromJson)
          .toList(),
    );
  }

  final List<String> summaryLines;
  final List<AiMemoryItem> memories;
}
