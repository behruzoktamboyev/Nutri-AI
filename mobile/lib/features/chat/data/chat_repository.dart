import '../../../core/network/api_exception.dart';
import '../models/chat_models.dart';

abstract class ChatRepository {
  Future<ChatStatus> getStatus();
  Future<ChatReply> sendMessage({
    required String message,
    required List<ChatTurn> history,
  });
  Future<AiMemoryPayload> getMemory();
  Future<AiMemoryItem> addMemory(String content);
  Future<AiMemoryItem> updateMemory(int id, String content);
  Future<void> deleteMemory(int id);
}

class ApiChatRepository implements ChatRepository {
  ApiChatRepository(this._client);

  final ApiClient _client;

  @override
  Future<ChatStatus> getStatus() async {
    final json = await _client.get('/api/v1/chat/status', authenticated: false);
    return ChatStatus.fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<ChatReply> sendMessage({
    required String message,
    required List<ChatTurn> history,
  }) async {
    final json = await _client.post(
      '/api/v1/chat/message',
      body: {
        'message': message,
        'history': history.map((turn) => turn.toJson()).toList(),
      },
    );
    return ChatReply.fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<AiMemoryPayload> getMemory() async {
    final json = await _client.get('/api/v1/chat/memory');
    return AiMemoryPayload.fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<AiMemoryItem> addMemory(String content) async {
    final json = await _client.post(
      '/api/v1/chat/memory',
      body: {'content': content.trim()},
    );
    return AiMemoryItem.fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<AiMemoryItem> updateMemory(int id, String content) async {
    final json = await _client.patch(
      '/api/v1/chat/memory/$id',
      body: {'content': content.trim()},
    );
    return AiMemoryItem.fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<void> deleteMemory(int id) async {
    await _client.delete('/api/v1/chat/memory/$id');
  }
}

class MockChatRepository implements ChatRepository {
  int _nextMemoryId = 3;
  final List<AiMemoryItem> _memories = [
    AiMemoryItem(
      id: 1,
      content: 'Kechqurun 20:00 dan keyin uglevodni kam iste\'mol qilaman.',
      createdAt: DateTime.now().subtract(const Duration(days: 3)),
      updatedAt: DateTime.now().subtract(const Duration(days: 3)),
    ),
    AiMemoryItem(
      id: 2,
      content: 'Ertalab qaynatilgan tuxum va suli bo\'tqasini yaxshi ko\'raman.',
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
      updatedAt: DateTime.now().subtract(const Duration(days: 1)),
    ),
  ];

  @override
  Future<ChatStatus> getStatus() async {
    return const ChatStatus(provider: 'mock', available: true);
  }

  @override
  Future<ChatReply> sendMessage({
    required String message,
    required List<ChatTurn> history,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 450));
    final lower = message.toLowerCase();
    String reply;
    if (lower.contains('kaloriya') || lower.contains('kkal')) {
      reply =
          "Kunlik kaloriya me'yoringiz profilingizdagi maqsadga bog'liq. "
          "Har ovqatda oqsil va sabzavotni yetarli qilib, shirin ichimliklarni kamaytiring.";
    } else if (lower.contains('vazn') || lower.contains('ozish')) {
      reply =
          "Vazn kamaytirish uchun kunlik kaloriyani 300–500 kcal ga kamaytiring, "
          "oqsilni yetarli tuting va porsiyalarni o'lchab iste'mol qiling.";
    } else if (lower.contains('kechki') || lower.contains('ovqat')) {
      reply =
          "Kechki ovqatga bug'da pishirilgan tovuq yoki baliq, sabzavotli salat va "
          "ozroq grechka yoki sabzavot pyuresi yaxshi tanlov bo'ladi.";
    } else {
      reply =
          "Men Nutri AI maslahatchisiman. Parhez, kaloriya, oqsil yoki taom tanlash "
          "bo'yicha savol bering — profilingiz va xotirangizga mos maslahat beraman.";
    }
    return ChatReply(reply: reply, provider: 'mock');
  }

  @override
  Future<AiMemoryPayload> getMemory() async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    return AiMemoryPayload(
      summaryLines: const [
        "Maqsad: profil ma'lumotlariga asosan",
        "Allergiya va cheklovlar: AI javoblarida doim inobatga olinadi",
        "Parhez stoli: Kundalik bo'limidagi faol stolga mos",
      ],
      memories: List.unmodifiable(_memories),
    );
  }

  @override
  Future<AiMemoryItem> addMemory(String content) async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    final now = DateTime.now();
    final item = AiMemoryItem(
      id: _nextMemoryId++,
      content: content.trim(),
      createdAt: now,
      updatedAt: now,
    );
    _memories.insert(0, item);
    return item;
  }

  @override
  Future<AiMemoryItem> updateMemory(int id, String content) async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    final index = _memories.indexWhere((m) => m.id == id);
    if (index == -1) {
      throw const ApiException(
        code: 'NOT_FOUND',
        message: 'Xotira qaydi topilmadi.',
        statusCode: 404,
      );
    }
    final old = _memories[index];
    final updated = AiMemoryItem(
      id: old.id,
      content: content.trim(),
      createdAt: old.createdAt,
      updatedAt: DateTime.now(),
    );
    _memories[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteMemory(int id) async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    _memories.removeWhere((m) => m.id == id);
  }
}
