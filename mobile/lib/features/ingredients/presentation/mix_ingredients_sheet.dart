import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/nutri_markdown_text.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../../chat/domain/ai_action.dart';
import '../../chat/domain/ai_action_parser.dart';
import '../../chat/domain/ai_chat_error.dart';
import '../../chat/domain/ai_language.dart';
import '../../chat/domain/chat_prompt_builder.dart';
import '../../chat/domain/ingredient_intent_detector.dart';
import '../../chat/models/chat_models.dart';
import '../../chat/presentation/ai_ingredient_bridge_card.dart';
import '../domain/ingredient.dart';
import '../domain/ingredient_catalog.dart';
import 'ingredients_page.dart';
import 'ingredients_page_args.dart';
import '../domain/mix_request_builder.dart';

class MixIngredientsSheet extends StatefulWidget {
  const MixIngredientsSheet({super.key, required this.ingredients});

  final List<Ingredient> ingredients;

  @override
  State<MixIngredientsSheet> createState() => _MixIngredientsSheetState();
}

class _MixIngredientsSheetState extends State<MixIngredientsSheet> {
  bool _loading = true;
  String? _reply;
  String? _error;
  AiAction? _bridgeAction;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final l10n = context.l10n;
    final lang = AiLanguage.normalize(context.languageCode);
    try {
      final deps = AppScope.read(context).dependencies;
      final session = AppScope.read(context).session;
      final userId = session.user?.id;
      final memories = userId == null
          ? const <AiMemoryItem>[]
          : deps.aiMemoryStore.readMemories(userId);
      final request = await MixRequestBuilder.build(
        session: session,
        ingredients: widget.ingredients,
        languageCode: lang,
        memories: memories,
        loadSnapshot: () async {
          try {
            return await ChatPromptBuilder.buildTodaySnapshot(
              deps: deps,
              userId: userId,
              profile: session.profile,
              progress: session.progress,
            ).timeout(const Duration(seconds: 4));
          } catch (_) {
            return null;
          }
        },
        loadKundalik: () async {
          try {
            return await deps.kundalikRepository
                .getKundalik(dateOnly(DateTime.now()))
                .timeout(const Duration(seconds: 4));
          } catch (_) {
            return null;
          }
        },
      );
      final names = widget.ingredients
          .map((ingredient) => ingredient.name(lang))
          .join(', ');
      final prompt = AiLanguage.wrapPrompt(
        lang,
        '${l10n.mixThemPrompt(names)}\n\n$request',
      );
      final reply = await deps.chatRepository.sendMessage(
        message: prompt,
        history: const [],
        languageCode: lang,
      );
      if (!mounted) return;
      final parsed = AiActionParser.parse(reply.reply);
      final cleaned = parsed.cleanText;
      if (cleaned.isEmpty) {
        throw const AiChatException(
          kind: AiChatFailureKind.emptyResponse,
          message: 'Empty AI response',
        );
      }
      final now = DateTime.now();
      final selectedIds = widget.ingredients.map((e) => e.id).toSet().toList();
      final suggestedIds = <String>[
        ...selectedIds,
        for (final action in parsed.actions)
          if (action.type == AiActionType.suggestIngredients)
            ...action.ingredientIds,
        ...IngredientCatalog.matchText(cleaned).map((e) => e.id),
      ].toSet().toList();
      final unmatched = <String>[
        for (final action in parsed.actions)
          if (action.type == AiActionType.suggestIngredients) ...action.unmatched,
      ];
      if (unmatched.isEmpty) {
        final fallback = IngredientIntentDetector.detectFallback(
          userMessage: names,
          assistantReply: cleaned,
          now: now,
        );
        for (final action in fallback) {
          if (action.type == AiActionType.suggestIngredients) {
            unmatched.addAll(action.unmatched);
          }
        }
      }
      setState(() {
        _reply = cleaned;
        _bridgeAction = suggestedIds.isEmpty && unmatched.isEmpty
            ? null
            : AiAction(
                id: 'mix-${now.microsecondsSinceEpoch}',
                type: AiActionType.suggestIngredients,
                date: DateTime(now.year, now.month, now.day),
                ingredientIds: suggestedIds,
                unmatched: unmatched,
              );
        _loading = false;
      });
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
        _error = aiChatErrorMessage(failure.kind, l10n);
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final reply = _reply;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        4,
        16,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(
                  Icons.auto_awesome_rounded,
                  size: 20,
                  color: context.colors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(l10n.mixThemTitle, style: text.titleMedium),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: widget.ingredients
                  .map(
                    (ingredient) => Chip(
                      label: Text(ingredient.name(context.languageCode)),
                    ),
                  )
                  .toList(growable: false),
            ),
            const SizedBox(height: 12),
            if (_loading)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Column(
                  children: [
                    const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    ),
                    const SizedBox(height: 10),
                    Text(l10n.mixThemLoading, style: text.bodyMedium),
                  ],
                ),
              )
            else if (_error != null) ...[
              InlineErrorBanner(message: _error!),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(l10n.retry),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.close),
              ),
            ] else ...[
              NutriMarkdownText(
                data: reply == null || reply.isEmpty ? l10n.chatError : reply,
              ),
              if (_bridgeAction != null) ...[
                const SizedBox(height: 12),
                AiIngredientBridgeCard(
                  action: _bridgeAction!,
                  onOpenIngredients: () {
                    final action = _bridgeAction!;
                    Navigator.of(context).push<void>(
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
                  },
                ),
              ],
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.close),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
