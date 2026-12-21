import '../../../core/mock/mock_store.dart';
import '../../../core/network/api_exception.dart';
import '../domain/ai_chat_error.dart';
import '../models/chat_models.dart';

abstract class ChatRepository {
  Future<ChatStatus> getStatus();
  Future<ChatReply> sendMessage({
    required String message,
    required List<ChatTurn> history,
    required String languageCode,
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
    required String languageCode,
  }) async {
    const endpoint = '/api/v1/chat/message';
    try {
      final json = await _client.post(
        endpoint,
        body: {
          'message': message,
          'history': history.map((turn) => turn.toJson()).toList(),
          'language': languageCode,
        },
      );
      if (json is! Map<String, dynamic>) {
        throw const FormatException('Chat response is not a JSON object');
      }
      final reply = ChatReply.fromJson(json);
      if (reply.reply.trim().isEmpty) {
        throw const AiChatException(
          kind: AiChatFailureKind.emptyResponse,
          message: 'Empty AI response',
        );
      }
      return reply;
    } on Object catch (error) {
      final mapped = mapToAiChatException(error);
      logAiChatFailure(
        endpoint: endpoint,
        error: error,
        statusCode: mapped.statusCode,
        timeout: mapped.kind == AiChatFailureKind.timeout,
        responseBody: error is ApiException
            ? (error.responseBody ?? error.message)
            : (error is AiChatException &&
                    error.kind == AiChatFailureKind.emptyResponse
                ? ''
                : error.toString()),
      );
      throw mapped;
    }
  }
}

class MockChatRepository implements ChatRepository {
  MockChatRepository([this._store]);

  final MockStore? _store;

  @override
  Future<ChatStatus> getStatus() async {
    return const ChatStatus(provider: 'mock', available: true);
  }

  @override
  Future<ChatReply> sendMessage({
    required String message,
    required List<ChatTurn> history,
    required String languageCode,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 450));
    final lower = message.toLowerCase();
    final code = _normalizeLanguage(languageCode);
    final isMixRequest = lower.contains('masalliqlardan') ||
        lower.contains('ingredients:') ||
        lower.contains('ингредиентов:');
    String reply;
    if (isMixRequest) {
      reply = _mixReply(message, code);
    } else if (code == 'ru') {
      if (lower.contains('калор') || lower.contains('ккал')) {
        reply = 'Ваша дневная норма калорий зависит от цели в профиле. '
            'В каждом приёме пищи оставляйте достаточно белка и овощей, а сладкие напитки сократите.';
      } else if (lower.contains('вес') || lower.contains('похуд')) {
        reply =
            'Для снижения веса уменьшите дневную калорийность на 300–500 ккал, '
            'сохраняйте достаточный белок и отмеряйте порции.';
      } else if (lower.contains('ужин') ||
          lower.contains('еда') ||
          lower.contains('еду')) {
        reply =
            'На ужин хорошо подойдут курица или рыба на пару, овощной салат и немного гречки '
            'или овощного пюре.';
      } else {
        reply =
            'Я Nutri AI — помощник по питанию. Задайте вопрос о диете, калориях, белке или выборе блюд, '
            'и я учту ваш профиль и сохранённые заметки.';
      }
    } else if (code == 'en') {
      if (lower.contains('calorie') || lower.contains('kcal')) {
        reply =
            'Your daily calorie target depends on the goal in your profile. '
            'Include enough protein and vegetables in each meal and reduce sugary drinks.';
      } else if (lower.contains('weight') || lower.contains('lose')) {
        reply = 'To lose weight, reduce daily calories by 300–500 kcal, '
            'keep protein adequate, and measure your portions.';
      } else if (lower.contains('dinner') ||
          lower.contains('meal') ||
          lower.contains('eat')) {
        reply =
            'A good dinner option is steamed chicken or fish, a vegetable salad, and a small portion of buckwheat '
            'or vegetable puree.';
      } else {
        reply =
            'I am Nutri AI, your nutrition assistant. Ask about diet, calories, protein, or meal choices, '
            'and I will tailor the answer to your profile and saved notes.';
      }
    } else if (lower.contains('kaloriya') ||
        lower.contains('kkal') ||
        lower.contains('kalori')) {
      reply = "Kunlik kaloriya me'yoringiz profilingizdagi maqsadga bog'liq. "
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

  String _normalizeLanguage(String code) {
    return switch (code.toLowerCase()) {
      'ru' => 'ru',
      'en' => 'en',
      _ => 'uz',
    };
  }

  String _mixReply(String message, String code) {
    final isRussian = code == 'ru';
    final isEnglish = code == 'en';
    final match = RegExp(
      r'(?:taklif qiling|ingredients|ингредиентов):\s*([^.\n]+)',
      caseSensitive: false,
    ).firstMatch(message);
    final ingredients = (match?.group(1) ?? '')
        .split(',')
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
    final store = _store;
    final profile = store == null ? null : store.profiles[store.activeUserId];
    final avoid = <String>[
      if (profile != null) ...[
        ...profile.allergies,
        ...profile.dislikedFoods,
      ],
    ];
    final excluded = ingredients
        .where(
          (ingredient) => avoid.any((item) {
            final candidate = item.toLowerCase().trim();
            final current = ingredient.toLowerCase();
            return candidate.isNotEmpty &&
                (current.contains(candidate) || candidate.contains(current));
          }),
        )
        .toList(growable: false);
    final safe = ingredients
        .where((ingredient) => !excluded.contains(ingredient))
        .toList(growable: false);
    final names = safe.isEmpty ? ingredients : safe;
    final list = names.isEmpty ? '...' : names.join(', ');
    final hasConditions =
        profile != null && profile.healthConditions.isNotEmpty;
    final excludedNote = excluded.isEmpty
        ? ''
        : isRussian
            ? '\n\n**Проверка профиля:** исключено из-за аллергии или нелюбимых продуктов: ${excluded.join(', ')}.'
            : isEnglish
                ? '\n\n**Profile check:** excluded due to allergies or disliked foods: ${excluded.join(', ')}.'
                : "\n\n**Profil tekshiruvi:** allergiya yoki yoqtirmaslik sababli chiqarib tashlandi: ${excluded.join(', ')}.";
    final conditionNote = hasConditions
        ? isRussian
            ? ' Заболевания и ограничения профиля учтены.'
            : isEnglish
                ? ' Health conditions from your profile were considered.'
                : " Profilingizdagi sog'liq holatlari hisobga olindi."
        : '';
    if (isRussian) {
      return '**Идеи блюд из выбранных ингредиентов**\n\n'
          '1. Приготовьте на пару или в духовке: $list — добавьте свежие овощи.\n'
          '2. Сварите лёгкий суп или бульон с $list.\n'
          '3. Сделайте тёплый салат или гарнир из $list.$conditionNote$excludedNote';
    }
    if (isEnglish) {
      return '**Meal ideas from your ingredients**\n\n'
          '1. Steam or roast $list and serve with fresh vegetables.\n'
          '2. Make a light soup or broth with $list.\n'
          '3. Toss $list into a warm salad or side dish.$conditionNote$excludedNote';
    }
    return "**Tanlangan masalliqlardan taom g'oyalari**\n\n"
        '1. $list dan bug\'da yoki qaynatib asosiy taom tayyorlang.\n'
        '2. $list bilan yengil sho\'rva tayyorlang.\n'
        '3. $list dan iliq salat yoki garnir tayyorlang.$conditionNote$excludedNote';
  }
}
