import 'dart:convert';

import '../../../core/storage/token_storage.dart';
import '../domain/ai_memory_extractor.dart';
import '../models/chat_models.dart';

/// Device-only AI memory store. Never calls any backend endpoint.
class LocalAiMemoryStore {
  LocalAiMemoryStore(this._prefs);

  final AppPreferencesStorage _prefs;

  static String _key(int userId) => 'nutri_ai_ai_memory_$userId';

  List<AiMemoryItem> readMemories(int userId) {
    final raw = _prefs.readCacheJson(_key(userId));
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final items = decoded
          .whereType<Map>()
          .map((e) => AiMemoryItem.fromJson(Map<String, dynamic>.from(e)))
          .where((item) => item.content.trim().isNotEmpty)
          .toList();
      items.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return items;
    } catch (_) {
      return const [];
    }
  }

  Future<void> _writeMemories(int userId, List<AiMemoryItem> memories) async {
    await _prefs.writeCacheJson(
      _key(userId),
      jsonEncode(memories.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<AiMemoryItem>> addMemory(
    int userId, {
    required String content,
    AiMemoryCategory category = AiMemoryCategory.general,
    String? subjectKey,
  }) async {
    final trimmed = content.trim();
    if (trimmed.isEmpty) return readMemories(userId);
    final memories = [...readMemories(userId)];
    final normalized = _normalizeContent(trimmed);
    final key = (subjectKey?.trim().isNotEmpty ?? false)
        ? subjectKey!.trim().toLowerCase()
        : normalized;
    final existingIndex = memories.indexWhere(
      (item) =>
          _normalizeContent(item.content) == normalized ||
          (key.isNotEmpty && item.subjectKey.toLowerCase() == key),
    );
    if (existingIndex >= 0) {
      final existing = memories[existingIndex];
      memories[existingIndex] = existing.copyWith(
        content: trimmed,
        category: category,
        subjectKey: key,
        updatedAt: DateTime.now(),
      );
    } else {
      memories.add(
        AiMemoryItem(
          id: _nextId(memories),
          content: trimmed,
          category: category,
          subjectKey: key,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      );
    }
    await _writeMemories(userId, memories);
    return memories;
  }

  Future<List<AiMemoryItem>> updateMemory(
    int userId, {
    required int id,
    required String content,
    required AiMemoryCategory category,
    String? subjectKey,
  }) async {
    final trimmed = content.trim();
    if (trimmed.isEmpty) return readMemories(userId);
    final memories = [...readMemories(userId)];
    final index = memories.indexWhere((item) => item.id == id);
    if (index < 0) return memories;
    final old = memories[index];
    final key = (subjectKey?.trim().isNotEmpty ?? false)
        ? subjectKey!.trim().toLowerCase()
        : (old.subjectKey.isNotEmpty && old.content == trimmed
            ? old.subjectKey
            : _normalizeContent(trimmed));
    memories[index] = old.copyWith(
      content: trimmed,
      category: category,
      subjectKey: key,
      updatedAt: DateTime.now(),
    );
    await _writeMemories(userId, memories);
    return memories;
  }

  Future<List<AiMemoryItem>> deleteMemory(int userId, int id) async {
    final memories = [...readMemories(userId)]..removeWhere((m) => m.id == id);
    await _writeMemories(userId, memories);
    return memories;
  }

  Future<List<AiMemoryItem>> upsertCandidates(
    int userId,
    List<AiMemoryCandidate> candidates,
  ) async {
    if (candidates.isEmpty) return readMemories(userId);
    final memories = [...readMemories(userId)];
    final now = DateTime.now();
    for (final candidate in candidates) {
      final content = candidate.content.trim();
      if (content.isEmpty) continue;
      final key = candidate.subjectKey.trim().toLowerCase();
      final normalized = _normalizeContent(content);
      var index = key.isEmpty
          ? -1
          : memories.indexWhere(
              (item) => item.subjectKey.toLowerCase() == key,
            );
      if (index < 0) {
        index = memories.indexWhere(
          (item) => _normalizeContent(item.content) == normalized,
        );
      }
      if (index >= 0) {
        final old = memories[index];
        memories[index] = old.copyWith(
          content: content,
          category: candidate.category,
          subjectKey: key.isEmpty ? old.subjectKey : key,
          updatedAt: now,
        );
      } else {
        memories.add(
          AiMemoryItem(
            id: _nextId(memories),
            content: content,
            category: candidate.category,
            subjectKey: key,
            createdAt: now,
            updatedAt: now,
          ),
        );
      }
    }
    await _writeMemories(userId, memories);
    return readMemories(userId);
  }

  int _nextId(List<AiMemoryItem> items) {
    var maxId = 0;
    for (final item in items) {
      if (item.id > maxId) maxId = item.id;
    }
    return maxId + 1;
  }

  String _normalizeContent(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .replaceAll(RegExp(r'[.!?;:]+$'), '');
  }
}
