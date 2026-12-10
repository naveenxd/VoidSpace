import 'dart:io';

import 'package:flutter/foundation.dart';

import '../db/app_database.dart';
import '../legacy/hive_migrator.dart';
import '../repositories/drift_item_repository.dart';
import '../repositories/item_repository.dart';
import '../models/void_item.dart';
import '../../services/embedding_service.dart';
import '../../services/rag_service.dart';

class DuplicateItemException implements Exception {
  final String message;
  DuplicateItemException(this.message);
}

class VoidStore {
  static ItemRepository? _repo;
  static AppDatabase? _db;

  static ItemRepository get repo {
    final r = _repo;
    if (r == null) throw StateError('VoidStore.init() was not called');
    return r;
  }

  /// Open the database (once) and import any legacy Hive data.
  static Future<void> init() async {
    if (_repo != null) return;
    _db = AppDatabase();
    _repo = DriftItemRepository(_db!);
    await HiveMigrator.run(_repo!);
  }

  /// Swap the repository (tests).
  @visibleForTesting
  static void useRepository(ItemRepository? repository) => _repo = repository;

  static Stream<List<VoidItem>> watch() => repo.watchActive();

  static Future<Set<String>> existingIds() => repo.ids();

  /// Insert items as-is (import/restore): no duplicate check, no embedding.
  static Future<void> addRaw(Iterable<VoidItem> items) => repo.upsertMany(items);

  static Future<List<VoidItem>> all({bool includeDeleted = false}) async {
    return await repo.all(includeDeleted: includeDeleted);
  }

  static Future<List<VoidItem>> getTrash() async {
    return await repo.trash();
  }

  static Future<bool> isDuplicate(VoidItem item) async {
    return await repo.isDuplicate(item);
  }

  static Future<void> add(VoidItem item) async {
    // Check for duplicates before generating embeddings
    final isDuplicate = await repo.isDuplicate(item);
    if (isDuplicate) {
      throw DuplicateItemException('This item already exists.');
    }

    // Generate embedding if service is ready and item doesn't have one
    final itemToStore = await _ensureEmbedding(item);
    await repo.upsert(itemToStore);
  }

  /// Soft-delete an item
  static Future<void> delete(String id) async {
    await repo.setDeleted({id}, true);
  }

  /// Soft-delete multiple items
  static Future<void> deleteMany(Set<String> ids) async {
    await repo.setDeleted(ids, true);
  }

  /// Restore a deleted item
  static Future<void> restore(String id) async {
    await repo.setDeleted({id}, false);
  }

  /// Permanently delete an item from the trash
  static Future<void> permanentlyDelete(String id) async {
    await repo.deletePermanently({id});
  }

  /// Permanently delete multiple items from the trash
  static Future<void> permanentlyDeleteMany(Set<String> ids) async {
    await repo.deletePermanently(ids);
  }

  static Future<List<VoidItem>> search(String query, {bool includeDeleted = false}) async {
    final items = await repo.all(includeDeleted: includeDeleted);
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return items;
    return items
        .where((i) =>
            i.title.toLowerCase().contains(q) ||
            (i.summary?.toLowerCase().contains(q) ?? false) ||
            i.content.toLowerCase().contains(q) ||
            i.tags.any((t) => t.toLowerCase().contains(q)))
        .toList();
  }

  /// Optimized search using cosine similarity on local embeddings
  static Future<List<VoidItem>> semanticSearch(String query) async {
    final allItems = await all();
    final ids = await RagService.search(query, allItems);
    
    if (ids.isEmpty) return [];
    
    final itemMap = {for (var item in allItems) item.id: item};
    
    return ids
        .where((id) => itemMap.containsKey(id))
        .map((id) => itemMap[id]!)
        .toList();
  }

  /// Find items similar to the given item
  static Future<List<VoidItem>> findSimilar(VoidItem item, {int limit = 5}) async {
    final allItems = await all();
    final ids = await RagService.findSimilar(item, allItems, limit: limit);
    
    if (ids.isEmpty) return [];
    
    final itemMap = {for (var i in allItems) i.id: i};
    
    return ids
        .where((id) => itemMap.containsKey(id))
        .map((id) => itemMap[id]!)
        .toList();
  }

  static Future<void> update(VoidItem item) async {
    // Re-generate embedding if content changed
    final itemToStore = await _ensureEmbedding(item);
    await repo.upsert(itemToStore);
  }

  /// Kept for API compatibility: SQLite reads are always current, including
  /// writes made by the share handler's separate engine.
  static Future<void> refresh() async {}

  /// Rebuild embeddings for all items that don't have them.
  /// Call this on first migration or when model changes.
  static Future<void> rebuildRagIndex({Function(int, int)? onProgress}) async {
    if (!await EmbeddingService.ensureReady()) {
      debugPrint('VoidStore: embedding model not available, skipping rebuild');
      return;
    }

    final allItems = await all();
    final itemsNeedingEmbedding = allItems.where(
      (item) => item.embedding == null || item.embedding!.isEmpty,
    ).toList();

    if (itemsNeedingEmbedding.isEmpty) {
      debugPrint('VoidStore: All items already have embeddings');
      return;
    }

    debugPrint('VoidStore: Rebuilding embeddings for ${itemsNeedingEmbedding.length} items');

    for (int i = 0; i < itemsNeedingEmbedding.length; i++) {
      final item = itemsNeedingEmbedding[i];
      final text = _buildEmbeddingText(item);
      final embedding = await EmbeddingService.embed(text);

      if (embedding != null) {
        final updated = item.copyWith(embedding: embedding);
        await repo.upsert(updated);
      }

      onProgress?.call(i + 1, itemsNeedingEmbedding.length);
    }

    debugPrint('VoidStore: Embedding rebuild complete');
  }

  /// Ensure an item has an embedding before storage
  static Future<VoidItem> _ensureEmbedding(VoidItem item) async {
    if (item.embedding != null && item.embedding!.isNotEmpty) return item;

    final text = _buildEmbeddingText(item);
    final embedding = await EmbeddingService.embed(text); // null if model not installed

    if (embedding != null) {
      return item.copyWith(embedding: embedding);
    }
    return item;
  }

  /// Build the text to embed from item fields
  static String _buildEmbeddingText(VoidItem item) {
    final parts = <String>[];
    if (item.title.isNotEmpty) parts.add(item.title);
    if (item.tldr != null && item.tldr!.isNotEmpty) parts.add(item.tldr!);
    if (item.summary != null && item.summary!.isNotEmpty) parts.add(item.summary!);
    // Add content snippet if short enough
    if (item.content.isNotEmpty && item.content.length <= 500) {
      parts.add(item.content);
    } else if (item.content.isNotEmpty) {
      parts.add(item.content.substring(0, 500));
    }
    return parts.join('. ');
  }

  static Future<void> clear() async {
    await repo.clear();
  }

  /// Erase everything, including locally stored attachment files.
  /// Returns how many items were removed.
  static Future<int> purgeAll() async {
    final items = await repo.all(includeDeleted: true);
    for (final i in items) {
      final p = i.imageUrl;
      if (p == null || p.isEmpty || p.startsWith('http')) continue;
      try {
        final f = File(p);
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
    await repo.clear();
    return items.length;
  }
}