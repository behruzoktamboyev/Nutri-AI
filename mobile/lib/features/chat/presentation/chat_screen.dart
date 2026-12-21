import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/nutri_markdown_text.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../dishes/data/dish_intent_catalog.dart';
import '../../ingredients/presentation/ingredients_page.dart';
import '../../ingredients/presentation/ingredients_page_args.dart';
import '../data/ai_action_service.dart';
import '../domain/ai_action.dart';
import '../domain/ai_action_parser.dart';
import '../domain/ai_action_prompt_builder.dart';
import '../domain/ai_chat_error.dart';
import '../domain/ai_language.dart';
import '../domain/ai_memory_extractor.dart';
import '../domain/chat_prompt_builder.dart';
import '../domain/ingredient_intent_detector.dart';
import '../domain/meal_log_intent_detector.dart';
import '../models/chat_models.dart';
import 'ai_action_card.dart';
import 'ai_action_edit_sheet.dart';
import 'ai_ingredient_bridge_card.dart';

class _ChatBubble {
  _ChatBubble({
    String? id,
    required this.fromUser,
    required this.text,
    this.isError = false,
    this.retryText,
    List<AiAction>? actions,
  })  : id = id ?? 'm_${DateTime.now().microsecondsSinceEpoch}',
        actions = actions ?? [];

  final String id;
  final bool fromUser;
  final String text;
  final bool isError;
  final String? retryText;
  final List<AiAction> actions;

  Map<String, dynamic> toJson() => {
        'id': id,
        'fromUser': fromUser,
        'text': text,
        if (isError) 'isError': true,
        if (retryText != null) 'retryText': retryText,
        if (actions.isNotEmpty)
          'actions': actions.map((action) => action.toJson()).toList(),
      };

  static _ChatBubble? fromJson(Map<String, dynamic> json) {
    final rawText = (json['text'] as String?)?.trim() ?? '';
    final text = sanitizeAiReplyTags(rawText);
    if (text.isEmpty) return null;
    final rawActions = json['actions'] as List? ?? const [];
    final actions = rawActions
        .whereType<Map>()
        .map((e) => AiAction.fromJson(Map<String, dynamic>.from(e)))
        .whereType<AiAction>()
        .toList();
    return _ChatBubble(
      id: (json['id'] as String?)?.trim().isNotEmpty == true
          ? (json['id'] as String).trim()
          : null,
      fromUser: json['fromUser'] == true,
      text: text,
      isError: json['isError'] == true,
      retryText: (json['retryText'] as String?)?.trim(),
      actions: actions,
    );
  }
}

class _ChatThread {
  _ChatThread({
    required this.id,
    required this.title,
    required this.updatedAt,
    required this.messages,
  });

  final String id;
  String title;
  DateTime updatedAt;
  final List<_ChatBubble> messages;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'updatedAt': updatedAt.toIso8601String(),
        'messages': messages.map((m) => m.toJson()).toList(),
      };

  static _ChatThread? fromJson(Map<String, dynamic> json) {
    final id = (json['id'] as String?)?.trim() ?? '';
    if (id.isEmpty) return null;
    final rawMsgs = json['messages'] as List? ?? const [];
    final msgs = rawMsgs
        .whereType<Map>()
        .map((m) => _ChatBubble.fromJson(Map<String, dynamic>.from(m)))
        .whereType<_ChatBubble>()
        .toList();
    return _ChatThread(
      id: id,
      title: (json['title'] as String?)?.trim() ?? '',
      updatedAt: DateTime.tryParse((json['updatedAt'] as String?) ?? '') ??
          DateTime.now(),
      messages: msgs,
    );
  }
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<_ChatThread> _threads = [];
  String _activeThreadId = '';
  String _policyMarkdown = '';
  bool _sending = false;
  bool _initialized = false;
  final Set<String> _processingActions = {};

  static final RegExp _medicinePattern = RegExp(
    r'\b(metformin|insulin|ibuprofen|paracetamol|aspirin|omeprazole?|amoxicillin|'
    r'antibiotik\w*|tabletka\w*|kapsula\w*|ukol\w*|dori(?:-darmon)?\w*|'
    r'medication\w*|medicine\w*|prescription\w*|painkiller\w*|pharmaceutical\w*|'
    r'лекарств\w*|таблетк\w*|препарат\w*|антибиотик\w*|инсулин\w*|укол\w*)\b',
    caseSensitive: false,
  );

  static final RegExp _precautionPattern = RegExp(
    r'(shifokor|dietolog|allergi|ehtiyot|eslatma|maslahatlash|nazora|'
    r'precaution|consult|doctor|physician|allergy|tolerance|'
    r'врач|диетолог|предосторож|аллерги|консультац|переносимост)',
    caseSensitive: false,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadPolicy();
      _loadThreads();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  int get _activeUserId => AppScope.read(context).session.user?.id ?? 0;

  _ChatThread? get _activeThread {
    for (final t in _threads) {
      if (t.id == _activeThreadId) return t;
    }
    return _threads.isNotEmpty ? _threads.first : null;
  }

  List<_ChatBubble> get _messages => _activeThread?.messages ?? const [];

  Future<void> _loadPolicy() async {
    try {
      final raw = await rootBundle.loadString('assets/ai_legal_policy.md');
      if (!mounted) return;
      setState(() => _policyMarkdown = raw.trim());
    } catch (_) {
      // Inline fallback policy remains active if asset load fails.
    }
  }

  void _loadThreads() {
    if (_initialized || !mounted) return;
    final prefs = AppScope.read(context).dependencies.preferencesStorage;
    final rawThreads = prefs.readChatThreads(_activeUserId);
    final loaded =
        rawThreads.map(_ChatThread.fromJson).whereType<_ChatThread>().toList();

    // Migrate legacy single-thread history if present.
    if (loaded.isEmpty) {
      final legacy = prefs
          .readChatHistory(_activeUserId)
          .map(_ChatBubble.fromJson)
          .whereType<_ChatBubble>()
          .toList();
      if (legacy.isNotEmpty) {
        final firstUser =
            legacy.where((m) => m.fromUser).map((m) => m.text).firstOrNull;
        loaded.add(
          _ChatThread(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            title: _deriveTitle(firstUser ?? ''),
            updatedAt: DateTime.now(),
            messages: legacy,
          ),
        );
      }
    }

    if (loaded.isEmpty) {
      loaded.add(_createEmptyThread());
    }

    loaded.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final savedActive = prefs.readActiveChatThreadId(_activeUserId);
    final activeId =
        loaded.any((t) => t.id == savedActive) ? savedActive! : loaded.first.id;

    setState(() {
      _threads
        ..clear()
        ..addAll(loaded);
      _activeThreadId = activeId;
      _initialized = true;
    });
    _scrollToBottom();
  }

  _ChatThread _createEmptyThread() {
    return _ChatThread(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: '',
      updatedAt: DateTime.now(),
      messages: [],
    );
  }

  String _deriveTitle(String text) {
    final cleaned = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (cleaned.isEmpty) return '';
    return cleaned.length > 36 ? '${cleaned.substring(0, 36)}…' : cleaned;
  }

  Future<void> _persistThreads() async {
    final prefs = AppScope.read(context).dependencies.preferencesStorage;
    final nonEmpty =
        _threads.where((t) => t.messages.isNotEmpty || t.id == _activeThreadId);
    final sorted = nonEmpty.toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    await prefs.writeChatThreads(
      _activeUserId,
      sorted.map((t) => t.toJson()).toList(),
    );
    await prefs.writeActiveChatThreadId(_activeUserId, _activeThreadId);
  }

  Future<void> _startNewThread() async {
    if (_sending) return;
    final active = _activeThread;
    if (active != null && active.messages.isEmpty) {
      return;
    }
    final next = _createEmptyThread();
    setState(() {
      _threads.insert(0, next);
      _activeThreadId = next.id;
    });
    await _persistThreads();
  }

  Future<void> _selectThread(String id) async {
    if (_sending || id == _activeThreadId) return;
    setState(() => _activeThreadId = id);
    await AppScope.read(context)
        .dependencies
        .preferencesStorage
        .writeActiveChatThreadId(_activeUserId, id);
    _scrollToBottom();
  }

  Future<void> _deleteThread(String id) async {
    if (_sending) return;
    setState(() {
      _threads.removeWhere((t) => t.id == id);
      if (_threads.isEmpty) {
        _threads.add(_createEmptyThread());
      }
      if (!_threads.any((t) => t.id == _activeThreadId)) {
        _activeThreadId = _threads.first.id;
      }
    });
    await _persistThreads();
  }

  Future<void> _clearActiveThread() async {
    final active = _activeThread;
    if (active == null || _sending) return;
    setState(() {
      active.messages.clear();
      active.title = '';
      active.updatedAt = DateTime.now();
    });
    await _persistThreads();
  }

  void _scrollToBottom() {
    if (!_scrollController.hasClients) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  String _policyDirective(String lang) {
    final code = AiLanguage.normalize(lang);
    final policyText = _policyMarkdown.isNotEmpty
        ? _policyMarkdown
        : 'NEVER recommend any medicine/drug. Keep responses ultra-concise (3-5 lines) and include a brief safety precaution.';
    return '[SYSTEM_LEGAL_POLICY]\n${AiLanguage.strictRule(code)}\n$policyText';
  }

  String _enforcePolicyOnReply(String raw, AppLocalizations l10n) {
    var reply = sanitizeAiReplyTags(raw);
    if (reply.isEmpty) return l10n.chatError;

    // Strip any medicine/pharmaceutical sentence on client as an extra safety net.
    if (_medicinePattern.hasMatch(reply)) {
      final lines = reply.split('\n');
      final safeLines =
          lines.where((line) => !_medicinePattern.hasMatch(line)).toList();
      final body = safeLines.join('\n').trim();
      reply = body.isEmpty
          ? l10n.chatMedicineRefusal
          : '$body\n\n${l10n.chatMedicineRefusal}';
    }

    // Keep replies concise (trim excessively long walls of text cleanly).
    final paragraphs = reply
        .split('\n')
        .map((l) => l.trimRight())
        .where((l) => l.isNotEmpty)
        .toList();
    if (paragraphs.length > 7) {
      reply = paragraphs.take(7).join('\n');
    }

    // Ensure a concise safety precaution line is present.
    if (!_precautionPattern.hasMatch(reply)) {
      reply = '$reply\n\n_${l10n.chatSafetyPrecaution}_';
    }
    return reply;
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _controller.text).trim();
    if (text.isEmpty || _sending) return;
    _controller.clear();
    await _sendMessage(text);
  }

  Future<void> _retryFailedMessage(_ChatBubble failed) async {
    if (_sending) return;
    final retryText = failed.retryText?.trim() ?? '';
    if (retryText.isEmpty) return;
    await _sendMessage(retryText, retryBubble: failed);
  }

  Future<void> _sendMessage(String text, {_ChatBubble? retryBubble}) async {
    if (_sending || text.trim().isEmpty) return;
    final l10n = context.l10n;
    final lang = AiLanguage.normalize(
      Localizations.localeOf(context).languageCode,
    );
    final session = AppScope.read(context).session;
    final deps = AppScope.read(context).dependencies;
    final chatRepo = deps.chatRepository;
    final userId = session.user?.id;
    final active = _activeThread ?? _createEmptyThread();
    if (!_threads.any((t) => t.id == active.id)) {
      _threads.insert(0, active);
      _activeThreadId = active.id;
    }

    if (userId != null) {
      final candidates = AiMemoryExtractor.extract(text);
      if (candidates.isNotEmpty) {
        await deps.aiMemoryStore.upsertCandidates(userId, candidates);
      }
    }
    final memories = userId == null
        ? const <AiMemoryItem>[]
        : deps.aiMemoryStore.readMemories(userId);

    List<_ChatBubble> historySource;
    if (retryBubble != null) {
      final lastUserIndex = active.messages.lastIndexWhere(
        (m) => m.fromUser && !m.isError && m.text == text,
      );
      historySource = lastUserIndex >= 0
          ? active.messages.sublist(0, lastUserIndex)
          : active.messages.where((m) => !m.isError).toList();
    } else {
      historySource = active.messages.where((m) => !m.isError).toList();
    }
    final historyTurns = <ChatTurn>[
      ChatTurn(role: 'user', content: _policyDirective(lang)),
      ...historySource.map(
        (m) => ChatTurn(
          role: m.fromUser ? 'user' : 'assistant',
          content: m.text,
        ),
      ),
    ];

    setState(() {
      if (retryBubble != null) {
        active.messages.remove(retryBubble);
      } else {
        if (active.title.isEmpty) {
          active.title = _deriveTitle(text);
        }
        active.messages.add(_ChatBubble(fromUser: true, text: text));
      }
      active.updatedAt = DateTime.now();
      _sending = true;
    });
    await _persistThreads();
    _scrollToBottom();

    try {
      DailyIntakeSnapshot? snapshot;
      try {
        snapshot = await ChatPromptBuilder.buildTodaySnapshot(
          deps: deps,
          userId: userId,
          profile: session.profile,
          progress: session.progress,
        );
      } catch (_) {
        snapshot = null;
      }
      final prompt = ChatPromptBuilder.buildChatPrompt(
        languageCode: lang,
        userMessage: AiActionPromptBuilder.wrap(
          text,
          includeIngredientProtocol:
              IngredientIntentDetector.isIngredientRequest(text),
        ),
        memories: memories,
        snapshot: snapshot,
      );
      final reply = await chatRepo.sendMessage(
        message: prompt,
        history: historyTurns,
        languageCode: lang,
      );
      if (!mounted) return;
      final parsed = AiActionParser.parse(reply.reply);
      final now = DateTime.now();
      final actions = List<AiAction>.from(parsed.actions);
      if (!MealLogIntentDetector.allowsExplicitConsumption(text)) {
        actions.removeWhere((action) => action.isLogAction);
      }
      if (!actions.any(
        (action) => action.type == AiActionType.suggestIngredients,
      ) &&
          IngredientIntentDetector.isIngredientRequest(text)) {
        actions.addAll(
          IngredientIntentDetector.detectFallback(
            userMessage: text,
            assistantReply: parsed.cleanText,
            now: now,
          ),
        );
      }
      if (!actions.any((action) => action.isLogAction)) {
        try {
          await DishIntentCatalog.ensureLoaded(deps.dishRepository)
              .timeout(const Duration(seconds: 3));
        } catch (_) {
          // Continue with ingredient/water fallback without dish IDs.
        }
        actions.addAll(MealLogIntentDetector.detectAll(message: text, now: now));
      }
      var cleaned = parsed.cleanText;
      if (cleaned.isEmpty && actions.isNotEmpty) {
        cleaned = l10n.aiActionReady;
      }
      if (cleaned.isEmpty) {
        throw const AiChatException(
          kind: AiChatFailureKind.emptyResponse,
          message: 'Empty AI response',
        );
      }
      final guarded = _enforcePolicyOnReply(cleaned, l10n);
      setState(() {
        active.updatedAt = DateTime.now();
        active.messages.add(
          _ChatBubble(fromUser: false, text: guarded, actions: actions),
        );
        _sending = false;
      });
      await _persistThreads();
      _scrollToBottom();
    } catch (error) {
      if (!mounted) return;
      final failure = mapToAiChatException(error);
      if (error is! AiChatException) {
        logAiChatFailure(
          endpoint: '/api/v1/chat/message',
          error: error,
          statusCode: failure.statusCode,
          timeout: failure.kind == AiChatFailureKind.timeout,
          responseBody: failure.message,
        );
      }
      setState(() {
        _sending = false;
        active.updatedAt = DateTime.now();
        active.messages.add(
          _ChatBubble(
            fromUser: false,
            text: aiChatErrorMessage(failure.kind, l10n),
            isError: true,
            retryText: text,
          ),
        );
      });
      await _persistThreads();
      _scrollToBottom();
    }
  }

  void _replaceAction(_ChatBubble bubble, AiAction updated) {
    final index = bubble.actions.indexWhere((item) => item.id == updated.id);
    if (index >= 0) bubble.actions[index] = updated;
  }

  Future<void> _confirmAction(_ChatBubble bubble, AiAction action) async {
    if (_processingActions.contains(action.id)) return;
    final deps = AppScope.read(context).dependencies;
    final session = AppScope.read(context).session;
    final userId = session.user?.id;
    setState(() => _processingActions.add(action.id));
    try {
      final updated = action.type == AiActionType.logWater
          ? await AiActionService.confirmWater(
              action: action,
              session: session,
            )
          : await AiActionService.confirmMeal(
              action: action,
              diaryRepository: deps.diaryRepository,
              cache: deps.cache,
              userId: userId,
            );
      if (!mounted) return;
      setState(() {
        _replaceAction(bubble, updated);
        _processingActions.remove(action.id);
      });
      await _persistThreads();
    } catch (error) {
      if (!mounted) return;
      logAiChatFailure(
        endpoint: action.type == AiActionType.logWater
            ? '/api/v1/profile/water'
            : '/api/v1/logs/manual',
        error: error,
        responseBody: error.toString(),
      );
      setState(() {
        _replaceAction(bubble, action.copyWith(failed: true));
        _processingActions.remove(action.id);
      });
      await _persistThreads();
    }
  }

  Future<void> _editAction(_ChatBubble bubble, AiAction action) async {
    final updated = await showAiActionEditSheet(context, action: action);
    if (updated == null || !mounted) return;
    setState(() => _replaceAction(bubble, updated.copyWith(failed: false)));
    await _persistThreads();
  }

  Future<void> _dismissAction(_ChatBubble bubble, AiAction action) async {
    setState(() {
      _replaceAction(
        bubble,
        action.copyWith(status: AiActionStatus.dismissed),
      );
    });
    await _persistThreads();
  }

  Future<void> _undoAction(_ChatBubble bubble, AiAction action) async {
    if (_processingActions.contains(action.id)) return;
    final deps = AppScope.read(context).dependencies;
    final userId = AppScope.read(context).session.user?.id;
    setState(() => _processingActions.add(action.id));
    try {
      final updated = await AiActionService.undoMeal(
        action: action,
        diaryRepository: deps.diaryRepository,
        cache: deps.cache,
        userId: userId,
      );
      if (!mounted) return;
      setState(() {
        _replaceAction(bubble, updated);
        _processingActions.remove(action.id);
      });
      await _persistThreads();
    } catch (error) {
      if (!mounted) return;
      logAiChatFailure(
        endpoint: '/api/v1/logs/${action.createdEntryIds.join(',')}',
        error: error,
        responseBody: error.toString(),
      );
      setState(() => _processingActions.remove(action.id));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.aiActionLogFailed)),
      );
    }
  }

  Future<void> _openBridgeIngredients(AiAction action) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => IngredientsPage(
          args: IngredientsPageArgs(
            preselectedIds: action.ingredientIds,
            unmatchedTerms: action.unmatched,
            autoMix: false,
          ),
        ),
      ),
    );
  }

  void _openConversationSelector() {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final colors = context.colors;
    final lang = Localizations.localeOf(context).languageCode;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return SizedBox(
              width: double.infinity,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(sheetCtx).height * 0.72,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Text(
                              l10n.chatConversations,
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.left,
                              style: text.titleMedium,
                            ),
                          ),
                          const SizedBox(width: 12),
                          FilledButton.tonalIcon(
                            onPressed: () {
                              Navigator.of(sheetCtx).pop();
                              _startNewThread();
                            },
                            style: FilledButton.styleFrom(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 10),
                              visualDensity: VisualDensity.compact,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: Text(l10n.chatNewThread),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (_threads.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          child: Text(
                            l10n.chatNoConversations,
                            textAlign: TextAlign.center,
                            style: text.bodySmall?.copyWith(
                              color: sheetCtx.nutri.muted,
                            ),
                          ),
                        )
                      else
                        Flexible(
                          child: ListView.separated(
                            shrinkWrap: true,
                            itemCount: _threads.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 6),
                            itemBuilder: (_, index) {
                              final t = _threads[index];
                              final selected = t.id == _activeThreadId;
                              final title = t.title.isEmpty
                                  ? l10n.chatNewThread
                                  : t.title;
                              final preview = t.messages.isNotEmpty
                                  ? t.messages.last.text.replaceAll('\n', ' ')
                                  : formatDayDate(t.updatedAt, lang);
                              return ListTile(
                                selected: selected,
                                selectedTileColor: colors.primaryContainer
                                    .withValues(alpha: 0.45),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  side: BorderSide(
                                    color: selected
                                        ? colors.primary.withValues(alpha: 0.45)
                                        : colors.outline
                                            .withValues(alpha: 0.35),
                                  ),
                                ),
                                leading: Icon(
                                  selected
                                      ? Icons.chat_bubble_rounded
                                      : Icons.chat_bubble_outline_rounded,
                                  size: 20,
                                  color: selected
                                      ? colors.primary
                                      : sheetCtx.nutri.muted,
                                ),
                                title: Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.titleSmall,
                                ),
                                subtitle: Text(
                                  preview,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.bodySmall?.copyWith(
                                    color: sheetCtx.nutri.muted,
                                  ),
                                ),
                                trailing: IconButton(
                                  tooltip: l10n.delete,
                                  icon: Icon(
                                    Icons.delete_outline_rounded,
                                    size: 19,
                                    color: sheetCtx.nutri.muted,
                                  ),
                                  onPressed: () async {
                                    await _deleteThread(t.id);
                                    if (!sheetCtx.mounted) return;
                                    setSheetState(() {});
                                  },
                                ),
                                onTap: () {
                                  Navigator.of(sheetCtx).pop();
                                  _selectThread(t.id);
                                },
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final activeTitle = _activeThread?.title.isNotEmpty == true
        ? _activeThread!.title
        : l10n.chatTitle;
    final suggestions = [
      l10n.chatSuggestion1,
      l10n.chatSuggestion2,
      l10n.chatSuggestion3,
    ];
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 8,
        title: InkWell(
          onTap: _openConversationSelector,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              activeTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.expand_more_rounded, size: 20),
                        ],
                      ),
                      Text(
                        l10n.chatSubtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.labelSmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: l10n.chatNewThread,
            onPressed: _sending ? null : _startNewThread,
            icon: const Icon(Icons.add_comment_outlined),
          ),
          if (_messages.isNotEmpty)
            IconButton(
              tooltip: l10n.chatClearHistory,
              onPressed: _sending ? null : _clearActiveThread,
              icon: const Icon(Icons.delete_sweep_outlined),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                children: [
                  _Bubble(
                    fromUser: false,
                    text: l10n.chatGreeting,
                  ),
                  ..._messages.map(
                    (message) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Bubble(
                          fromUser: message.fromUser,
                          text: message.text,
                          isError: message.isError,
                          onRetry:
                              message.isError && message.retryText != null
                                  ? () => _retryFailedMessage(message)
                                  : null,
                        ),
                        for (final action in message.actions)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: action.type ==
                                    AiActionType.suggestIngredients
                                ? AiIngredientBridgeCard(
                                    action: action,
                                    onOpenIngredients: () =>
                                        _openBridgeIngredients(action),
                                  )
                                : AiActionCard(
                                    action: action,
                                    busy: _processingActions.contains(
                                      action.id,
                                    ),
                                    onConfirm: () =>
                                        _confirmAction(message, action),
                                    onEdit: () => _editAction(message, action),
                                    onDismiss: () =>
                                        _dismissAction(message, action),
                                    onUndo: () => _undoAction(message, action),
                                  ),
                          ),
                      ],
                    ),
                  ),
                  if (_sending)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(
                        children: [
                          const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          const SizedBox(width: 8),
                          Text(l10n.chatThinking, style: text.bodySmall),
                        ],
                      ),
                    ),
                  if (_messages.isEmpty) ...[
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: suggestions
                          .map(
                            (suggestion) => ActionChip(
                              label: Text(suggestion),
                              onPressed:
                                  _sending ? null : () => _send(suggestion),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              decoration: BoxDecoration(
                color: context.colors.surface,
                border: Border(
                  top: BorderSide(
                      color: context.colors.outline.withValues(alpha: 0.45)),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: l10n.chatInputHint,
                        prefixIcon:
                            const Icon(Icons.chat_bubble_outline_rounded),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: l10n.chatSend,
                    onPressed: _sending ? null : () => _send(),
                    icon: _sending
                        ? Icon(
                            Icons.send_rounded,
                            color: context.colors.onSurface.withValues(
                              alpha: 0.38,
                            ),
                          )
                        : const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.fromUser,
    required this.text,
    this.isError = false,
    this.onRetry,
  });

  final bool fromUser;
  final String text;
  final bool isError;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final bubbleTextColor = fromUser ? colors.onPrimary : colors.onSurface;
    final content = fromUser
        ? Text(
            text,
            style: TextStyle(
              fontSize: 14,
              height: 1.4,
              color: bubbleTextColor,
            ),
          )
        : isError
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    text,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      color: colors.onSurface,
                    ),
                  ),
                  if (onRetry != null) ...[
                    const SizedBox(height: 4),
                    TextButton.icon(
                      onPressed: onRetry,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        minimumSize: const Size(0, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: Text(context.l10n.retry),
                    ),
                  ],
                ],
              )
            : NutriMarkdownText(
                data: text,
                baseStyle: TextStyle(
                  fontSize: 14,
                  height: 1.45,
                  color: bubbleTextColor,
                ),
                bulletColor: colors.primary,
                codeBackground: colors.surfaceContainerHighest,
              );
    return Align(
      alignment: fromUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.82,
        ),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: fromUser ? colors.primary : colors.surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(fromUser ? 16 : 4),
            bottomRight: Radius.circular(fromUser ? 4 : 16),
          ),
          border: fromUser
              ? null
              : Border.all(
                  color: isError
                      ? colors.error.withValues(alpha: 0.55)
                      : colors.outline.withValues(alpha: 0.45),
                ),
        ),
        child: content,
      ),
    );
  }
}
