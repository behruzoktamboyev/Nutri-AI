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
