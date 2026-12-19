import '../../../core/network/api_exception.dart';
import '../models/chat_models.dart';

abstract class ChatRepository {
  Future<ChatStatus> getStatus();
  Future<ChatReply> sendMessage({
    required String message,
    required List<ChatTurn> history,
  });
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
}

class MockChatRepository implements ChatRepository {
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
          "bo'yicha savol bering — profilingizga mos maslahat beraman.";
    }
    return ChatReply(reply: reply, provider: 'mock');
  }
}
