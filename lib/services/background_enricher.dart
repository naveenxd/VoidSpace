import 'dart:async';
import 'package:flutter/foundation.dart';
import '../data/database/void_database.dart';
import '../data/models/void_item.dart';
import '../data/stores/void_store.dart';
import 'ai_service.dart';
import 'embedding_service.dart';
import 'link_metadata_service.dart';

/// Instant local capture + fire-and-forget background AI/metadata/embedding enrichment.
class BackgroundEnricher {
  BackgroundEnricher._();

  static final StreamController<String> _updatesController =
      StreamController<String>.broadcast();

  /// Emits item IDs whenever background enrichment updates an item in Hive.
  static Stream<String> get updates => _updatesController.stream;

  /// Saves a note or link to Hive immediately, then enriches in the background.
  static Future<VoidItem> captureTextOrLink(
    String rawText, {
    required bool isLink,
  }) async {
    var normalized = rawText.trim();
    if (isLink && !normalized.startsWith('http')) {
      normalized = 'https://$normalized';
    }

    final item = VoidItem.fallback(
      normalized,
      type: isLink ? 'link' : 'note',
    );

    if (await VoidDatabase.isDuplicate(item)) {
      throw DuplicateItemException('ALREADY IN VAULT');
    }

    // Persist immediately without waiting for network or ONNX embedding.
    await VoidDatabase.insertItem(item);

    // Fire-and-forget enrichment in the background.
    unawaited(_enrichTextOrLink(item, isLink: isLink));
    return item;
  }

  /// Saves an image/file item immediately, then computes its embedding in the background.
  static Future<VoidItem> captureMedia(VoidItem item) async {
    if (await VoidDatabase.isDuplicate(item)) {
      throw DuplicateItemException('ALREADY IN VAULT');
    }
    await VoidDatabase.insertItem(item);
    unawaited(_enrichEmbeddingOnly(item));
    return item;
  }

  static Future<void> _enrichTextOrLink(
    VoidItem base, {
    required bool isLink,
  }) async {
    try {
      VoidItem? enriched;
      if (isLink) {
        final fetched = await LinkMetadataService.fetch(base.content)
            .timeout(const Duration(seconds: 25));
        enriched = base.copyWith(
          title: fetched.title.isNotEmpty ? fetched.title : base.title,
          summary: fetched.summary ?? base.summary,
          tldr: fetched.tldr ?? base.tldr,
          imageUrl: fetched.imageUrl ?? base.imageUrl,
          tags: fetched.tags.isNotEmpty ? fetched.tags : base.tags,
          embedding: fetched.embedding ?? base.embedding,
        );
      } else {
        final ai = await AIService.analyze(
          base.content.split('\n').first,
          base.content,
        ).timeout(const Duration(seconds: 25));
        enriched = base.copyWith(
          title: ai.title.isNotEmpty ? ai.title : base.title,
          summary: ai.summary.isNotEmpty ? ai.summary : base.summary,
          tldr: ai.tldr.isNotEmpty ? ai.tldr : base.tldr,
          tags: ai.tags.isNotEmpty ? ai.tags : base.tags,
          embedding: ai.embedding ?? base.embedding,
        );
      }

      if (enriched.embedding == null && EmbeddingService.isInitialized) {
        final text = '${enriched.title} ${enriched.summary ?? ''} ${enriched.tags.join(' ')}';
        final vec = await EmbeddingService.embed(text);
        if (vec != null) {
          enriched = enriched.copyWith(embedding: vec);
        }
      }

      await VoidDatabase.updateItem(enriched);
      _updatesController.add(enriched.id);
    } catch (e) {
      debugPrint('BackgroundEnricher: enrichment skipped for ${base.id}: $e');
      await _enrichEmbeddingOnly(base);
    }
  }

  static Future<void> _enrichEmbeddingOnly(VoidItem item) async {
    try {
      if (!EmbeddingService.isInitialized) return;
      final text = '${item.title} ${item.summary ?? ''} ${item.tags.join(' ')}';
      final vec = await EmbeddingService.embed(text);
      if (vec != null) {
        await VoidDatabase.updateItem(item.copyWith(embedding: vec));
        _updatesController.add(item.id);
      }
    } catch (e) {
      debugPrint('BackgroundEnricher: embedding skipped for ${item.id}: $e');
    }
  }
}
