import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/nutri_markdown_text.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../models/chat_models.dart';

class _ChatBubble {
  const _ChatBubble({
    required this.fromUser,
    required this.text,
  });

  final bool fromUser;
  final String text;

  Map<String, dynamic> toJson() => {'fromUser': fromUser, 'text': text};

  static _ChatBubble? fromJson(Map<String, dynamic> json) {
    final text = (json['text'] as String?)?.trim() ?? '';
    if (text.isEmpty) return null;
    return _ChatBubble(fromUser: json['fromUser'] == true, text: text);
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
      updatedAt:
          DateTime.tryParse((json['updatedAt'] as String?) ?? '') ??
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
    final loaded = rawThreads
        .map(_ChatThread.fromJson)
        .whereType<_ChatThread>()
        .toList();

    // Migrate legacy single-thread history if present.
    if (loaded.isEmpty) {
      final legacy = prefs
          .readChatHistory(_activeUserId)
          .map(_ChatBubble.fromJson)
          .whereType<_ChatBubble>()
          .toList();
      if (legacy.isNotEmpty) {
        final firstUser = legacy
            .where((m) => m.fromUser)
            .map((m) => m.text)
            .firstOrNull;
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
    final activeId = loaded.any((t) => t.id == savedActive)
        ? savedActive!
        : loaded.first.id;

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
    final langName = switch (lang) {
      'ru' => 'Russian (Русский)',
      'en' => 'English',
      _ => "Uzbek Latin (O'zbekcha)",
    };
    final policyText = _policyMarkdown.isNotEmpty
        ? _policyMarkdown
        : 'NEVER recommend any medicine/drug. Keep responses ultra-concise (3-5 lines) and include a brief safety precaution.';
    return '[SYSTEM_LEGAL_POLICY] Respond strictly in $langName.\n$policyText';
  }

  String _enforcePolicyOnReply(String raw, AppLocalizations l10n) {
    var reply = raw.trim();
    if (reply.isEmpty) return l10n.chatError;

    // Strip any medicine/pharmaceutical sentence on client as an extra safety net.
    if (_medicinePattern.hasMatch(reply)) {
      final lines = reply.split('\n');
      final safeLines = lines
          .where((line) => !_medicinePattern.hasMatch(line))
          .toList();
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
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final chatRepo = AppScope.read(context).dependencies.chatRepository;
    final active = _activeThread ?? _createEmptyThread();
    if (!_threads.any((t) => t.id == active.id)) {
      _threads.insert(0, active);
      _activeThreadId = active.id;
    }

    final historyTurns = <ChatTurn>[
      ChatTurn(role: 'user', content: _policyDirective(lang)),
      ...active.messages.map(
        (m) => ChatTurn(
          role: m.fromUser ? 'user' : 'assistant',
          content: m.text,
        ),
      ),
    ];

    setState(() {
      if (active.title.isEmpty) {
        active.title = _deriveTitle(text);
      }
      active.updatedAt = DateTime.now();
      active.messages.add(_ChatBubble(fromUser: true, text: text));
      _sending = true;
    });
    await _persistThreads();
    _controller.clear();
    _scrollToBottom();

    try {
      final reply = await chatRepo.sendMessage(
        message: text,
        history: historyTurns,
      );
      if (!mounted) return;
      final guarded = _enforcePolicyOnReply(reply.reply, l10n);
      setState(() {
        active.updatedAt = DateTime.now();
        active.messages.add(_ChatBubble(fromUser: false, text: guarded));
        _sending = false;
      });
      await _persistThreads();
      _scrollToBottom();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        active.updatedAt = DateTime.now();
        active.messages.add(_ChatBubble(fromUser: false, text: l10n.chatError));
      });
      await _persistThreads();
      if (!mounted) return;
      showAppSnackBar(context, apiErrorMessage(context, error));
      _scrollToBottom();
    }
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
            return ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(sheetCtx).height * 0.72,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.chatConversations,
                            style: text.titleMedium,
                          ),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: () {
                            Navigator.of(sheetCtx).pop();
                            _startNewThread();
                          },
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
                          separatorBuilder: (_, __) => const SizedBox(height: 6),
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
                                      : colors.outline.withValues(alpha: 0.35),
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
                    (message) => _Bubble(
                      fromUser: message.fromUser,
                      text: message.text,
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
                              onPressed: _sending
                                  ? null
                                  : () => _send(suggestion),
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
                        prefixIcon: const Icon(Icons.chat_bubble_outline_rounded),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: l10n.chatSend,
                    onPressed: _sending ? null : () => _send(),
                    icon: _sending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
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
  const _Bubble({required this.fromUser, required this.text});

  final bool fromUser;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final bubbleTextColor = fromUser ? colors.onPrimary : colors.onSurface;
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
              : Border.all(color: colors.outline.withValues(alpha: 0.45)),
        ),
        child: fromUser
            ? Text(
                text,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  color: bubbleTextColor,
                ),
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
              ),
      ),
    );
  }
}
