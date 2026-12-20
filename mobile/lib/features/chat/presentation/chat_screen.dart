import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/widgets/nutri_markdown_text.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../models/chat_models.dart';

class _ChatBubble {
  const _ChatBubble({
    required this.fromUser,
    required this.text,
  });

  final bool fromUser;
  final String text;
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<_ChatBubble> _messages = [];
  bool _sending = false;
  bool _historyLoaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadSavedHistory());
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  int get _activeUserId => AppScope.read(context).session.user?.id ?? 0;

  void _loadSavedHistory() {
    if (_historyLoaded || !mounted) return;
    final prefs = AppScope.read(context).dependencies.preferencesStorage;
    final raw = prefs.readChatHistory(_activeUserId);
    final loaded = <_ChatBubble>[];
    for (final item in raw) {
      final text = (item['text'] as String?)?.trim() ?? '';
      if (text.isEmpty) continue;
      loaded.add(
        _ChatBubble(
          fromUser: item['fromUser'] == true,
          text: text,
        ),
      );
    }
    setState(() {
      _messages
        ..clear()
        ..addAll(loaded);
      _historyLoaded = true;
    });
    if (loaded.isNotEmpty) {
      _scrollToBottom();
    }
  }

  Future<void> _persistHistory() async {
    final prefs = AppScope.read(context).dependencies.preferencesStorage;
    await prefs.writeChatHistory(
      _activeUserId,
      _messages
          .map((m) => {'fromUser': m.fromUser, 'text': m.text})
          .toList(),
    );
  }

  Future<void> _clearHistory() async {
    final prefs = AppScope.read(context).dependencies.preferencesStorage;
    await prefs.clearChatHistory(_activeUserId);
    if (!mounted) return;
    setState(() => _messages.clear());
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

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _controller.text).trim();
    if (text.isEmpty || _sending) return;
    final l10n = context.l10n;
    final history = _messages
        .map(
          (message) => ChatTurn(
            role: message.fromUser ? 'user' : 'assistant',
            content: message.text,
          ),
        )
        .toList();
    setState(() {
      _messages.add(_ChatBubble(fromUser: true, text: text));
      _sending = true;
    });
    await _persistHistory();
    _controller.clear();
    _scrollToBottom();
    try {
      final reply = await AppScope.read(context)
          .dependencies
          .chatRepository
          .sendMessage(message: text, history: history);
      if (!mounted) return;
      setState(() {
        _messages.add(
          _ChatBubble(
            fromUser: false,
            text: reply.reply.trim().isEmpty ? l10n.chatError : reply.reply,
          ),
        );
        _sending = false;
      });
      await _persistHistory();
      _scrollToBottom();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _messages.add(
          _ChatBubble(fromUser: false, text: l10n.chatError),
        );
      });
      await _persistHistory();
      if (!mounted) return;
      showAppSnackBar(context, apiErrorMessage(context, error));
      _scrollToBottom();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final suggestions = [
      l10n.chatSuggestion1,
      l10n.chatSuggestion2,
      l10n.chatSuggestion3,
    ];
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.chatTitle),
            Text(
              l10n.chatSubtitle,
              style: text.labelSmall,
            ),
          ],
        ),
        actions: [
          if (_messages.isNotEmpty)
            IconButton(
              tooltip: l10n.chatClearHistory,
              onPressed: _sending ? null : _clearHistory,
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
                  top: BorderSide(color: context.colors.outline.withValues(alpha: 0.45)),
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
