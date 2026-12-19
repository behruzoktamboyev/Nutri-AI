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
    return ChatReply(
      reply: json['reply'] as String? ?? '',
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

class AiMemoryItem {
  const AiMemoryItem({
    required this.id,
    required this.content,
    required this.createdAt,
    required this.updatedAt,
  });

  factory AiMemoryItem.fromJson(Map<String, dynamic> json) {
    final created = DateTime.tryParse(json['created_at'] as String? ?? '') ??
        DateTime.now();
    return AiMemoryItem(
      id: (json['id'] as num).toInt(),
      content: json['content'] as String? ?? '',
      createdAt: created,
      updatedAt:
          DateTime.tryParse(json['updated_at'] as String? ?? '') ?? created,
    );
  }

  final int id;
  final String content;
  final DateTime createdAt;
  final DateTime updatedAt;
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
